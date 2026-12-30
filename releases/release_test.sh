#!/bin/bash
# Tries release.sh, site/deploy.sh and nightly/run.sh in everything that may go wrong: ./releases/release_test.sh [NAME]
# Nothing real is touched. The repository, GitHub, the website, Vercel, the compiler and the app are stand-ins in a
# scratch folder, and only the keeper of the list is the real one. Takes under a minute.
set -uo pipefail
cd "$(dirname "$0")/.."
here=$PWD
top=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$top"' EXIT
[ -n "${KEEPER:-}" ] || { KEEPER=$top/keeper; blood build ding.release.main -o "$KEEPER" > "$top/log" 2>&1 || { cat "$top/log"; exit 1; }; }
export KEEPER

# ---- Stand-ins ----

bin=$top/bin; mkdir "$bin"
tool() { { echo '#!/bin/bash'; cat; } > "$bin/$1"; chmod +x "$bin/$1"; }
tool blood <<END
case "\$1 \${2:-}" in
  "run ding.release.main") shift 3; exec "$KEEPER" "\$@" ;;
  "run ding.changelog.main") echo '{"added":["Something."],"changed":[],"fixed":[],"removed":[],"deprecated":[],"security":[]}' ;;
  "lint ") echo "ok: 0 lint findings" ;;
  "test ") [ ! -f "\$W/tests_fail" ] || { echo "a test failed"; exit 1; } ;;
esac
END
# The web is \$W/web/NUMBER, one folder for each deployment, and \$W/current names the one people get.
tool curl <<'END'
while [ $# -gt 0 ]; do case $1 in -o) out=$2; shift 2 ;; -w) says=1; shift 2 ;; --max-time) shift 2 ;; http*) url=$1; shift ;; *) shift ;; esac; done
path=${url#*://*/}; path=${path%%\?*}; file=$W/web/$(cat "$W/current")/$path
code=200; if [ -f "$W/unwell" ]; then code=503; elif [ -f "$file" ]; then cp "$file" "$out"; else code=404; fi
# With -w it says the code, and otherwise fails with it, like curl -f.
if [ -n "${says:-}" ]; then printf $code; else [ $code = 200 ]; fi
END
tool vercel <<'END'
echo "$*" >> "$W/vercel.log"
case $1 in
  inspect) case $2 in *site.test) id=$(cat "$W/current") ;; *) id=${2#https://ding-}; id=${id%%-*} ;; esac; echo "{\"id\":\"$id\"}" ;;
  deploy)
    [ ! -f "$W/no_upload" ] || { echo "Error: pretend failure" >&2; exit 1; }
    id=$(($(ls "$W/web" | sort -n | tail -1) + 1)); cp -R . "$W/web/$id"; rm -rf "$W/web/$id/.vercel"
    [ ! -f "$W/lose" ] || rm -rf "$W/web/$id/downloads"
    echo "https://ding-$id-somebody.vercel.app"
    if [ -f "$W/wait" ]; then touch "$W/waiting"; for ((i = 0; i < 400; i++)); do [ -f "$W/wait" ] || break; sleep 0.05; done; fi ;;
  api) id=${2#*deployments/}; id=${id%/files}
    cd "$W/web/$id" && find . -type f | sed 's|^\./||' | while read -r f; do
      jq -n --arg f "$f" --arg s "$(shasum "$f" | cut -d ' ' -f 1)" 'reduce ($f | split("/") | reverse[1:][]) as $d ({type: "file", name: ($f | split("/") | last), uid: $s}; {type: "directory", name: $d, children: [.]})'
    done | jq -s '[{type: "directory", name: "src", children: .}]' ;;
  promote) id=${2#https://ding-}; echo "${id%%-*}" > "$W/current"
    [ ! -f "$W/kill_after" ] || { rm "$W/kill_after"; kill -9 "$(cat "$W/pid")"; sleep 0.2; }
    [ ! -f "$W/unwell_after" ] || mv "$W/unwell_after" "$W/unwell" ;;
esac
END
# An image is a tar of what would be in it.
tool hdiutil <<'END'
[ "$1" != attach ] || { while [ $# -gt 1 ]; do [ "$1" != -mountpoint ] || at=$2; shift; done; tar -xf "$1" -C "$at"; }
END
tool codesign <<'END'
[ "$1" != -d ] || echo "Identifier=$(plutil -extract CFBundleIdentifier raw "${!#}/Contents/Info.plist")" >&2
END
tool lipo <<< 'echo arm64'
tool vtool <<< 'echo "    minos 15.0"'
tool sandbox-exec <<< 'shift 2; exec "$@"'
tool git <<'END'
# Pushing to main can be made to fail, before or after it arrived there.
if [ "$1" = push ] && [ -f "$W/no_push" ]; then exit 17; fi
/usr/bin/git "$@"; code=$?
if [ "$1" = push ] && [ -f "$W/push_unsure" ]; then rm "$W/push_unsure"; exit 17; fi
if [ "$1" = push ] && [ -f "$W/kill_recorded" ]; then rm "$W/kill_recorded"; kill -9 "$(cat "$W/pid")"; sleep 0.2; fi
exit $code
END

# The app and its bundle, as far as release.sh looks at them. Each build is different, as real images are.
app='#!/bin/bash
stable="$HOME/Library/Application Support/Ding"
if [ "$(basename "$0")" = ding ]; then dir=$DING_HOME; else dir=${DING_NIGHTLY_HOME:-$HOME/Library/Application Support/Ding Nightly}
  { [ "$dir" != "$stable" ] && { [ ! -f "$dir/ding.json" ] || [ -f "$dir/mark" ]; }; } || exit 1; fi
mkdir -p "$dir"; touch "$dir/ding.json" "$dir/mark"; exec sleep 5'
bundle='#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
name=Ding image=Ding id=local.ding.app program=ding; [ "$1" = stable ] || { name="Ding Nightly" image=Ding-Nightly id=$id.nightly program=ding-nightly; }
at=build/x/$name.app/Contents; mkdir -p "$at/MacOS" "$at/Resources"; cp LICENSE THIRD_PARTY_NOTICES.md "$at/Resources/"
cp mac/app "$at/MacOS/$program"; chmod +x "$at/MacOS/$program"; date +%s%N > "$at/stamp"; echo $RANDOM$RANDOM >> "$at/stamp"
jq -n --arg id $id --arg name "$name" --arg v "$DING_VERSION" --arg b "$DING_BUILD" --arg c "$1" --arg m "$DING_COMMIT" --arg p $program \
  "{CFBundleIdentifier: \$id, CFBundleDisplayName: \$name, CFBundleShortVersionString: (\$v | split(\"-\")[0]), CFBundleVersion: \$b, DingVersion: \$v, DingChannel: \$c, DingCommit: \$m, CFBundleExecutable: \$p}" > "$at/i.json"
plutil -convert xml1 -o "$at/Info.plist" "$at/i.json"; rm "$at/i.json"
ln -s /Applications build/x/Applications
tar -cf "build/$image.dmg" -C build/x .'

# ---- One world for each trial ----

# A project with this release tooling, 0.1.0 online, GitHub in $W/origin.git, and the current folder in $W/repo.
world() {
  export W=$top/$1; mkdir -p "$W/repo" "$W/web/1/downloads" "$W/home"
  export HOME=$W/home PATH=$bin:/usr/bin:/bin:/usr/sbin:/sbin:$(dirname "$(command -v jq)") DING_SITE=http://site.test DING_RELEASES=$W/store DING_LAUNCH=15 DING_WAITS=0 VERCEL_PROJECT_ID=x
  export GIT_AUTHOR_NAME=x GIT_AUTHOR_EMAIL=x@example.invalid GIT_COMMITTER_NAME=x GIT_COMMITTER_EMAIL=x@example.invalid GIT_CONFIG_GLOBAL=/dev/null
  unset DING_LOCK DING_RELEASES_FILE DING_HOME DING_NIGHTLY_HOME
  cd "$W/repo"
  mkdir -p site mac core releases
  cp "$here"/site/{deploy.sh,stamp.sh,vercel.json} site/; cp -R "$here"/releases/{release.sh,shared.sh,fetch.sh,nightly} releases/
  printf '<p>Version 0.0.0 · 0.0 MB</p>\n<!-- checksum: -->\n' > site/index.html; echo Licence | tee LICENSE > THIRD_PARTY_NOTICES.md; touch site/style.css site/ding.js site/quick.js CHANGELOG.md core/build.blood
  echo /build/ > .gitignore; echo "$app" > mac/app; echo "$bundle" > mac/bundle.sh; chmod +x mac/bundle.sh
  jq -n '{LSMinimumSystemVersion: "15.0"}' > mac/i.json; plutil -convert xml1 -o mac/Info.plist mac/i.json
  printf 'package {\n  version: "0.1.0"\n}\n' > package.blood
  echo FIRST > "$W/web/1/downloads/Ding-0.1.0.dmg"; cp "$W/web/1/downloads/Ding-0.1.0.dmg" "$W/web/1/Ding.dmg"
  jq -n --arg sum "$(shasum -a 256 "$W/web/1/Ding.dmg" | cut -d ' ' -f 1)" --arg commit "$(printf '%040d' 1)" '{schema: 1, lastBuild: 1, latest: {stable: "0.1.0", nightly: null}, releases: [
    {version: "0.1.0", channel: "stable", date: "2026-01-01T00:00:00Z", commit: $commit, tag: "v0.1.0", build: 1, minMacOS: "15.0", arch: "arm64",
     url: "https://ding-gules.vercel.app/downloads/Ding-0.1.0.dmg", sizeBytes: 6, sha256: $sum,
     notes: {added: ["The first one."], changed: [], fixed: [], removed: [], deprecated: [], security: []}, benchmarks: null, yanked: false}]}' > releases/releases.json
  git init -q -b main . && git add -A && git commit -qm Start
  git init -q --bare -b main "$W/origin.git"; git remote add origin "$W/origin.git"; git push -q origin main; git fetch -q
  cp releases/releases.json "$W/web/1/"; git rev-parse HEAD > "$W/web/1/commit.txt"; echo 1 > "$W/current"; touch "$W/log"
}
change() { echo "$RANDOM$RANDOM" >> news; git pull -q --ff-only origin main; git add -A; git commit -qm "${1:-Change}"; git push -q origin main; }
package() { printf 'package {\n  version: "%s"\n}\n' "$1" > package.blood; change "Ding $1"; git tag -a "v$1" -m "Ding $1"; git push -q origin "v$1"; }
release() { ./releases/release.sh "$@" < /dev/null > "$W/log" 2>&1; }
web() { cat "$W/web/$(cat "$W/current")/$1" 2>/dev/null; }
latest() { web releases.json | jq -r ".latest.$1"; }
main() { git -C "$W/origin.git" show main:releases/releases.json; }
uploads() { cat "$W/vercel.log" 2>/dev/null | grep -c '^deploy'; }

bad=0
yes() { # WHAT COMMAND…
  local what=$1; shift
  if ! "$@" > /dev/null 2>&1; then echo "  NOT: $what" >&2; bad=1; fi
}
no() { local what=$1; shift; if "$@" > /dev/null 2>&1; then echo "  NOT: $what" >&2; bad=1; fi; }
same() { if [ "$2" != "$3" ]; then echo "  $1: \"$2\", not \"$3\"" >&2; bad=1; fi; }
says() { grep -qF -- "$1" "$W/log" || { echo "  doesn't say \"$1\"" >&2; bad=1; }; }
# What has to be true whenever nothing is half done.
sound() {
  same "record online" "$(web releases.json | jq -c '[.lastBuild, .latest, .releases[].version]')" "$(main | jq -c '[.lastBuild, .latest, .releases[].version]')"; yes "record online" cmp <(web releases.json) <(main)
  local v sum url
  while read -r url sum; do same "$url" "$(web "downloads/${url##*/}" | shasum -a 256 | cut -d ' ' -f 1)" "$sum"; done < <(main | jq -r '.releases[] | "\(.url) \(.sha256)"')
  v=$(main | jq -r '.latest.stable as $v | .releases[] | select(.version == $v) | .sha256'); same Ding.dmg "$(web Ding.dmg | shasum -a 256 | cut -d ' ' -f 1)" "$v"
}
# Runs release.sh so that the stand-ins can cut it off, together with deploy.sh.
cut_off() {
  local code=0
  bash -c 'echo $$ > "$W/pid"; exec ./releases/release.sh "$@"' x "$@" < /dev/null > "$W/log" 2>&1 || code=$?
  # What it had started goes on for a moment, and the lock with it.
  for ((i = 0; i < 100; i++)); do /usr/bin/lockf -s -t 0 -k "$W/store/lock" true && break; sleep 0.1; done
  return $code
}

# ---- The trials ----

try_ordinary() {
  change; yes "nightly goes out" release publish nightly; sound; no "there is a nightly" [ "$(latest nightly)" = null ]
  local first=$(latest nightly) pages=$(web commit.txt)
  same "pages stay with a nightly" "$pages" "$(cat "$W/web/1/commit.txt")"
  yes "again" release publish nightly; says "Nothing new on main"; same "uploads" "$(uploads)" 1
  package 0.2.0; yes "stable goes out" release publish stable v0.2.0; sound; same stable "$(latest stable)" 0.2.0
  same "pages of main come with a stable" "$(web commit.txt)" "$(git ls-remote origin main | cut -f 1)"
  change; yes "second nightly" release publish nightly; sound
  yes "numbers rise by date" [ "$(main | jq -c '[.releases | sort_by(.build)[] | .version]')" = "$(main | jq -c '[.releases | sort_by(.date)[] | .version]')" ]
  same "nothing built is left behind" "$(ls "$W/store/builds")" ""
  yes "the folder is as it was" [ -z "$(git status --porcelain)" ]
  local second=$(latest nightly)
  yes "nightly back" release rollback nightly "$second"; same back "$(latest nightly)" "$first"; sound
  yes "back again" release rollback nightly "$second"; same "still the same one" "$(latest nightly)" "$first"
  yes "stable back" release rollback stable v0.2.0; same back "$(latest stable)" 0.1.0; sound
  yes "website alone" ./site/deploy.sh; sound
}
# Finding 2.
try_overlap() {
  package 0.2.0; touch "$W/wait"; ./site/deploy.sh > "$W/site.log" 2>&1 & local site=$!
  while [ ! -f "$W/waiting" ]; do sleep 0.05; done
  no "a release while the website goes out" release publish stable v0.2.0; says "at work"
  no "a second website" ./site/deploy.sh
  # Somebody on another Mac, where this lock isn't.
  cp -R "$W/web/1" "$W/web/9"; echo other > "$W/web/9/other"; echo 9 > "$W/current"
  rm "$W/wait"; no "the website over somebody else's" wait $site
  yes "says why" grep -q "Somebody else published" "$W/site.log"; same current "$(cat "$W/current")" 9
}
# Finding 3.
try_push_refused() {
  change; touch "$W/no_push"; no "publishes without a record" release publish nightly; same online "$(latest nightly)" null; same uploads "$(uploads)" 0
  rm "$W/no_push"; yes "then it works" release publish nightly; says "Built already"; sound
  touch "$W/no_push"; no "withdraws without a record" release rollback nightly "$(latest nightly)"; rm "$W/no_push"; sound
}
try_push_unsure() { change; touch "$W/push_unsure"; yes "looks at GitHub" release publish nightly; sound; }
try_main_moved() {
  change; release build nightly; git clone -q "$W/origin.git" "$W/other"
  # The push comes in just before ours.
  mv "$W/repo/site/stamp.sh" "$W/stamp"; printf '#!/bin/bash\n[ -f "$W/moved" ] || { touch "$W/moved"; cd "$W/other"; echo x > y; /usr/bin/git add y; /usr/bin/git commit -qm y; /usr/bin/git push -q origin main; cd "$OLDPWD"; }\n' > "$W/first"
  { cat "$W/first"; tail -n +2 "$W/stamp"; } > site/stamp.sh; chmod +x site/stamp.sh; git add -A; git commit -qm stamp; git push -q origin main; git -C "$W/other" pull -q
  git rev-parse HEAD > "$W/web/1/commit.txt"
  no "over somebody's push" release publish nightly; says "Nothing was published"; same online "$(latest nightly)" null
  git pull -q origin main; yes "then it works" release publish nightly; sound
}
try_upload_refused() {
  change; touch "$W/no_upload"; no "says it's done" release publish nightly; says "not online yet"; same online "$(latest nightly)" null
  no "says there's nothing to do" release publish nightly
  rm "$W/no_upload"; yes "finishes it" release publish nightly; says "Nothing new on main"; sound; no "there is one" [ "$(latest nightly)" = null ]
}
try_unwell_after() {
  change; touch "$W/unwell_after"; no "calls it done" release publish nightly; rm "$W/unwell"
  yes "finishes it" release publish nightly; sound; same uploads "$(uploads)" 1
}
try_killed_recorded() {
  change; touch "$W/kill_recorded"; no "goes on" cut_off publish nightly; same online "$(latest nightly)" null
  yes "folder is clean" [ -z "$(git status --porcelain)" ]
  mkdir "$W/store/builds/old"; echo '{"build": 1}' > "$W/store/builds/old/entry.json"
  yes "finishes it" release publish nightly; sound; no "there is one" [ "$(latest nightly)" = null ]
  same "and tidies up" "$(ls "$W/store/builds")" ""
  echo x > stray; no "a dry run with nothing to do hides that it would stop" release publish nightly --dry-run; rm stray
}
try_killed_online() {
  package 0.2.0; touch "$W/kill_after"; no "goes on" cut_off publish stable v0.2.0
  yes "folder is clean" [ -z "$(git status --porcelain)" ]
  yes "finishes it" release publish stable v0.2.0; sound; same stable "$(latest stable)" 0.2.0
}
try_rollback_cut_off() {
  package 0.2.0; yes "0.2.0" release publish stable v0.2.0; package 0.3.0; release publish stable v0.3.0
  touch "$W/no_upload"; no "says it's done" release rollback stable v0.3.0; rm "$W/no_upload"; same online "$(latest stable)" 0.3.0
  yes "finishes it" release rollback stable v0.3.0; same "one back and not two" "$(latest stable)" 0.2.0; sound
}
try_nightly_runner() {
  change; ./releases/nightly/run.sh > "$W/log" 2>&1; same exit $? 0; sound; no "there is one" [ "$(latest nightly)" = null ]
  # While something else is at work, it doesn't even look.
  change; local head=$(git -C "$W/store/repository" rev-parse HEAD); echo mine > "$W/store/repository/mine"
  exec 8>> "$W/store/lock"; /usr/bin/lockf -s -t 0 8
  no "runs while locked" ./releases/nightly/run.sh 8>&-; same "copy untouched" "$(git -C "$W/store/repository" rev-parse HEAD)" "$head"
  exec 8>&-; rm "$W/store/repository/mine"
  yes "runs again" ./releases/nightly/run.sh; sound
}
# Finding 4.
try_other_bytes() {
  package 0.2.0; yes "0.2.0" release publish stable v0.2.0; local sum=$(web Ding.dmg | shasum)
  # Main forgets the release, and the same version is built again.
  jq '.releases |= .[1:] | .latest.stable = "0.1.0" | .lastBuild = 1' <(main) > "$W/list"; git pull -q origin main; cp "$W/list" releases/releases.json; git commit -qam Lost; git push -q origin main
  no "the same version with other bytes" release publish stable v0.2.0; same "still the old one" "$(web Ding.dmg | shasum)" "$sum"
  no "the website without it" ./site/deploy.sh; same "still the old one" "$(web Ding.dmg | shasum)" "$sum"
  same uploads "$(uploads)" 1
}
try_edited_record() {
  local edit; for edit in '.releases[0].sha256 = ("0" * 64)' '.releases[0].url |= sub("Ding-"; "New-")' '.releases[0].sizeBytes = 7' '.releases[0].build = 0'; do
    git pull -q origin main; jq "$edit" "$here/releases/releases.json" > /dev/null; jq "$edit" <(web releases.json) > releases/releases.json; git commit -qam Edit; git push -q origin main
    no "$edit" ./site/deploy.sh
  done; same uploads "$(uploads)" 0
}
try_lost_files() {
  package 0.2.0; touch "$W/lose"; no "promotes an incomplete upload" release publish stable v0.2.0; says "didn't arrive"; same online "$(latest stable)" 0.1.0
  rm "$W/lose"; yes "finishes it" release publish stable v0.2.0; sound
  # The website loses what it had, and the pointer still works.
  rm -rf "$W/web/$(cat "$W/current")"/{downloads,releases.json}
  yes "brings it back" release publish stable v0.2.0; sound
}
try_fetches_back() { change; yes "nightly" release publish nightly; rm -rf "$W/store/dmg"; change; yes "without the copies" release publish nightly; sound; same "copies again" "$(ls "$W/store/dmg" | wc -l | tr -d ' ')" 3; }
# Only what is recorded on GitHub's main goes online, whoever calls and with whatever commit.
try_at_unrecorded() {
  package 0.2.0; release build stable v0.2.0; cp "$W"/store/builds/0.2.0/*.dmg "$W/store/dmg/"
  # A branch that lists a stable version nobody released, then the same list committed right on top of main.
  git checkout -q -b unpublished
  jq --slurpfile e "$W/store/builds/0.2.0/entry.json" '.lastBuild = 99 | .latest.stable = "0.2.0" | .releases |= [$e[0] | .date = "2026-12-30T00:00:00Z" | .build = 99] + .' releases/releases.json > "$W/list"; cp "$W/list" releases/releases.json; git commit -qam Mine
  no "plain" ./site/deploy.sh; no "--at HEAD" ./site/deploy.sh --at HEAD; no "--as-live --at HEAD" ./site/deploy.sh --as-live --at HEAD
  same uploads "$(uploads)" 0; same online "$(latest stable)" 0.1.0
  yes "a rehearsal of it" ./site/deploy.sh --at HEAD --dry-run; same uploads "$(uploads)" 0
  # On main, but with the list from before.
  git checkout -q main; local old=$(git rev-parse HEAD); touch "$W/no_upload"; release publish stable v0.2.0; rm "$W/no_upload"
  no "an older list" ./site/deploy.sh --at "$old"; same online "$(latest stable)" 0.1.0; yes "main itself" ./site/deploy.sh --at origin/main; sound
}
# A new version whose address nobody would find it at.
try_other_url() {
  package 0.2.0; release build stable v0.2.0; cp "$W"/store/builds/0.2.0/*.dmg "$W/store/dmg/"
  jq --slurpfile e "$W/store/builds/0.2.0/entry.json" '.lastBuild = $e[0].build | .latest.stable = "0.2.0" | .releases |= [$e[0] | .date = "2026-12-30T00:00:00Z" | .url |= sub("downloads"; "gone")] + .' releases/releases.json > "$W/list"; cp "$W/list" releases/releases.json; change
  no "a url that leads nowhere" ./site/deploy.sh; same uploads "$(uploads)" 0
}
try_verify_recorded() {
  change; release publish nightly; package 0.2.0; release publish stable v0.2.0
  local file=$W/store/dmg/Ding-0.2.0.dmg args
  yes "a good one" release verify stable v0.2.0; says "Starts, and stays open"
  yes "without the copy, from the website" eval 'mv "$file" "$W/kept"; release verify stable v0.2.0'
  echo bad > "$file"; no "a damaged one" release verify stable v0.2.0; says "SHA-256 is"
  no "a damaged one, dry" release verify stable v0.2.0 --dry-run
  rm "$file" "$W/web/$(cat "$W/current")"/downloads/*; no "one that is nowhere" release verify stable v0.2.0; says "is neither in"
  # main has nothing new since this one.
  change; release publish nightly; cp "$W/kept" "$file"; yes "nightly out" release publish nightly; yes "a nightly" release verify nightly
  rm "$W"/store/dmg/Ding-Nightly-* "$W/web/$(cat "$W/current")"/downloads/*; no "a nightly that is nowhere" release verify nightly; says "is neither in"
}
# Finding 5.
try_two_tags() {
  package 0.2.0; yes "built" release build stable v0.2.0
  git tag -a v0.2.1 -m x; git push -q origin v0.2.1
  local does; for does in build verify publish; do no "$does v0.2.1" release $does stable v0.2.1 --dry-run; says "package.blood at v0.2.1 says version 0.2.0"; done
}
try_forged_cache() {
  package 0.2.0; release build stable v0.2.0; local dir=$W/store/builds/0.2.0 key
  for key in DingVersion DingCommit CFBundleVersion DingChannel CFBundleIdentifier; do
    rm -rf "$W/x"; mkdir "$W/x"; tar -xf "$dir/Ding-0.2.0.dmg" -C "$W/x"; plutil -replace $key -string other "$W/x/Ding.app/Contents/Info.plist"; cp -R "$dir" "$W/keep"
    tar -cf "$dir/Ding-0.2.0.dmg" -C "$W/x" .; jq --arg s "$(shasum -a 256 "$dir/Ding-0.2.0.dmg" | cut -d ' ' -f 1)" --argjson n "$(stat -f %z "$dir/Ding-0.2.0.dmg")" '.sha256 = $s | .sizeBytes = $n' "$dir/entry.json" > "$W/e"; cp "$W/e" "$dir/entry.json"
    shasum -a 256 "$dir/entry.json" | cut -d ' ' -f 1 > "$dir/verified"
    no "takes another $key" release publish stable v0.2.0; rm -rf "$dir"; mv "$W/keep" "$dir"
  done; same online "$(latest stable)" 0.1.0
}
# Both apps carry the licences, as they are at the commit they were built from.
try_licences() {
  package 0.2.0; local edit
  for edit in 'rm "$at/Resources/LICENSE"' 'rm "$at/Resources/THIRD_PARTY_NOTICES.md"' 'echo more >> "$at/Resources/LICENSE"' 'echo more >> "$at/Resources/THIRD_PARTY_NOTICES.md"'; do
    { echo "$bundle" | sed '/^ln -s/,$d'; echo "$edit"; echo "$bundle" | sed -n '/^ln -s/,$p'; } > mac/bundle.sh; change
    no "nightly: $edit" release publish nightly; says "isn't in the app as it is in the repository"
    git tag -fa v0.2.0 -m x > /dev/null; git push -qf origin v0.2.0
    no "stable: $edit" release publish stable v0.2.0; says "isn't in the app as it is in the repository"
  done; same uploads "$(uploads)" 0
  echo "$bundle" > mac/bundle.sh; change; yes "with both" release publish nightly; sound
}
# Finding 6.
try_numbers() {
  package 0.2.0; change; release build stable v0.2.0; release build nightly
  no "two builds with one number" [ -n "$(jq .build "$W"/store/builds/*/entry.json | sort | uniq -d)" ]
  cp -R "$W/store/builds/0.2.0" "$W/keep"
  yes "the higher one first" release publish nightly; same "the lower one is gone" "$(ls "$W/store/builds")" ""
  cp -R "$W/keep" "$W/store/builds/0.2.0"
  yes "then the other" release publish stable v0.2.0; says "can't go out any more"; sound
  yes "numbers rise by date" [ "$(main | jq -c '[.releases | sort_by(.build)[] | .version]')" = "$(main | jq -c '[.releases | sort_by(.date)[] | .version]')" ]
}
# Finding 7.
try_arguments() {
  package 0.2.0; local args
  for args in "publish stable v0.2.0 --dryrun" "publish stable v0.2.0 --push" "rollback stable --dryrun" "rollback stable" "publish stable v0.2.0 v0.2.1" "publish nightly v0.2.0" "publish stable" "publish stable 0.2" "publish" "" "-n publish nightly" "publish nightly dry-run"; do
    no "takes: $args" release $args
  done
  no "deploy --dryrun" ./site/deploy.sh --dryrun; no "deploy with a word" ./site/deploy.sh now; no "run.sh with a word" ./releases/nightly/run.sh --dry-run
  same uploads "$(uploads)" 0; no "a store" [ -d "$W/store/builds" ]; same online "$(latest stable)" 0.1.0
}
everything() { (cd "$W"; find store web origin.git/refs current repo/releases -type f ! -name lock -exec shasum {} + 2>/dev/null | sort); }
try_dry_run() {
  package 0.2.0; local before; mkdir -p "$W/store/builds" "$W/store/dmg"; before=$(everything)
  yes "cold" release publish stable v0.2.0 --dry-run; says "Starts, and stays open"; says "nothing was published"; same "all as before" "$(everything)" "$before"
  yes "plan" release build stable v0.2.0 --dry-run; says "nothing was built"; same "all as before" "$(everything)" "$before"
  release build stable v0.2.0; before=$(everything)
  yes "warm" release publish stable v0.2.0 --dry-run; yes "warm verify" release verify stable v0.2.0 --dry-run; same "all as before" "$(everything)" "$before"
  release publish stable v0.2.0; before=$(everything)
  yes "rollback" release rollback stable v0.2.0 --dry-run; same "all as before" "$(everything)" "$before"
  # Another list named from outside is neither read nor written.
  echo '{}' > "$W/other.json"; DING_RELEASES_FILE=$W/other.json yes "with another list" release rollback stable v0.2.0 --dry-run; same "other list" "$(cat "$W/other.json")" "{}"
  echo x > stray; no "a real one would stop" release rollback stable v0.2.0 --dry-run; says "Would stop"; rm stray
}
# Finding 9 and the caches.
try_retention() {
  # Starting the app is tried elsewhere, so here it counts as done.
  local i dir; for i in 1 2 3 4 5 6 7 8; do change; release build nightly; for dir in "$W"/store/builds/*; do shasum -a 256 "$dir/entry.json" | cut -d ' ' -f 1 > "$dir/verified"; done; release publish nightly || { same "nightly $i" failed ok; cat "$W/log" >&2; }; done
  same nightlies "$(main | jq '[.releases[] | select(.channel == "nightly")] | length')" 7
  same "images kept" "$(ls "$W/store/dmg" | wc -l | tr -d ' ')" 8; same "builds kept" "$(ls "$W/store/builds" | wc -l | tr -d ' ')" 0; sound
  # A patch for the stable version doesn't lead nightlies backwards.
  local before=$(latest nightly); package 0.1.2; yes "patch" release publish stable v0.1.2; change; yes "nightly after it" release publish nightly; sound
  no "the pointer stayed" [ "$(latest nightly)" = "$before" ]
}
try_checks_fail() { change; touch "$W/tests_fail"; no "goes out untested" release publish nightly; same online "$(latest nightly)" null; same uploads "$(uploads)" 0; }

# ---- Run them, some side by side. The long ones first ----

if [ -n "${1:-}" ]; then
  if ( world "$1" && "try_$1"; [ $bad = 0 ] || { sed 's/^/    | /' "$W/log" | tail -15; exit 1; } ) > "$top/out" 2>&1; then echo "ok   $1"
  else echo "FAIL $1"; cat "$top/out"; exit 1; fi
  exit
fi
names=$(declare -F | sed -n 's/^declare -f try_//p')
{ echo "retention dry_run ordinary numbers"; echo "$names" | grep -vxE 'retention|dry_run|ordinary|numbers'; } | tr ' ' '\n' | xargs -P 8 -n 1 "$here/releases/release_test.sh" \
  && echo "ok: $(echo "$names" | wc -l | tr -d ' ') trials" || { echo "Some failed."; exit 1; }
