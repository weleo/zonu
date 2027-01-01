#!/bin/bash
# Tries release.sh, site/deploy.sh and nightly/run.sh in everything that may go wrong: ./releases/release_test.sh [NAME]
# Nothing real is touched. The repository, GitHub, the website, Vercel, the compiler and the app are stand-ins in a
# scratch folder. The keeper, verifier and Apple Archive are real.
set -uo pipefail
cd "$(dirname "$0")/.."
here=$PWD
top=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$top"' EXIT
[ -n "${KEEPER:-}" ] || { KEEPER=$top/keeper; blood build zonu.release.main -o "$KEEPER" > "$top/log" 2>&1 || { cat "$top/log"; exit 1; }; }
export KEEPER
# Compile once before the stand-ins take over. Only test keys, in this private
# scratch directory outside every test repository. No production signer here.
if [ -z "${TEST_VERIFIER:-}" ]; then
  export TEST_VERIFIER=$top/verifier TEST_SIGNER=$top/signer
  swiftc -target arm64-apple-macosx15.0 tools/update_key.swift -o "$TEST_VERIFIER" || exit 1
  swiftc releases/test-key.swift -o "$TEST_SIGNER" || exit 1
fi

# ---- Stand-ins ----

bin=$top/bin; mkdir "$bin"
tool() { { echo '#!/bin/bash'; cat; } > "$bin/$1"; chmod +x "$bin/$1"; }
tool swiftc <<< 'cp "$TEST_VERIFIER" "${!#}"'
tool otool <<< 'if [ -f "$W/http" ]; then echo "http://localhost"; fi'
tool nm <<< 'echo " T _up_get"; if [ -f "$W/trial" ]; then echo " T _up_die"; fi'
tool blood <<END
case "\$1 \${2:-}" in
  "run zonu.release.main") shift 3; exec "$KEEPER" "\$@" ;;
  "run zonu.changelog.main") echo '{"added":["Something."],"changed":[],"fixed":[],"removed":[],"deprecated":[],"security":[]}' ;;
  "run zonu.final.main") [ ! -f "\$W/unsound" ] || { echo "/ has no title" >&2; exit 1; } ;;
  "lint ") echo "ok: 0 lint findings" ;;
  "test ") [ ! -f "\$W/tests_fail" ] || { echo "a test failed"; exit 1; } ;;
esac
END
# The stored files are $W/github/NAME. One in $W/starter/NAME takes the name, but was never finished and isn't served.
tool gh <<'END'
[ "$1" != api ] || {
  shift; method=GET; how=.; raw=
  while [ $# -gt 0 ]; do case $1 in
    --hostname) [ "$2" = github.com ] || exit 1; shift 2 ;;
    --method) method=$2; shift 2 ;;
    --jq) how=$2; shift 2 ;;
    -H) [ "$2" = "Accept: application/octet-stream" ] && raw=1; shift 2 ;;
    -f) name=${2#name=}; shift 2 ;;
    --paginate) shift ;;
    *) path=$1; shift ;;
  esac; done
  [ $method = GET ] || echo "$method" >> "$W/changes"
  [ ! -f "$W/api_down" ] || { echo "gh: HTTP 502" >&2; exit 1; }
  number() { basename "$1" | cksum | cut -d ' ' -f 1; }
  case "$method $path" in
    "GET repos/weleo/zonu/releases/tags/zonu-files") echo '{"id":7}' | jq -r "$how" ;;
    "GET repos/weleo/zonu/releases/7/assets"*)
      for file in "$W"/github/* "$W"/starter/*; do
        [ -f "$file" ] || continue
        state=uploaded; sum=sha256:$(shasum -a 256 "$file" | cut -d ' ' -f 1)
        case $file in "$W"/starter/*) state=starter; sum= ;; esac
        [ ! -f "$W/no_digest" ] || sum=
        jq -nc --arg name "${file##*/}" --arg state "$state" --arg sum "$sum" --argjson id "$(number "$file")" --argjson size "$(stat -f %z "$file")" \
          '{id: $id, name: $name, state: $state, size: $size, digest: (if $sum == "" then null else $sum end)}'
      done | jq -s . | jq -rc "$how" ;;
    "GET repos/weleo/zonu/releases/assets/"* | "PATCH repos/weleo/zonu/releases/assets/"*)
      for file in "$W"/github/*; do
        [ -f "$file" ] && [ "$(number "$file")" = "${path##*/}" ] || continue
        if [ $method = GET ]; then [ -n "$raw" ] && cat "$file"; exit; fi
        [ ! -f "$W/fail_rename" ] && [ ! -e "$W/github/$name" ] && [ ! -e "$W/starter/$name" ] && mv "$file" "$W/github/$name"; exit
      done
      exit 1 ;;
    *) exit 1 ;;
  esac
  exit
}
[ "$1 $2 $3 $5 $6" = "release upload zonu-files --repo github.com/weleo/zonu" ] || exit 1
echo upload >> "$W/changes"
file=$W/github/${4##*/}
[ ! -e "$file" ] && [ ! -e "$W/starter/${4##*/}" ] && [ ! -f "$W/refuse-${4##*.}" ] || exit 1
if [ -f "$W/fail_starter" ]; then mkdir -p "$W/starter"; : > "$W/starter/${4##*/}"; exit 1; fi
if [ -f "$W/fail_empty" ]; then : > "$file"; exit 1; fi
if [ -f "$W/fail_partial" ]; then head -c 3 "$4" > "$file"; exit 1; fi
cp "$4" "$file" || exit 1
if [ -f "$W/damage" ]; then echo damaged > "$file"; fi
if [ -f "$W/fail_after" ]; then exit 1; fi
END
# The web is \$W/web/NUMBER, one folder for each deployment, and \$W/current names the one people get.
tool curl <<'END'
while [ $# -gt 0 ]; do case $1 in -o) out=$2; shift 2 ;; -w) says=1; shift 2 ;; --max-time) shift 2 ;; http*) url=$1; shift ;; *) shift ;; esac; done
path=${url#*://*/}; path=${path%%\?*}; [ -n "$path" ] || { path=index.html; front=1; }; file=$W/web/$(cat "$W/current" 2>/dev/null)/$path
if [[ $url = https://github.com/weleo/zonu/releases/download/zonu-files/* ]]; then
  [ ! -f "$W/offline" ] || exit 6
  file=$W/github/${url##*/}
fi
if [ -f "$W/check_lock" ] && [ "$path" = Zonu.dmg ] && [ "$(cat "$W/current")" != 1 ]; then
  touch "$W/checked_lock"
  if /usr/bin/lockf -k -s -t 0 "$HOME/.zonu-releases/lock" true 9>&-; then touch "$W/unlocked"; fi
fi
# Without a network there is no code, only a failure.
if [ -f "$W/no_network" ]; then [ -z "${says:-}" ] || printf 000; echo "curl: (6) Could not resolve host" >&2; exit 6; fi
code=200; if [ -f "$W/unwell" ]; then code=503; elif [ -f "$file" ]; then cp "$file" "$out"; else code=404; fi
# The front door may answer in another way than with a page: \$W/front.
if [ -n "${front:-}" ] && [ -f "$W/front" ]; then code=$(cat "$W/front"); fi
# With -w it says the code, and otherwise fails with it, like curl -f.
if [ -n "${says:-}" ]; then printf $code; else [ $code = 200 ]; fi
END
# Like the real one, 69.10.0: whatever isn't a success goes to the error output only, with the number at its end, and
# ends with 1. That includes a plain "not found". \$W/quiet are the calls it doesn't answer.
tool vercel <<'END'
echo "$*" >> "$W/vercel.log"
refuse() { echo '<claude-code-hint v="1" type="plugin" value="vercel" />' >&2; echo "Error: $1" >&2; exit 1; }
if [ -f "$W/quiet" ] && grep -qE "$(cat "$W/quiet")" <<< "$*"; then refuse "pretend that nobody is there (503)"; fi
case "$1 ${2:-}" in
  "api /v9/projects/"*/domains/*) name=${2##*/}; id=${2#/v9/projects/}; id=${id%%/*}
    # Another project's address isn't found under this one.
    jq -ce --arg id "$id" 'select(.projectId == $id)' "$W/domains/$name" 2>/dev/null || refuse "The domain \"$name\" is not assigned to \"$id\". (404)"; exit ;;
  "api /v9/projects/"*) cat "$W/projects/${2##*/}" 2>/dev/null || refuse "Project not found. (404)"; exit ;;
  "api /v13/deployments/site.test") id=$(cat "$W/current" 2>/dev/null) || refuse "The deployment could not be found (404)"; echo "{\"id\":\"$id\"}"; exit ;;
esac
case $1 in
  inspect) case $2 in *site.test) id=$(cat "$W/current" 2>/dev/null) || refuse "Can't find the deployment \"$2\" under the context \"weleo\"" ;; *) id=${2#https://zonu-}; id=${id%%-*} ;; esac; echo "{\"id\":\"$id\"}" ;;
  deploy)
    [ ! -f "$W/no_upload" ] || { echo "Error: pretend failure" >&2; exit 1; }
    id=$(($(ls "$W/web" | sort -n | tail -1) + 1)); cp -R . "$W/web/$id"; rm -rf "$W/web/$id/.vercel"
    [ ! -f "$W/first_in_front" ] || [ -f "$W/current" ] || echo $id > "$W/current"
    [ ! -f "$W/lose_feed" ] || rm -rf "$W/web/$id/updates"
    [ ! -f "$W/lose_archive" ] || rm -f "$W/web/$id/downloads/"*.aar
    [ ! -f "$W/lose" ] || rm -rf "$W/web/$id/downloads"
    echo "https://zonu-$id-somebody.vercel.app"
    if [ -f "$W/wait" ]; then touch "$W/waiting"; for ((i = 0; i < 400; i++)); do [ -f "$W/wait" ] || break; sleep 0.05; done; fi ;;
  api) id=${2#*deployments/}; id=${id%/files}
    cd "$W/web/$id" && find . -type f | sed 's|^\./||' | while read -r f; do
      jq -n --arg f "$f" --arg s "$(shasum "$f" | cut -d ' ' -f 1)" 'reduce ($f | split("/") | reverse[1:][]) as $d ({type: "file", name: ($f | split("/") | last), uid: $s}; {type: "directory", name: $d, children: [.]})'
    done | jq -s '[{type: "directory", name: "src", children: .}]' ;;
  promote) id=${2#https://zonu-}; echo "${id%%-*}" > "$W/current"
    [ ! -f "$W/lose_after" ] || rm -f "$W/web/$(cat "$W/current")/updates/stable.txt"
    [ ! -f "$W/kill_after" ] || { rm "$W/kill_after"; kill -9 "$(cat "$W/pid")"; sleep 0.2; }
    [ ! -f "$W/unwell_after" ] || mv "$W/unwell_after" "$W/unwell" ;;
esac
END
# An image is a tar of what would be in it.
tool hdiutil <<'END'
[ "$1" != attach ] || { while [ $# -gt 1 ]; do [ "$1" != -mountpoint ] || at=$2; shift; done; tar -xf "$1" -C "$at"; }
END
# What a signature says is in \$W/signature, if a trial wants another one than Apple does.
tool codesign <<'END'
case "$1 $2" in
  "-d --entitlements") cat "$W/entitlements" 2>/dev/null || true ;;
  -d*" "*) if [ "$1" = -dvv ] && { [[ ${!#} = *.dylib ]] || [ -d "${!#}/Contents/Frameworks" ]; }; then
      printf 'flags=0x10000(runtime)\nTimestamp=today\nTeamIdentifier=TEAM123456\n' >&2; exit 0
    fi
    echo "Identifier=$(plutil -extract CFBundleIdentifier raw "${!#}/Contents/Info.plist")" >&2
    if [ "$1" = -dvv ]; then
      if [ -f "$W/signature" ]; then cat "$W/signature"
      elif [ -s "${!#}/Contents/signed" ]; then printf 'CodeDirectory v=20500 size=9 flags=0x10000(runtime) hashes=9+7 location=embedded\nTimestamp=30 Dec 2026 at 12:00:00\nTeamIdentifier=TEAM\n'
      else printf 'CodeDirectory v=20400 size=9 flags=0x2(adhoc) hashes=9+3 location=embedded\nTeamIdentifier=not set\n'; fi >&2
    fi ;;
esac
END
# Apple. It answers what is in \$W/apple, or Accepted, and a ticket is one more line at the end of the image.
tool xcrun <<'END'
echo "$*" >> "$W/xcrun.log"
case "$1 $2" in
  "notarytool submit") [ ! -f "$W/apple_quiet" ] || { echo "Error: no such profile" >&2; exit 1; }
    echo "{\"id\":\"submission-1\",\"status\":\"$(cat "$W/apple" 2>/dev/null || echo Accepted)\"}" ;;
  "notarytool log") echo "the reasons Apple gives" ;;
  "stapler staple") [ ! -f "$W/no_ticket" ] || exit 65; echo "ticket from Apple" >> "$3" ;;
  "stapler validate") if [ -d "$3" ]; then [ -f "$3/Contents/ticket" ] && [ ! -f "$W/no_app_ticket" ]; exit; fi
    [ "$(tail -n 1 "$3" | tr -d '\0')" = "ticket from Apple" ] || { echo "does not have a ticket stapled to it" >&2; exit 65; } ;;
esac
END
tool spctl <<'END'
[ ! -f "$W/spctl_$3" ] || { cat "$W/spctl_$3" >&2; exit 3; }
echo "source=$(cat "$W/source" 2>/dev/null || echo Notarized Developer ID)" >&2
END
tool lipo <<< 'echo arm64'
tool vtool <<< 'echo "    minos 15.0"'
tool sandbox-exec <<< 'shift 2; exec "$@"'
tool git <<'END'
if [ "$1" = archive ] && [ -f "$W/watch_archive" ]; then touch "$W/archived"; fi
# Pushing to main can be made to fail, before or after it arrived there.
if [ "$1" = push ] && [ -f "$W/no_push" ]; then exit 17; fi
/usr/bin/git "$@"; code=$?
if [ "$1" = push ] && [ -f "$W/push_unsure" ]; then rm "$W/push_unsure"; exit 17; fi
if [ "$1" = push ] && [ -f "$W/kill_recorded" ]; then rm "$W/kill_recorded"; kill -9 "$(cat "$W/pid")"; sleep 0.2; fi
exit $code
END

# The app and its bundle, as far as release.sh looks at them. Each build is different, as real images are.
app='#!/bin/bash
stable="$HOME/Library/Application Support/Zonu"
if [ "$(basename "$0")" = zonu ]; then dir=$ZONU_HOME; else dir=${ZONU_NIGHTLY_HOME:-$HOME/Library/Application Support/Zonu Nightly}
  { [ "$dir" != "$stable" ] && { [ ! -f "$dir/zonu.json" ] || [ -f "$dir/mark" ]; }; } || exit 1; fi
mkdir -p "$dir"; touch "$dir/zonu.json" "$dir/mark"; exec sleep 5'
bundle='#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
name=Zonu image=Zonu id=nu.zo.app program=zonu; [ "$1" = stable ] || { name="Zonu Nightly" image=Zonu-Nightly id=$id.nightly program=zonu-nightly; }
out=${ZONU_OUT:-build}; at=$out/x/$name.app/Contents; mkdir -p "$at/MacOS" "$at/Resources"; cp LICENSE THIRD_PARTY_NOTICES.md "$at/Resources/"
echo "${ZONU_SIGN:-}" | grep . > "$at/signed" || true; cp mac/app "$at/MacOS/$program"; chmod +x "$at/MacOS/$program"; date +%s%N > "$at/stamp"; echo $RANDOM$RANDOM >> "$at/stamp"
jq -n --arg id $id --arg name "$name" --arg v "$ZONU_VERSION" --arg b "$ZONU_BUILD" --arg c "$1" --arg m "$ZONU_COMMIT" --arg p $program \
  "{CFBundleIdentifier: \$id, CFBundleDisplayName: \$name, CFBundleShortVersionString: (\$v | split(\"-\")[0]), CFBundleVersion: \$b, ZonuVersion: \$v, ZonuChannel: \$c, ZonuCommit: \$m, CFBundleExecutable: \$p}" > "$at/i.json"
plutil -convert xml1 -o "$at/Info.plist" "$at/i.json"; rm "$at/i.json"
if [ -s "$at/signed" ] && [[ $ZONU_VERSION != 0.[012].* ]]; then
  keys=releases/updates/$1.keys
  mkdir "$at/Frameworks"
  for which in update sync; do echo library > "$at/Frameworks/libzonu-$which-$ZONU_BUILD.dylib"; done
  plutil -insert ZonuUpdateKey -string "$(head -1 "$keys")" "$at/Info.plist"
  plutil -insert ZonuRecoveryKey -string "$(tail -1 "$keys")" "$at/Info.plist"
  plutil -insert ZonuUpdateTeam -string TEAM123456 "$at/Info.plist"
  plutil -insert ZonuBuildTime -string "$(date +%s)" "$at/Info.plist"
  plutil -insert LSMinimumSystemVersion -string 15.0 "$at/Info.plist"
  if [ -n "${ZONU_NOTARY:-}" ]; then touch "$W/bundle-sent" "$at/ticket"; fi
  if [ -f "$W/link" ]; then ln -s signed "$at/link"; fi
  cp -R "$out/x/$name.app" "$out/"
  if [ -f "$W/other" ]; then echo changed >> "$at/stamp"; fi
fi
ln -s /Applications "$out/x/Applications"
tar -cf "$out/$image.dmg" -C "$out/x" .'

# ---- One world for each trial ----

team=team_aLTRrlbvMtMPWIuU1zPqe09K
# What Vercel knows: project ID NAME [TEAM], and domain NAME [CHANGE]
project() { echo "{\"id\":\"$1\",\"name\":\"$2\",\"accountId\":\"${3:-$team}\"}" > "$W/projects/$1"; }
domain() { jq -nc --arg name "$1" "{name: \$name, projectId: \"prj_zonu\", redirect: null, verified: true} | ${2:-.}" > "$W/domains/$1"; }
# A project with this release tooling, 0.1.0 online, GitHub in $W/origin.git, and the current folder in $W/repo.
world() {
  export W=$top/$1; mkdir -p "$W/repo" "$W/web/1/downloads" "$W/home" "$W/projects" "$W/domains"
  project prj_zonu zonu; project prj_ding ding; project prj_else zonu team_else; domain site.test; domain www.site.test '.redirect = "site.test"'
  export HOME=$W/home PATH=$bin:/usr/bin:/bin:/usr/sbin:/sbin:$(dirname "$(command -v jq)") ZONU_SITE=http://site.test ZONU_RELEASES=$W/store ZONU_LAUNCH=15 ZONU_WAITS=0 VERCEL_PROJECT_ID=prj_zonu VERCEL_ORG_ID=$team
  export GIT_AUTHOR_NAME=x GIT_AUTHOR_EMAIL=x@example.invalid GIT_COMMITTER_NAME=x GIT_COMMITTER_EMAIL=x@example.invalid GIT_CONFIG_GLOBAL=/dev/null
  unset ZONU_PUBLISH_LOCK ZONU_RELEASES_FILE ZONU_HOME ZONU_NIGHTLY_HOME ZONU_SIGN ZONU_NOTARY ZONU_RUNTIME
  cd "$W/repo"
  mkdir -p site mac core releases
  # A stable publish runs these stand-ins so a trial can never start the suite again.
  printf '#!/bin/bash\nexit 0\n' | tee mac/bundle_test.sh > releases/release_test.sh
  chmod +x mac/bundle_test.sh releases/release_test.sh
  cp "$here"/site/{deploy.sh,stamp.sh,vercel.json} site/; cp -R "$here"/releases/{release.sh,shared.sh,archive.sh,feeds.sh,deploy-updates.sh,fetch.sh,assets.sh,nightly} releases/
  printf '<p>Version 0.0.0 · 0.0 MB</p>\n<!-- checksum: -->\n' > site/index.html; echo Licence | tee LICENSE > THIRD_PARTY_NOTICES.md; touch site/style.css site/zonu.js site/quick.js CHANGELOG.md core/build.blood
  printf '/build/\n.vercel\n' > .gitignore; echo "$app" > mac/app; echo "$bundle" > mac/bundle.sh; chmod +x mac/bundle.sh
  jq -n '{LSMinimumSystemVersion: "15.0"}' > mac/i.json; plutil -convert xml1 -o mac/Info.plist mac/i.json
  printf 'package {\n  version: "0.1.0"\n}\n' > package.blood
  echo FIRST > "$W/web/1/downloads/Zonu-0.1.0.dmg"; cp "$W/web/1/downloads/Zonu-0.1.0.dmg" "$W/web/1/Zonu.dmg"
  jq -n --arg sum "$(shasum -a 256 "$W/web/1/Zonu.dmg" | cut -d ' ' -f 1)" --arg commit "$(printf '%040d' 1)" '{schema: 1, lastBuild: 1, latest: {stable: "0.1.0", nightly: null}, releases: [
    {version: "0.1.0", channel: "stable", date: "2026-01-01T00:00:00Z", commit: $commit, tag: "v0.1.0", build: 1, minMacOS: "15.0", arch: "arm64",
     url: "https://zo.nu/downloads/Zonu-0.1.0.dmg", sizeBytes: 6, sha256: $sum,
     notes: {added: ["The first one."], changed: [], fixed: [], removed: [], deprecated: [], security: []}, benchmarks: null, yanked: false}]}' > releases/releases.json
  git init -q -b main . && git add -A && git commit -qm Start
  git init -q --bare -b main "$W/origin.git"; git remote add origin "$W/origin.git"; git push -q origin main; git fetch -q
  cp releases/releases.json "$W/web/1/"; git rev-parse HEAD > "$W/web/1/commit.txt"; echo 1 > "$W/current"; touch "$W/log"
}
# The same, but nothing was ever published: an empty list, no deployment, and "not found" at every address.
nothing_yet() {
  rm -rf "$W/web/1" "$W/current"
  echo '{"schema":1,"lastBuild":0,"latest":{"stable":null,"nightly":null},"releases":[]}' | jq . > releases/releases.json; git commit -qam Empty; git push -q origin main
}
# The folder is linked to a project at Vercel, and nothing outside of it says which: linked ID NAME [TEAM]
linked() { unset VERCEL_PROJECT_ID VERCEL_ORG_ID; mkdir -p site/.vercel; echo "{\"orgId\":\"${3:-$team}\",\"projectId\":\"$1\",\"projectName\":\"$2\"}" > site/.vercel/project.json; }
change() { echo "$RANDOM$RANDOM" >> news; git pull -q --ff-only origin main; git add -A; git commit -qm "${1:-Change}"; git push -q origin main; }
package() { printf 'package {\n  version: "%s"\n}\n' "$1" > package.blood; change "Zonu $1"; git tag -a "v$1" -m "Zonu $1"; git push -q origin "v$1"; }
release() { ./releases/release.sh "$@" < /dev/null > "$W/log" 2>&1; }
web() { cat "$W/web/$(cat "$W/current")/$1" 2>/dev/null; }
latest() { web releases.json | jq -r ".latest.$1"; }
main() { git -C "$W/origin.git" show main:releases/releases.json; }
head_of_main() { git -C "$W/origin.git" rev-parse main; }
uploads() { cat "$W/vercel.log" 2>/dev/null | grep -c '^deploy'; }

bad=0
yes() { # WHAT COMMAND…
  local what=$1; shift
  "$@" > /dev/null 2>&1 || {
    echo "  NOT: $what (exit $?)" >&2; bad=1
    # The next release overwrites this log, even if the trial has already failed.
    if [ "$1" = release ]; then cat "$W/log" >&2; fi
  }
}
no() { local what=$1; shift; if "$@" > /dev/null 2>&1; then echo "  NOT: $what" >&2; bad=1; fi; }
same() { if [ "$2" != "$3" ]; then echo "  $1: \"$2\", not \"$3\"" >&2; bad=1; fi; }
says() { grep -qF -- "$1" "$W/log" || { echo "  doesn't say \"$1\"" >&2; tail -6 "$W/log" >&2; bad=1; }; }
# Whatever a trial does without yes or no has to work as well, or what follows looks at something else than it says.
# Bash comes here after each failed command that nothing looks at. Only the steps of the trial itself count, not what
# happens inside of its helpers.
step_failed() { # CODE COMMAND
  [ $BASH_SUBSHELL = 1 ] || return 0
  case ${FUNCNAME[1]} in try_*|main) echo "  NOT: a step in between: $2 (exit $1)" >&2; bad=1 ;; *) return 0 ;; esac
  case $2 in ./releases/release.sh*) tail -20 "$W/log" >&2 ;; esac
}
# What has to be true whenever nothing is half done.
sound() {
  same "record online" "$(web releases.json | jq -c '[.lastBuild, .latest, .releases[].version]')" "$(main | jq -c '[.lastBuild, .latest, .releases[].version]')"; yes "record online" cmp <(web releases.json) <(main)
  local v sum url
  while read -r url sum; do same "$url" "$(web "downloads/${url##*/}" | shasum -a 256 | cut -d ' ' -f 1)" "$sum"; done < <(main | jq -r '.releases[] | "\(.url) \(.sha256)"')
  v=$(main | jq -r '.latest.stable as $v | .releases[] | select(.version == $v) | .sha256'); same Zonu.dmg "$(web Zonu.dmg | shasum -a 256 | cut -d ' ' -f 1)" "$v"
}
# Runs release.sh so that the stand-ins can cut it off, together with deploy.sh.
cut_off() {
  local code=0
  bash -c 'echo $$ > "$W/pid"; exec ./releases/release.sh "$@"' x "$@" < /dev/null > "$W/log" 2>&1 || code=$?
  # What it had started goes on for a moment, and the lock with it.
  for ((i = 0; i < 100; i++)); do /usr/bin/lockf -s -t 0 -k "$HOME/.zonu-releases/lock" true && break; sleep 0.1; done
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
try_overlap() {
  package 0.2.0; touch "$W/wait"; ./site/deploy.sh > "$W/site.log" 2>&1 & local site=$!
  while [ ! -f "$W/waiting" ] && kill -0 $site 2>/dev/null; do sleep 0.05; done
  [ -f "$W/waiting" ] || { echo "  NOT: the website gets as far as Vercel" >&2; cat "$W/site.log" >&2; bad=1; return; }
  no "a release while the website goes out" release publish stable v0.2.0; says "at work"
  no "a second website" ./site/deploy.sh
  # Somebody on another Mac, where this lock isn't.
  cp -R "$W/web/1" "$W/web/9"; echo other > "$W/web/9/other"; echo 9 > "$W/current"
  rm "$W/wait"; no "the website over somebody else's" wait $site
  yes "says why" grep -q "Somebody else published" "$W/site.log"; same current "$(cat "$W/current")" 9
}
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
try_stable_gate() {
  # Fail either stand-in on demand, without changing the checkout after tagging.
  printf '#!/bin/bash\n[ ! -f "$W/fail-bundle" ]\n' > mac/bundle_test.sh
  printf '#!/bin/bash\n[ ! -f "$W/fail-release" ]\n' > releases/release_test.sh
  package 0.2.0
  touch "$W/no_upload"
  no "finishes without upload" release publish stable v0.2.0
  says "not online yet"
  rm "$W/no_upload"
  local head=$(head_of_main) attempts=$(uploads)
  touch "$W/fail-bundle" "$W/fail-release"
  no "resumes with broken bundle tests" release publish stable v0.2.0
  says "Bundle tests failed"
  yes "dry resume skips suites" release publish stable v0.2.0 --dry-run
  rm "$W/fail-bundle"
  no "resumes with broken release trials" release publish stable v0.2.0
  says "Release trials failed"
  same "unchanged record" "$(head_of_main)" "$head"
  same "no further upload" "$(uploads)" "$attempts"
  same "still online" "$(latest stable)" 0.1.0
  rm "$W/fail-release"
  yes "resumes after both pass" release publish stable v0.2.0
  same "record resumed" "$(latest stable)" 0.2.0
  sound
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
  exec 8>> "$HOME/.zonu-releases/lock"; /usr/bin/lockf -s -t 0 8
  no "runs while locked" ./releases/nightly/run.sh 8>&-; same "copy untouched" "$(git -C "$W/store/repository" rev-parse HEAD)" "$head"
  exec 8>&-; rm "$W/store/repository/mine"
  yes "runs again" ./releases/nightly/run.sh; sound
}
try_other_bytes() {
  package 0.2.0; yes "0.2.0" release publish stable v0.2.0; local sum=$(web Zonu.dmg | shasum)
  # Main forgets the release, and the same version is built again.
  jq '.releases |= .[1:] | .latest.stable = "0.1.0" | .lastBuild = 1' <(main) > "$W/list"; git pull -q origin main; cp "$W/list" releases/releases.json; git commit -qam Lost; git push -q origin main
  no "the same version with other bytes" release publish stable v0.2.0; same "still the old one" "$(web Zonu.dmg | shasum)" "$sum"
  no "the website without it" ./site/deploy.sh; same "still the old one" "$(web Zonu.dmg | shasum)" "$sum"
  same uploads "$(uploads)" 1
}
try_edited_record() {
  local edit; for edit in '.releases[0].sha256 = ("0" * 64)' '.releases[0].url |= sub("Zonu-"; "New-")' '.releases[0].sizeBytes = 7' '.releases[0].build = 0'; do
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
try_publish_lock() {
  local take='. releases/shared.sh; lock'
  mkdir -p "$HOME/.zonu-releases/lock"
  no "unusable lock" ./site/deploy.sh
  no "read production without a lock" test -f "$W/vercel.log"
  rmdir "$HOME/.zonu-releases/lock"
  no "lost descriptor" /bin/bash -c "$take; exec 9>&-; lock"
  no "replaced lock" /bin/bash -c "$take; mv ~/.zonu-releases/lock ~/.zonu-releases/old; touch ~/.zonu-releases/lock; lock"
  exec 8>> "$HOME/.zonu-releases/lock"; /usr/bin/lockf -s -t 0 8 || exit 1
  ZONU_RELEASES=$W/other ZONU_LOCK=$W/other-lock no "split by cache" ./site/deploy.sh 8>&-
  no "second publisher reached Vercel" test -f "$W/vercel.log"
  exec 8>&-

  # The runner hands off with exec, then release.sh calls the deployment twice.
  change; touch "$W/check_lock"
  yes "nested publish" /bin/bash -c "$take; exec ./releases/release.sh publish nightly"
  yes "checked during live verification" test -f "$W/checked_lock"
  no "unlocked during verification" test -f "$W/unlocked"
  yes "released on exit" /bin/bash -c "$take"
  sound
}

try_asset_record() {
  mkdir -p "$W/github" "$HOME/.zonu-releases"
  touch "$HOME/.zonu-releases/github"
  change
  local before=$(head_of_main)
  yes "rehearse" release publish nightly --dry-run
  same "no uploads in rehearsal" "$(ls "$W/github")" ""
  for fault in refuse-dmg offline damage; do
    touch "$W/$fault"
    no "record despite $fault" release publish nightly
    says "Could not verify the GitHub copies"
    same "still unrecorded" "$(head_of_main)" "$before"
    rm "$W/$fault"
  done
  touch "$W/no_upload"
  no "website upload interrupted" release publish nightly
  says "Recorded, but not online yet"
  rm "$W/no_upload"; rm -rf "$W/store"
  yes "finish from GitHub alone" release publish nightly
  sound
}

try_assets() {
  . releases/shared.sh; . releases/assets.sh; lock
  mkdir -p "$W/github" "$HOME/.zonu-releases" "$W/files"
  echo image > "$W/files/test.dmg"; echo zip > "$W/files/test.aar"
  local dmg=$(shasum -a 256 "$W/files/test.dmg" | cut -d ' ' -f 1) aar=$(shasum -a 256 "$W/files/test.aar" | cut -d ' ' -f 1)
  jq -n --arg d "$dmg" --arg a "$aar" '{version:"1",url:"https://site.test/test.dmg",sizeBytes:6,sha256:$d,
    update:{url:"https://site.test/test.aar",sizeBytes:4,sha256:$a}}' > "$W/entry"
  jq '{releases:[.], latest:{stable:"1"}}' "$W/entry" > "$W/list"
  yes "off by default" save_assets "$W/entry" "$W/files" "$W"
  same "no files" "$(ls "$W/github")" ""
  touch "$HOME/.zonu-releases/github" "$W/refuse-aar"
  no "missing archive" save_assets "$W/entry" "$W/files" "$W"
  yes "image saved" cmp "$W/files/test.dmg" "$W/github/$dmg.dmg"
  rm "$W/refuse-aar"
  yes "resume without replacing image" save_assets "$W/entry" "$W/files" "$W"
  yes "recover both" ./releases/fetch.sh "$W/out" "$W/list"
  yes "alias" cmp "$W/files/test.dmg" "$W/out/Zonu.dmg"
  yes "archive" cmp "$W/files/test.aar" "$W/out/downloads/test.aar"
  rm "$W/store/dmg/test.aar"; echo bad > "$W/github/$aar.aar"
  no "wrong bytes" ./releases/fetch.sh "$W/out" "$W/list"
  no "bad cache" test -f "$W/store/dmg/test.aar"
  no "replace wrong bytes" save_assets "$W/entry" "$W/files" "$W"
  same "left alone" "$(cat "$W/github/$aar.aar")" bad
}

# An upload that failed partway only leaves its temporary name. Nothing is ever removed, whatever has the checksum name.
try_asset_partial() {
  . releases/shared.sh; . releases/assets.sh
  mkdir -p "$W/github" "$W/starter" "$HOME/.zonu-releases" "$W/files"
  touch "$HOME/.zonu-releases/github"; lock
  local sum kind file fault left size=13
  echo a disk image > "$W/files/new"; sum=$(sum_of "$W/files/new")
  store_it() { : > "$W/changes"; asset "$W/out" $size "$sum" $kind "$W/files/$sum.$kind" > "$W/log" 2>&1; }
  changes() { same "changes $fault $kind" "$(tr '\n' ' ' < "$W/changes")" "$1"; }
  leftovers() { (cd "$W" && ls github starter | grep '^upload-' | sort); }
  for kind in dmg aar; do
    # An empty GitHub for each of the two.
    mv "$W/github" "$W/github-before-$kind"; mkdir "$W/github"
    cp "$W/files/new" "$W/files/$sum.$kind"; file=$W/github/$sum.$kind
    # damage: arrives, but with other bytes. fail_after: arrives, but the answer gets lost.
    for fault in fail_starter fail_empty fail_partial damage fail_after fail_rename; do
      touch "$W/$fault"; no "$fault" store_it; rm "${W:?}/${fault:?}"
      no "$fault took the checksum name" ls "$file"
      left=$(leftovers); same "left by $fault" "$(wc -l <<< "$left" | tr -d ' ')" 1
      yes "retry after $fault" store_it
      yes "stored after $fault" cmp "$W/files/new" "$file"
      case $fault in
        fail_after|fail_rename) changes "PATCH "; same "used" "$(leftovers)" "" ;;
        *) changes "upload PATCH "; same "left alone" "$(leftovers)" "$left" ;;
      esac
      yes "again after $fault" store_it; changes ""
      yes "download" asset "$W/out" $size "$sum" $kind
      mv "$W/github" "$W/github-$fault-$kind"; mv "$W/starter" "$W/starter-$fault-$kind"; mkdir "$W/github" "$W/starter"
    done
    # Somebody has to look at these. Neither they nor anything else changes, even if a good upload is waiting.
    cp "$W/files/new" "$W/github/upload-$sum-waiting.$kind"
    for fault in "" "a d" "other bytes.." "a disk image but longer"; do
      printf '%s' "$fault" > "$file"
      no "taken by \"$fault\"" store_it; says "Look at it, remove it by hand"; changes ""
      same "still there" "$(cat "$file")" "$fault"
    done
    # It may still become complete, or be so already.
    mv "$file" "$W/taken-$kind"; cp "$W/files/new" "$W/starter/$sum.$kind"
    fault=starter; no "whole, but unfinished" store_it; says "Look at it, remove it by hand"; changes ""
    yes "still there" cmp "$W/files/new" "$W/starter/$sum.$kind"
    mv "$W/starter/$sum.$kind" "$W/unfinished-$kind"
    fault=api_down; touch "$W/$fault"; no "GitHub doesn't say" store_it; changes ""; rm "${W:?}/${fault:?}"
    # GitHub didn't always note a checksum. The bytes say it as well.
    fault=no_digest; touch "$W/$fault"; yes "without its checksum" store_it; changes "PATCH "; rm "${W:?}/${fault:?}"
  done
}

try_fetches_back() { change; yes "nightly" release publish nightly; rm -rf "$W/store/dmg"; change; yes "without the copies" release publish nightly; sound; same "copies again" "$(ls "$W/store/dmg" | wc -l | tr -d ' ')" 3; }
# Only what is recorded on GitHub's main goes online, whoever calls and with whatever commit.
try_live_commit() {
  local other value
  other=$(git commit-tree HEAD^{tree} -p HEAD -m Local) || exit 1
  touch "$W/watch_archive"
  for value in HEAD "$other"; do
    echo "$value" > "$W/web/1/commit.txt"
    if ./site/deploy.sh --as-live --dry-run > "$W/log" 2>&1; then bad=1; fi
    says "Invalid live commit."
    no "archived pages" test -f "$W/archived"
  done
}
try_at_unrecorded() {
  package 0.2.0; release build stable v0.2.0; cp "$W"/store/builds/0.2.0/*.dmg "$W/store/dmg/"
  # A branch that lists a stable version nobody released, then the same list committed right on top of main.
  git checkout -q -b unpublished
  jq --slurpfile e "$W/store/builds/0.2.0/entry.json" '.lastBuild = 99 | .latest.stable = "0.2.0" | .releases |= [$e[0] | .date = "2026-12-30T00:00:00Z" | .build = 99] + .' releases/releases.json > "$W/list"; cp "$W/list" releases/releases.json; git commit -qam Mine
  no "plain" ./site/deploy.sh; no "--at HEAD" ./site/deploy.sh --at HEAD; no "--as-live --at HEAD" ./site/deploy.sh --as-live --at HEAD
  same uploads "$(uploads)" 0; same online "$(latest stable)" 0.1.0
  yes "a rehearsal of it" ./site/deploy.sh --at HEAD --dry-run; same uploads "$(uploads)" 0
  # On main, but with the list from before.
  git checkout -q main; local old=$(git rev-parse HEAD); touch "$W/no_upload"; no "says it's done" release publish stable v0.2.0; rm "$W/no_upload"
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
  local file=$W/store/dmg/Zonu-0.2.0.dmg args
  yes "a good one" release verify stable v0.2.0; says "Starts, and stays open"
  yes "without the copy, from the website" eval 'mv "$file" "$W/kept"; release verify stable v0.2.0'
  echo bad > "$file"; no "a damaged one" release verify stable v0.2.0; says "SHA-256 is"
  no "a damaged one, dry" release verify stable v0.2.0 --dry-run
  rm "$file" "$W/web/$(cat "$W/current")"/downloads/*; no "one that is nowhere" release verify stable v0.2.0; says "is neither in"
  # No version gets away with less: the 0.1.0 of this trial is no image at all.
  git tag -a v0.1.0 -m x "$(git rev-list --max-parents=0 HEAD)"; git push -q origin v0.1.0; no "0.1.0 without a look into it" release verify stable v0.1.0
  # main has nothing new since this one.
  change; no "a nightly without the stable image" release publish nightly; says "Zonu 0.2.0 is neither in"; cp "$W/kept" "$file"; yes "nightly out" release publish nightly; yes "a nightly" release verify nightly
  rm "$W"/store/dmg/Zonu-Nightly-* "$W/web/$(cat "$W/current")"/downloads/*; no "a nightly that is nowhere" release verify nightly; says "is neither in"
}
try_two_tags() {
  package 0.2.0; yes "built" release build stable v0.2.0
  git tag -a v0.2.1 -m x; git push -q origin v0.2.1
  local does; for does in build verify publish; do no "$does v0.2.1" release $does stable v0.2.1 --dry-run; says "package.blood at v0.2.1 says version 0.2.0"; done
}
try_forged_cache() {
  package 0.2.0; release build stable v0.2.0; local dir=$W/store/builds/0.2.0 key
  for key in ZonuVersion ZonuCommit CFBundleVersion ZonuChannel CFBundleIdentifier; do
    rm -rf "$W/x"; mkdir "$W/x"; tar -xf "$dir/Zonu-0.2.0.dmg" -C "$W/x"; plutil -replace $key -string other "$W/x/Zonu.app/Contents/Info.plist"; cp -R "$dir" "$W/keep"
    tar -cf "$dir/Zonu-0.2.0.dmg" -C "$W/x" .; jq --arg s "$(shasum -a 256 "$dir/Zonu-0.2.0.dmg" | cut -d ' ' -f 1)" --argjson n "$(stat -f %z "$dir/Zonu-0.2.0.dmg")" '.sha256 = $s | .sizeBytes = $n' "$dir/entry.json" > "$W/e"; cp "$W/e" "$dir/entry.json"
    shasum -a 256 "$dir/entry.json" | cut -d ' ' -f 1 > "$dir/verified"
    no "takes another $key" release publish stable v0.2.0; rm -rf "$dir"; mv "$W/keep" "$dir"
  done; same online "$(latest stable)" 0.1.0
}
# The first publication on an empty address.
try_first_stable() {
  nothing_yet; package 0.2.0; local before=$(everything)
  yes "rehearsal" release publish stable v0.2.0 --dry-run; same "all as before" "$(everything)" "$before"
  yes "goes out" release publish stable v0.2.0; sound; same stable "$(latest stable)" 0.2.0; same nightly "$(latest nightly)" null
  same "with the pages of main" "$(web commit.txt)" "$(head_of_main)"; same uploads "$(uploads)" 1
  yes "again" release publish stable v0.2.0; says "published already"; same uploads "$(uploads)" 1
  change; yes "then a nightly" release publish nightly; sound; no "there is one" [ "$(latest nightly)" = null ]
}
try_first_cut_off() {
  nothing_yet; package 0.2.0; touch "$W/no_upload"; no "says it's done" release publish stable v0.2.0; says "not online yet"; rm "$W/no_upload"
  # The upload is there, but nobody was let to it.
  touch "$W/lose"; no "with files missing" release publish stable v0.2.0; says "didn't arrive"; no "anything is online" [ -f "$W/current" ]; rm "$W/lose"
  yes "finishes it, and the website alone can" ./site/deploy.sh; sound; same stable "$(latest stable)" 0.2.0
}
# Vercel may put a project's first deployment in front by itself.
try_first_in_front() { nothing_yet; package 0.2.0; touch "$W/first_in_front"; yes "goes out" release publish stable v0.2.0; sound; same stable "$(latest stable)" 0.2.0; }
nothing_happened() { same "GitHub's main" "$(head_of_main)" "$1"; same uploads "$(uploads)" 0; no "asks to promote" grep -q '^promote' "$W/vercel.log"; }
try_first_refused() {
  nothing_yet; change; local head=$(head_of_main) code=0
  no "a nightly first" release publish nightly; says "the first thing there has to be a stable version"; says "Nothing was published"; nothing_happened "$head"
  no "the website alone" eval './site/deploy.sh > "$W/log" 2>&1'; says "the first thing there has to be a stable version"; nothing_happened "$head"
  # Something is there that these scripts didn't put there.
  package 0.2.0; head=$(head_of_main); mkdir "$W/web/1"; echo 1 > "$W/current"; echo hello > "$W/web/1/index.html"
  no "over another website" release publish stable v0.2.0; says "without a list of releases"; nothing_happened "$head"
  rm "$W/current"; mkdir "$W/web/x"; mv "$W/web/1" "$W/x"; echo old > "$W/web/Zonu.dmg"
  no "over a download" release publish stable v0.2.0; says "Zonu.dmg is online, but no list"; nothing_happened "$head"
}
# "Nothing is there" and "nobody answers" are two things.
try_first_no_answer() {
  nothing_yet; package 0.2.0; local head=$(head_of_main) quiet
  touch "$W/no_network"; no "without a network" release publish stable v0.2.0; says "Can't reach"; nothing_happened "$head"; rm "$W/no_network"
  touch "$W/unwell"; no "while the address is unwell" release publish stable v0.2.0; says "answers with 503"; nothing_happened "$head"; rm "$W/unwell"
  for quiet in . site.test /v13/; do
    echo "$quiet" > "$W/quiet"; no "while Vercel doesn't answer: $quiet" release publish stable v0.2.0; says "Vercel doesn't say"; nothing_happened "$head"
  done
  rm "$W/quiet"; yes "then it works" release publish stable v0.2.0; sound
}
try_vercel_quiet() {
  change; local head=$(head_of_main); echo site.test > "$W/quiet"
  no "while Vercel doesn't answer" release publish nightly; says "Vercel doesn't say which deployment is online"; nothing_happened "$head"; same online "$(latest nightly)" null
  no "the website alone" ./site/deploy.sh; same uploads "$(uploads)" 0; rm "$W/quiet"
  # Vercel knows of nothing, but the list is there: online, or in what was seen there last.
  cp -R "$W/web/1/." "$W/web/"; rm "$W/current"
  no "a list and no deployment" release publish nightly; says "Vercel says that nothing is online, but there is a list"; nothing_happened "$head"
  rm -rf "$W"/web/{releases.json,commit.txt,Zonu.dmg,downloads}; mkdir -p "$W/store/online"; cp "$W/web/1/releases.json" "$W/web/1/commit.txt" "$W/store/online/"
  no "a list from before and no deployment" release publish nightly; says "Vercel says that nothing is online, but there is a list"; nothing_happened "$head"
  echo 1 > "$W/current"; yes "then it works" release publish nightly; sound
}
# An address that Vercel knows no deployment of, but where something answers all the same.
try_first_occupied() {
  nothing_yet; package 0.2.0; local head=$(head_of_main) code
  echo hello > "$W/web/index.html"; no "over a page at the front door" release publish stable v0.2.0; says "Something is online at http://site.test/ already, which answers with 200"; says "Nothing was published"; nothing_happened "$head"
  no "the same, dry" release publish stable v0.2.0 --dry-run; says "Would stop: Something is online"; nothing_happened "$head"; rm "$W/web/index.html"
  for code in 308 401 503; do echo $code > "$W/front"; no "over a $code" release publish stable v0.2.0; says "which answers with $code"; nothing_happened "$head"; done
  rm "$W/front"; yes "then it works" release publish stable v0.2.0; sound
}
refused() { # WHAT WORDS
  no "$1" release publish nightly; says "$2"; says "Nothing was published"; nothing_happened "$head"
  no "$1, the website alone" ./site/deploy.sh; no "$1, withdrawing" release rollback stable v0.1.0; nothing_happened "$head"
}
# The checkout from before the new name leads to the old project.
try_other_project() {
  change; local head=$(head_of_main)
  linked prj_ding ding; refused "the old project" 'leads to the Vercel project "ding" and not to "zonu"'
  linked prj_ding zonu; refused "the old project under the new name" 'Vercel calls the project prj_ding "ding"'
  linked prj_gone zonu; refused "a project that is gone" "Vercel doesn't show you a project prj_gone"
  linked prj_zonu zonu; echo projects > "$W/quiet"; refused "a project that Vercel says nothing about" "Vercel doesn't say what the project prj_zonu is called"; rm "$W/quiet"
  export VERCEL_PROJECT_ID=prj_ding VERCEL_ORG_ID=$team; refused "two projects" "names another project than site/.vercel"
  rm -r site/.vercel; refused "the old project from outside" 'Vercel calls the project prj_ding "ding"'
  unset VERCEL_ORG_ID; refused "half a project" "without VERCEL_ORG_ID"
  unset VERCEL_PROJECT_ID; refused "no project" "Not linked to Vercel yet"
  linked prj_zonu zonu; yes "the right one" release publish nightly; sound
}
# Somebody else's project may be called zonu as well.
try_other_team() {
  change; local head=$(head_of_main)
  linked prj_else zonu team_else; refused "another team's zonu" "leads to a project of another team than weleo"
  linked prj_else zonu; refused "another team's zonu under weleo's number" "prj_else belongs to another team than weleo"
  linked prj_zonu zonu; export VERCEL_PROJECT_ID=prj_zonu VERCEL_ORG_ID=team_else; refused "another team from outside" "VERCEL_ORG_ID names another team than weleo"
  rm -r site/.vercel; export VERCEL_PROJECT_ID=prj_else; refused "another team's zonu from outside" "VERCEL_ORG_ID names another team than weleo"
  export VERCEL_PROJECT_ID=prj_zonu VERCEL_ORG_ID=$team; yes "the right one" release publish nightly; sound
}
# Both addresses have to lead to the project.
try_domains() {
  change; local head=$(head_of_main) name
  for name in site.test www.site.test; do
    rm "$W/domains/$name"; refused "without $name" "$name doesn't belong to the Vercel project zonu yet. Add it: vercel domains add $name zonu"
    domain $name '.projectId = "prj_ding"'; refused "$name at another project" "$name doesn't belong to the Vercel project zonu yet"
    domain $name '.verified = false'; refused "$name unverified" "Vercel hasn't verified yet that $name is yours"
    domain $name; echo "domains/$name" > "$W/quiet"; refused "no answer about $name" "Vercel doesn't say whether $name belongs"; rm "$W/quiet"
  done
  domain site.test '.redirect = "www.site.test"'; refused "an address that leads on" "site.test only leads on to www.site.test"
  domain site.test; yes "with both" release publish nightly; sound
}
# Apple's signature and its look at the image, once they are switched on. That it's never asked without them is looked
# at after every trial, at the very end of this file.
asked() { cat "$W/xcrun.log" 2>/dev/null | grep -c "^$1"; }
try_notarised() {
  package 0.2.0; yes "built without" release build stable v0.2.0; local before=$(cat "$W/store/builds/0.2.0/entry.json") sum
  no "Apple without a signature" env ZONU_NOTARY=profile ./releases/release.sh publish stable v0.2.0
  no "Apple with one for this Mac only" env ZONU_NOTARY=profile ZONU_SIGN=- ./releases/release.sh publish stable v0.2.0
  export ZONU_SIGN="Developer ID Application: NAME (TEAM)" ZONU_NOTARY=profile
  no "verifies the build from before" release verify stable v0.2.0; says "isn't notarised, so it isn't used"
  yes "dry" release publish stable v0.2.0 --dry-run; says "nothing is sent to Apple"; says "Not seen by Apple"; no "asks Apple in a dry run" [ -f "$W/xcrun.log" ]
  same "the build from before" "$(cat "$W/store/builds/0.2.0/entry.json")" "$before"
  yes "goes out" release publish stable v0.2.0; says "isn't notarised, so it isn't used"; says "Notarised by Apple, and TeamIdentifier=TEAM"; sound; same stable "$(latest stable)" 0.2.0
  yes "with its ticket" [ "$(web Zonu.dmg | tail -n 1 | tr -d '\0')" = "ticket from Apple" ]
  sum=$(web Zonu.dmg | shasum -a 256 | cut -d ' ' -f 1); same "recorded with its ticket" "$(main | jq -r '.releases[0] | "\(.sha256) \(.sizeBytes)"')" "$sum $(web Zonu.dmg | wc -c | tr -d ' ')"
  same "sent" "$(grep submit "$W/xcrun.log" | sed 's|/.*/||')" "notarytool submit Zonu-0.2.0.dmg --keychain-profile profile --wait --output-format json"; same tickets "$(asked "stapler staple")" 1
  yes "looks at it later" release verify stable v0.2.0; says "Notarised by Apple"
  # Built, and taken again: Apple isn't asked twice.
  package 0.2.1; yes "a nightly" release build nightly; yes "goes out" release publish nightly; says "Built already"; same "sent" "$(asked "notarytool submit")" 2; sound
  unset ZONU_SIGN ZONU_NOTARY; rm "$W/xcrun.log"; yes "without them it's only compared" release verify stable v0.2.0
  package 0.3.0; yes "without them, later" release publish stable v0.3.0; no "asks Apple without being told to" [ -f "$W/xcrun.log" ]
  export ZONU_SIGN=x ZONU_NOTARY=profile; no "one that never had a ticket" release verify stable v0.3.0; says "has no ticket from Apple"
}
# A build from before the signature was changed doesn't go out after it. Apple isn't asked in any of this.
try_signature_changed() {
  package 0.2.0; yes "for this Mac only" release build stable v0.2.0; yes "again" release build stable v0.2.0; says "Built already"
  carries() { tar -xOf "$(ls "$W"/store/builds/*/*.dmg)" "./Zonu.app/Contents/signed" 2>/dev/null; }
  same "signed by" "$(carries)" ""
  export ZONU_RUNTIME=1; yes "with the hardened runtime" release build stable v0.2.0; says "signed another way than now"; yes "again" release build stable v0.2.0; says "Built already"; unset ZONU_RUNTIME
  export ZONU_SIGN="Developer ID Application: NAME (TEAM)"; yes "with a certificate" release build stable v0.2.0; says "signed another way than now"; same "signed by" "$(carries)" "$ZONU_SIGN"
  yes "again" release build stable v0.2.0; says "Built already"
  export ZONU_SIGN="Developer ID Application: OTHER (OTHER)"; yes "with another one" release publish stable v0.2.0; says "signed another way than now"; sound
  same "what is out is signed by" "$(web Zonu.dmg | tar -xOf - ./Zonu.app/Contents/signed)" "$ZONU_SIGN"
}
try_notary_refuses() {
  export ZONU_SIGN="Developer ID Application: NAME (TEAM)" ZONU_NOTARY=profile
  package 0.2.0; local head=$(head_of_main) line
  nothing_built() { same "builds" "$(ls "$W/store/builds")" ""; same "GitHub's main" "$(head_of_main)" "$head"; same uploads "$(uploads)" 0; }
  echo Invalid > "$W/apple"; no "what Apple refuses" release publish stable v0.2.0; says 'says "Invalid"'; says "the reasons Apple gives"; nothing_built; same tickets "$(asked stapler)" 0; rm "$W/apple"
  touch "$W/apple_quiet"; no "without an answer" release publish stable v0.2.0; says "Apple didn't answer"; nothing_built; rm "$W/apple_quiet"
  touch "$W/no_ticket"; no "without a ticket" release publish stable v0.2.0; says "its ticket didn't get onto the image"; nothing_built; rm "$W/no_ticket"
  # Accepted, but a Mac would see something else.
  yes "built" release build stable v0.2.0
  local time="Timestamp=30 Dec 2026" team="TeamIdentifier=TEAM"
  while IFS='|' read -r line words; do
    printf "$line\n" > "$W/signature"; no "signed with $line" release verify stable v0.2.0; says "$words"
  done <<END
flags=0x0(none)\n$time\n$team|without the hardened runtime
flags=0x10000(runtime)\n$time\nTeamIdentifier=not set|names no team
flags=0x10000(runtime)\n$team|has no time
END
  rm "$W/signature"; echo com.apple.security.get-task-allow > "$W/entitlements"; no "open to others" release verify stable v0.2.0; says "get-task-allow"; rm "$W/entitlements"
  echo Developer ID > "$W/source"; no "signed and not notarised" release verify stable v0.2.0; says "one that Apple has seen"; rm "$W/source"
  echo rejected > "$W/spctl_open"; no "an image macOS refuses" release verify stable v0.2.0; says "wouldn't open the image"; rm "$W/spctl_open"
  echo rejected > "$W/spctl_execute"; no "an app macOS refuses" release publish stable v0.2.0; says "wouldn't start the app"; rm "$W/spctl_execute"
  same "GitHub's main" "$(head_of_main)" "$head"; same uploads "$(uploads)" 0; yes "then it works" release publish stable v0.2.0; sound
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
try_numbers() {
  package 0.2.0; change; release build stable v0.2.0; release build nightly
  no "two builds with one number" [ -n "$(jq .build "$W"/store/builds/*/entry.json | sort | uniq -d)" ]
  cp -R "$W/store/builds/0.2.0" "$W/keep"
  yes "the higher one first" release publish nightly; same "the lower one is gone" "$(ls "$W/store/builds")" ""
  cp -R "$W/keep" "$W/store/builds/0.2.0"
  yes "then the other" release publish stable v0.2.0; says "can't go out any more"; sound
  yes "numbers rise by date" [ "$(main | jq -c '[.releases | sort_by(.build)[] | .version]')" = "$(main | jq -c '[.releases | sort_by(.date)[] | .version]')" ]
}
try_arguments() {
  package 0.2.0; local args
  for args in "publish stable v0.2.0 --dryrun" "publish stable v0.2.0 --push" "rollback stable --dryrun" "rollback stable" "publish stable v0.2.0 v0.2.1" "publish nightly v0.2.0" "publish stable" "publish stable 0.2" "publish" "" "-n publish nightly" "publish nightly dry-run"; do
    no "takes: $args" release $args
  done
  no "trial without dry run" ./site/deploy.sh --trial stable unused
  no "deploy --dryrun" ./site/deploy.sh --dryrun; no "deploy with a word" ./site/deploy.sh now; no "run.sh with a word" ./releases/nightly/run.sh --dry-run
  same uploads "$(uploads)" 0; no "a store" [ -d "$W/store/builds" ]; same online "$(latest stable)" 0.1.0
}
everything() { (cd "$W"; find store web origin.git/refs current repo/releases -type f ! -name lock -exec shasum {} + 2>/dev/null | sort); }
try_dry_run() {
  package 0.2.0; local before; mkdir -p "$W/store/builds" "$W/store/dmg"; before=$(everything)
  ZONU_OUT=$W/outside yes "cold" release publish stable v0.2.0 --dry-run; says "Starts, and stays open"; says "nothing was published"; same "all as before" "$(everything)" "$before"
  no "builds outside its folder" [ -e "$W/outside" ]
  yes "plan" release build stable v0.2.0 --dry-run; says "nothing was built"; same "all as before" "$(everything)" "$before"
  release build stable v0.2.0; before=$(everything)
  yes "warm" release publish stable v0.2.0 --dry-run; yes "warm verify" release verify stable v0.2.0 --dry-run; same "all as before" "$(everything)" "$before"
  release publish stable v0.2.0; before=$(everything)
  yes "rollback" release rollback stable v0.2.0 --dry-run; same "all as before" "$(everything)" "$before"
  # Another list named from outside is neither read nor written.
  echo '{}' > "$W/other.json"; ZONU_RELEASES_FILE=$W/other.json yes "with another list" release rollback stable v0.2.0 --dry-run; same "other list" "$(cat "$W/other.json")" "{}"
  echo x > stray; no "a real one would stop" release rollback stable v0.2.0 --dry-run; says "Would stop"; rm stray
}
# Keep seven nightlies and their disk images, and clear the build cache.
try_retention() {
  # Starting the app is tried elsewhere, so here it counts as done.
  local i dir; for i in 1 2 3 4 5 6 7 8; do change; release build nightly; for dir in "$W"/store/builds/*; do shasum -a 256 "$dir/entry.json" | cut -d ' ' -f 1 > "$dir/verified"; done; release publish nightly || { same "nightly $i" failed ok; cat "$W/log" >&2; }; done
  same nightlies "$(main | jq '[.releases[] | select(.channel == "nightly")] | length')" 7
  same "images kept" "$(ls "$W/store/dmg" | wc -l | tr -d ' ')" 8; same "builds kept" "$(ls "$W/store/builds" | wc -l | tr -d ' ')" 0; sound
  # A patch for the stable version doesn't lead nightlies backwards.
  local before=$(latest nightly); package 0.1.2; checked_release publish stable v0.1.2 || return; change; checked_release publish nightly || return; sound
  no "the pointer stayed" [ "$(latest nightly)" = "$before" ]
}
# What tools/final.blood and tools/seo.blood find in the finished website stops everything, whoever publishes.
try_unsound_website() {
  package 0.2.0; local head=$(head_of_main); touch "$W/unsound"
  no "a release" release publish stable v0.2.0; says "/ has no title"; nothing_happened "$head"
  no "the website alone" ./site/deploy.sh; no "a rehearsal" ./site/deploy.sh --dry-run; nothing_happened "$head"; same online "$(latest stable)" 0.1.0
  rm "$W/unsound"; yes "then it works" release publish stable v0.2.0; sound
}
try_checks_fail() { change; touch "$W/tests_fail"; no "goes out untested" release publish nightly; same online "$(latest nightly)" null; same uploads "$(uploads)" 0; }

updates() {
  export ZONU_SIGN="Developer ID Application: NAME (TEAM123456)" ZONU_NOTARY=profile ZONU_LAUNCH=8
  mkdir -p releases/updates "$HOME/Applications/Zonu Update Key.app/Contents/MacOS"
  cp "$TEST_SIGNER" "$HOME/Applications/Zonu Update Key.app/Contents/MacOS/update-key"
  for c in stable nightly; do "$TEST_SIGNER" fixture "$c" "releases/updates/$c.keys" || exit 1; done
  package 0.3.0
}
feed() { web "updates/$1.txt" | tail -n +2; }
checked_release() {
  if ! release "$@"; then tail -20 "$W/log" >&2; bad=1; return 1; fi
}
served_feed() {
  local path=updates/$1.txt
  yes "serves the record's $1 feed" cmp <(web "$path") <(git -C "$W/origin.git" show "main:releases/$path")
  yes "valid $1 signature" "$TEST_VERIFIER" verify "releases/updates/$1.keys" "$W/web/$(cat "$W/current")/$path"
  same "offer and ledger" "$(feed "$1" | jq -r .offer.version)" "$(latest "$1")"
  same "archive digest" "$(web "downloads/$(feed "$1" | jq -r '.offer.url | split("/") | last')" | shasum -a 256 | cut -d ' ' -f 1)" "$(feed "$1" | jq -r .offer.sha256)"
}
try_updates() {
  updates
  checked_release publish stable v0.3.0 --dry-run || return
  no "uses the signer in a dry run" test -f "$W/sign-called"
  no "sends the dry app to Apple" test -f "$W/bundle-sent"
  no "signs the rehearsal with release keys" "$TEST_VERIFIER" verify releases/updates/stable.keys build/site/updates/stable.txt
  touch "$W/unsound"
  no "publishes with broken pages" release publish stable v0.3.0
  no "signs before website tests pass" test -f "$W/sign-called"
  rm "$W/unsound"
  checked_release publish stable v0.3.0 || return
  served_feed stable; sound
  says "Sign Zonu stable 0.3.0 (build $(feed stable | jq .offer.build), SHA-256 $(feed stable | jq -r '.offer.sha256[:12]')"
  feed stable > "$W/body"
  no "wrong channel prompt" "$TEST_VERIFIER" summary nightly "$W/body"
  feed stable | jq '.offer.version += "\nSign something else"' > "$W/body"
  no "untrusted prompt text" "$TEST_VERIFIER" summary stable "$W/body"
  local pages=$(web commit.txt) first=$(feed stable | jq .issued)
  yes "both in one commit" git diff --quiet origin/main^ origin/main -- . ':!releases/releases.json' ':!releases/updates/stable.txt'
  checked_release verify stable v0.3.0
  change
  checked_release refresh stable --recovery=/Volumes/Test || return
  same "refresh retains pages" "$(web commit.txt)" "$pages"
  yes "time increased" test "$(feed stable | jq .issued)" -gt "$first"
  served_feed stable
  package 0.3.1; checked_release publish stable v0.3.1 || return
  pages=$(web commit.txt); local build=$(feed stable | jq .offer.build)
  change; checked_release rollback stable v0.3.1 || return
  same "rollback retains pages" "$(web commit.txt)" "$pages"
  served_feed stable; same "fallback" "$(latest stable)" 0.3.0
  same "withdrawn build" "$(feed stable | jq -c .withdrawn)" "[$build]"
  checked_release rollback stable v0.3.0 || return
  says "Sign Zonu stable with no update offer"
  same "legacy fallback" "$(feed stable | jq -c .offer)" null
  same "both withdrawn" "$(feed stable | jq '.withdrawn | length')" 2
  same "human download" "$(latest stable)" 0.1.0
  sound
}
try_update_nightly() {
  # Simulate the live checkout from before signed updates and its strict reader.
  git rm -q releases/feeds.sh
  sed -i '' '/^out=build/i\
jq -e '"'"'all(.releases[]; has("update") | not)'"'"' releases/releases.json >/dev/null
' site/stamp.sh
  git commit -qam Legacy; git rev-parse HEAD > "$W/web/1/commit.txt"
  git restore --source=HEAD^ releases/feeds.sh site/stamp.sh
  updates
  local pages=$(web commit.txt)
  checked_release publish nightly || return
  says "Sign Zonu nightly $(latest nightly) (build $(feed nightly | jq .offer.build), SHA-256 $(feed nightly | jq -r '.offer.sha256[:12]')"
  served_feed nightly; same "pages stay" "$(web commit.txt)" "$pages"
  checked_release publish stable v0.3.0 || return
  served_feed stable; served_feed nightly
  pages=$(web commit.txt)
  change; checked_release publish nightly || return
  local bad_night=$(latest nightly) build=$(feed nightly | jq .offer.build)
  checked_release rollback nightly "$bad_night" || return
  same "nightly rollback retains pages" "$(web commit.txt)" "$pages"
  served_feed stable; served_feed nightly
  same "nightly withdrawn" "$(feed nightly | jq -c .withdrawn)" "[$build]"
  checked_release publish nightly
  says "Nothing new on main"
  rm -rf "$W/store/dmg"; checked_release refresh nightly || return
  served_feed nightly
  yes "website alone" ./site/deploy.sh
  served_feed stable; served_feed nightly
  checked_release rollback nightly "$(latest nightly)" || return
  same "first signed Nightly can be withdrawn" "$(feed nightly | jq -c .offer)" null
  same "no nightly alias" "$(latest nightly)" null
  no "still available at alias" web Zonu-Nightly.dmg
}
try_update_checks() {
  updates
  ZONU_NOTARY= no "no notary" release publish stable v0.3.0
  ZONU_SIGN="Developer ID Application: NAME (WRONG12345)" no "wrong team" release build stable v0.3.0
  says "Team is"
  rm -rf "$W/store/builds"
  touch "$W/link"; no "links" release build stable v0.3.0; rm "$W/link"
  touch "$W/other"; no "different apps" release build stable v0.3.0; rm "$W/other"
  rm -rf "$W/store/builds"
  checked_release build stable v0.3.0 || return
  touch "$W/http"; no "HTTP exception" release verify stable v0.3.0; says "Trial update"; rm "$W/http"
  touch "$W/trial"; no "trial library" release verify stable v0.3.0; says "Trial update"; rm "$W/trial"
  touch "$W/no_app_ticket"; no "missing app ticket" release verify stable v0.3.0; says "archived app has no ticket"; rm "$W/no_app_ticket"
  echo com.apple.security.cs.disable-library-validation > "$W/entitlements"
  no "entitlements" release verify stable v0.3.0; says "no entitlements"; rm "$W/entitlements"
  echo x >> "$W/store/builds/0.3.0/Zonu-0.3.0.aar"
  no "bad archive" release publish stable v0.3.0; says "Archive size"
  no "ever signed" test -f "$W/sign-called"
  same uploads "$(uploads)" 0
}
try_update_upload() {
  updates
  touch "$W/lose_feed"; no "missing uploaded feed" release publish stable v0.3.0; says "updates/stable.txt didn't arrive"
  rm "$W/lose_feed"; touch "$W/lose_archive"
  no "missing uploaded archive" release publish stable v0.3.0; says "Zonu-0.3.0.aar didn't arrive"
  rm "$W/lose_archive"; touch "$W/lose_after"
  no "missing live feed" release publish stable v0.3.0; says "Not online as recorded"
  rm "$W/lose_after"; checked_release publish stable v0.3.0 || return; served_feed stable
  git pull -q --ff-only origin main; local earlier=$(git rev-parse HEAD)
  checked_release refresh stable || return
  no "an older refresh with the same ledger" ./site/deploy.sh --at "$earlier"
  no "stale feed even in rehearsal" ./site/deploy.sh --dry-run --at "$earlier"
  git pull -q --ff-only origin main
  echo changed >> releases/updates/stable.txt; change
  no "changed signed bytes" ./site/deploy.sh
  feed stable | jq -c '.offer = null | .issued += 1 | .expires += 1' > "$W/fake"
  "$TEST_SIGNER" sign stable unused "$W/fake" releases/updates/stable.txt; change
  no "signed but different from ledger" ./site/deploy.sh
}
try_update_rotation() {
  updates
  checked_release publish stable v0.3.0 || return
  cp releases/updates/stable.keys "$W/first.keys"
  "$TEST_SIGNER" rotate stable releases/updates/stable.keys || exit 1
  package 0.3.1
  no "new primary strands old builds" release publish stable v0.3.1
  says "0.3.0 cannot verify"
  checked_release publish stable v0.3.1 --recovery=/Volumes/Test || return
  served_feed stable
  yes "old client accepts transition" "$TEST_VERIFIER" verify "$W/first.keys" "$W/web/$(cat "$W/current")/updates/stable.txt"
  local head=$(head_of_main)
  rm "$W/sign-called"
  no "plain refresh after rotation" release refresh stable
  says "0.3.0 cannot verify"
  no "missed in rehearsal" release refresh stable --dry-run
  no "wrong version" release refresh stable --abandon=0.3.1
  no "duplicate" release refresh stable --abandon=0.3.0 --abandon=0.3.0
  no "wildcard" release refresh stable '--abandon=*'
  no "asked for signature" test -f "$W/sign-called"
  # The primary is valid for 0.3.1. A signer that uses it despite the request for
  # recovery must still fail verification against 0.3.0 before anything is recorded.
  touch "$W/force-primary"
  no "signer used the wrong key" release refresh stable --recovery=/Volumes/Test
  says "0.3.0 cannot verify"
  yes "reached signer" test -f "$W/sign-called"
  rm "$W/force-primary"
  same "record unchanged" "$(head_of_main)" "$head"
  checked_release refresh stable --recovery=/Volumes/Test || return
  checked_release refresh stable --abandon=0.3.0 || return
  served_feed stable
  no "old client can still verify" "$TEST_VERIFIER" verify "$W/first.keys" "$W/web/$(cat "$W/current")/updates/stable.txt"
  change
  yes "website can redeploy that record" ./site/deploy.sh
  no "exception persists on next signature" release refresh stable
  says "0.3.0 cannot verify"
  checked_release refresh stable --recovery=/Volumes/Test || return
  yes "old client accepts later recovery" "$TEST_VERIFIER" verify "$W/first.keys" "$W/web/$(cat "$W/current")/updates/stable.txt"
}

# Exercise the comparison after signature verification, without signing any files.
try_update_comparison() {
  . releases/feeds.sh
  . releases/deploy-updates.sh
  local work=$W store=$W/store cache=$W/store/online/updates/stable.txt
  mkdir -p "$(dirname "$cache")"
  fail() { echo "$1" >&2; exit 1; }
  release_keys() { [ "$1" = "$work/main.json" ] || fail "Expected main's record"; }
  verifier() { return 0; }
  compare_live() ( set -e; compare_feed stable "$work/main-stable.txt" "$W/live" "$W/previous" live )
  echo '{"releases":[]}' > "$W/previous"
  echo '{"releases":[{"channel":"stable","update":{}}]}' > "$W/main.json"
  printf 'checked\n{"issued":30,"withdrawn":[1]}\n' > "$W/main-stable.txt"
  cp "$W/main-stable.txt" "$W/live"
  yes "current feed with an older list" compare_live
  printf 'checked\n{"issued":20,"withdrawn":[1]}\n' > "$cache"
  cp "$cache" "$W/live"
  compare_live > "$W/log" 2>&1 || bad=1
  no "routine change warns" grep -q 'older than main' "$W/log"
  printf 'checked\n{"issued":10,"withdrawn":[]}\n' > "$W/live"
  compare_live > "$W/log" 2>&1 || bad=1
  says "Warning: live stable feed is older than main"
  rm "$cache"
  compare_live > "$W/log" 2>&1 || bad=1
  says "Warning: live stable feed is older than main"
  printf 'checked\n{"issued":10,"withdrawn":[2]}\n' > "$W/live"
  no "missing withdrawal on main" compare_live
  for issued in 30 40; do
    printf 'checked\n{"issued":%s,"withdrawn":[]}\n' "$issued" > "$W/live"
    no "different feed at $issued" compare_live
  done
}

try_repair_pages() {
  # A second manual release, with no build, tag or signing keys needed.
  mkdir -p "$W/store/dmg"
  echo SECOND > "$W/store/dmg/Zonu-0.2.0.dmg"
  local sum=$(shasum -a 256 "$W/store/dmg/Zonu-0.2.0.dmg" | cut -d ' ' -f 1)
  main | jq --arg sum "$sum" '.lastBuild = 2 | .latest.stable = "0.2.0" |
    .releases |= [(.[0] | .version = "0.2.0" | .tag = "v0.2.0" | .build = 2 |
      .url = "https://zo.nu/downloads/Zonu-0.2.0.dmg" | .sizeBytes = 7 | .sha256 = $sum)] + .' > releases/releases.json
  change
  yes "last good deployment" ./site/deploy.sh
  local good=$(cat "$W/current") base=$(head_of_main) cache=$W/store/online
  cp -R "$W/web/$good" "$W/web/9"; echo 9 > "$W/current"
  echo damaged > "$W/web/9/releases.json"; echo damaged > "$W/web/9/commit.txt"
  no "plain rollback over damage" release rollback stable v0.2.0
  yes "rehearse with both cached files" release rollback stable v0.2.0 --repair-list="$base" --dry-run
  yes "cached pages" cmp "$cache/commit.txt" build/site/commit.txt
  cp "$cache/commit.txt" "$W/web/9/commit.txt"
  echo >> "$cache/commit.txt"
  no "bad cached commit despite good live commit" release rollback stable v0.2.0 --repair-list="$base"
  says "Invalid cached commit"
  same "still unrecorded" "$(head_of_main)" "$base"
  cp "$W/web/$good/commit.txt" "$cache/commit.txt"
  echo damaged > "$W/web/9/commit.txt"
  # Restore the exact last good deployment, then withdraw normally.
  echo "$good" > "$W/current"
  yes "plain rollback after restore" release rollback stable v0.2.0
  same "previous download" "$(latest stable)" 0.1.0
  same "same pages" "$(web commit.txt)" "$base"
  sound
}

try_update_lists() {
  package 0.2.0
  checked_release publish stable v0.2.0 || return
  local base=$(head_of_main) live=$W/web/$(cat "$W/current") cache=$W/store/online
  mkdir -p "$live/updates" "$cache/updates"
  echo extra > "$live/updates/nightly.txt"
  cp "$live/updates/nightly.txt" "$cache/updates/"
  no "unexpected cached feed" release rollback stable v0.2.0 --dry-run
  says "Cannot remove the nightly update feed"
  rm "$cache/updates/nightly.txt"
  checked_release rollback stable v0.2.0 --dry-run || return
  says "omitting unexpected live nightly feed"
  cp "$W/web/1/releases.json" "$live/releases.json"
  checked_release rollback stable v0.2.0 --dry-run || return
  main | jq '.lastBuild += 100' > "$live/releases.json"
  no "later list without confirmation" release rollback stable v0.2.0 --dry-run
  checked_release rollback stable v0.2.0 --dry-run --repair-list="$base" || return
  echo damaged > "$live/releases.json"
  no "unconfirmed list repair" release rollback stable v0.2.0
  no "wrong confirmation" release rollback stable v0.2.0 --repair-list="$(git rev-parse HEAD^)"
  says "Confirm the main commit"
  mv "$cache/releases.json" "$W/saved"
  cp "$W/web/1/releases.json" "$cache/releases.json"
  no "stale cache" release rollback stable v0.2.0 --repair-list="$base"
  says "Cached release list differs"
  mv "$W/saved" "$cache/releases.json"
  same "still unrecorded" "$(head_of_main)" "$base"
  touch "$W/no_upload"
  no "interrupted upload" release rollback stable v0.2.0 --repair-list="$base"
  says "Recorded, but not online yet"
  rm "$W/no_upload"
  local recorded=$(head_of_main)
  checked_release rollback stable v0.2.0 --repair-list="$base" || return
  same "finished the same withdrawal" "$(head_of_main)" "$recorded"
  says "using the confirmed cached release list"
  says "omitting unexpected live nightly feed"
  no "extra feed retained" test -f "$W/web/$(cat "$W/current")/updates/nightly.txt"
  same "withdrawn" "$(latest stable)" 0.1.0
  sound
}

try_update_repair() {
  updates
  checked_release publish stable v0.3.0 || return
  local first=$(head_of_main) path=updates/stable.txt
  checked_release refresh stable || return
  no "warning during routine refresh" grep -q 'older than main' "$W/log"
  local head=$(head_of_main) live=$W/web/$(cat "$W/current")/$path
  ZONU_RELEASES_FILE=$W/store/online/releases.json "$KEEPER" feed stable "$(($(date +%s) + 600))" > "$W/newer" || exit 1
  "$TEST_SIGNER" sign stable unused "$W/newer" "$live" || exit 1
  yes "valid newer feed" "$TEST_VERIFIER" verify releases/updates/stable.keys "$live"
  no "overwrite newer live feed" ./site/deploy.sh
  no "withdraw over newer live feed" release rollback stable v0.3.0
  says "Stale stable feed"
  same "no withdrawal recorded" "$(head_of_main)" "$head"
  mv "$W/store/online/$path" "$W/good"
  cp "$live" "$W/store/online/$path"
  echo damage > "$live"
  no "repair ignores newer cache" ./site/deploy.sh
  mv "$W/store/online" "$W/aside"
  no "repair without cache ignores main" ./site/deploy.sh --at "$first" --dry-run
  mv "$W/aside" "$W/store/online"
  mv "$W/good" "$W/store/online/$path"
  ./site/deploy.sh > "$W/log" 2>&1 || { bad=1; return; }
  says "Warning: invalid live stable feed signature"
  served_feed stable
  web "$path" > "$W/old-feed"
  echo damage > "$W/web/$(cat "$W/current")/$path"
  ZONU_SIGN= ZONU_NOTARY= no "withdrawal without signer" release rollback stable v0.3.0
  says "Use ZONU_SIGN"
  checked_release rollback stable v0.3.0 || return
  says "Warning: invalid live stable feed signature"
  same "withdrawal survives damage" "$(feed stable | jq -c .withdrawn)" "[2]"
  same "manual fallback" "$(feed stable | jq -c .offer)" null
  yes "valid repair" "$TEST_VERIFIER" verify releases/updates/stable.keys "$W/web/$(cat "$W/current")/$path"
  sound

  # Replay a real, now withdrawn offer beside the current list of releases.
  package 0.3.1
  checked_release publish stable v0.3.1 || return
  no "warning during routine publication" grep -q 'older than main' "$W/log"
  local build=$(feed stable | jq -er .offer.build)
  live=$W/web/$(cat "$W/current")/$path
  cp "$W/web/1/releases.json" "$(dirname "$live")/../releases.json"
  checked_release rollback stable v0.3.1 --dry-run || return
  main > "$(dirname "$live")/../releases.json"
  feed stable | jq -c '.offer = null' > "$W/conflict"
  "$TEST_SIGNER" sign stable unused "$W/conflict" "$live" || exit 1
  yes "valid conflicting signature" "$TEST_VERIFIER" verify releases/updates/stable.keys "$live"
  no "overwrite different feed at the same time" ./site/deploy.sh
  no "withdraw over same-time conflict" release rollback stable v0.3.1
  says "differs at the same issue time"
  cp "$W/old-feed" "$live"
  yes "valid older signature" "$TEST_VERIFIER" verify releases/updates/stable.keys "$live"
  mv "$W/store/online/$path" "$W/good"
  cp "$live" "$W/store/online/$path"
  no "ignore a replay in the cache" ./site/deploy.sh
  mv "$W/good" "$W/store/online/$path"
  ./site/deploy.sh > "$W/log" 2>&1 || { bad=1; return; }
  says "Warning: live stable feed is older than main"
  served_feed stable
  cp "$W/old-feed" "$W/web/$(cat "$W/current")/$path"
  checked_release rollback stable v0.3.1 || return
  says "Warning: live stable feed is older than main"
  same "both withdrawals survive replay" "$(feed stable | jq -c '.withdrawn | sort')" "[2,$build]"
  same "no withdrawn offer" "$(feed stable | jq -c .offer)" null
  yes "serves the signed withdrawal" cmp <(web "$path") <(git -C "$W/origin.git" show "main:releases/$path")
  sound
}

try_update_keys() {
  updates
  no "scheduled signed nightly" ./releases/nightly/run.sh
  cp releases/updates/stable.keys "$W/good.keys"
  head -1 "$W/good.keys" > releases/updates/stable.keys
  no "single key" "$TEST_VERIFIER" keys releases/updates/stable.keys
  head -1 "$W/good.keys" >> releases/updates/stable.keys
  no "duplicate keys" "$TEST_VERIFIER" keys releases/updates/stable.keys
  cp "$W/good.keys" releases/updates/stable.keys
  no "signer in verifier" "$TEST_VERIFIER" sign stable "$W/good.keys" unused unused
  mv "$W/test-stable" "$W/old"; cp "$W/test-nightly" "$W/test-stable"
  no "different signing key" release publish stable v0.3.0; says "Invalid stable feed signature."
  same uploads "$(uploads)" 0
  mv "$W/old" "$W/test-stable"
  checked_release publish stable v0.3.0 || return
  served_feed stable
}

# ---- Run them, some side by side. The long ones first ----

if [ -n "${1:-}" ]; then
  declare -F "try_$1" >/dev/null || { echo "Unknown trial: $1" >&2; exit 1; }
  # Not as a condition: bash ignores set -e in one, and a world that is only half there would pass.
  # The trial isn't one either, for the same reason: see step_failed.
  ( set -e; world "$1"; set +e -E; trap 'step_failed $? "$BASH_COMMAND"' ERR; "try_$1"; trap - ERR
    [ -n "${ZONU_NOTARY:-}" ] || no "asks Apple without being told to" [ -f "$W/xcrun.log" ]; [ $bad = 0 ] || { sed 's/^/    | /' "$W/log" | tail -15; exit 1; } ) > "$top/out" 2>&1
  if [ $? = 0 ]; then echo "ok   $1"
  else echo "FAIL $1"; cat "$top/out"; exit 1; fi
  exit
fi
names=$(declare -F | sed -n 's/^declare -f try_//p')
first="retention updates update_nightly update_rotation update_repair update_upload update_checks domains ordinary other_project other_team signature_changed notarised notary_refuses dry_run first_stable verify_recorded nightly_runner fetches_back"
{ echo "$first"; echo "$names" | grep -vxE "${first// /|}"; } | tr ' ' '\n' | xargs -P 8 -n 1 "$here/releases/release_test.sh" \
  && echo "ok: $(echo "$names" | wc -l | tr -d ' ') trials" || { echo "Some failed."; exit 1; }
