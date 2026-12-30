#!/bin/bash
# Builds, checks and publishes Ding. releases/README.md says how it all fits together.
#
#   ./releases/release.sh build    stable vX.Y.Z | nightly    makes the disk image, from exactly that tag or origin/main
#   ./releases/release.sh verify   stable vX.Y.Z | nightly    looks at the finished image and starts the app in it
#   ./releases/release.sh publish  stable vX.Y.Z | nightly    both of these if still needed, then puts it online
#   ./releases/release.sh rollback stable | nightly           withdraws the latest version for the one before it
#
#   --dry-run   build: only says what would be built. The others: everything except publishing and recording
#   --push      publish and rollback: also pushes the commit with the record, for a machine that nobody watches
#
# Each of them can be run again: what is done already isn't done twice.
set -euo pipefail
cd "$(dirname "$0")/.."

store=${DING_RELEASES:-$HOME/.ding-releases}
list=releases/releases.json
site=https://ding-gules.vercel.app
# A week of nightlies, and every stable version. Vercel takes 100 MB at a time.
nightlies=7

dry=; push=; words=()
for arg in "$@"; do case $arg in
  --dry-run) dry=1 ;;
  --push) push=1 ;;
  *) words+=("$arg") ;;
esac; done
does=${words[0]:-}; channel=${words[1]:-}; tag=${words[2]:-}

usage() { sed -n 's/^#   /  /p' "$0" >&2; exit 2; }
fail() { echo "$1" >&2; exit 1; }
# In a dry run, what would stop the real one is only mentioned.
stop() { if [ -n "$dry" ]; then echo "Would stop: $1"; else fail "$1"; fi; }
say() { printf '\n%s\n' "$1"; }

case $does in build | verify | publish | rollback) ;; *) usage ;; esac
case $channel in
  stable) [ "$does" = rollback ] || [[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Which version? ./releases/release.sh $does stable vX.Y.Z"
    name=Ding; image=Ding ;;
  nightly) [ -z "$tag" ] || usage; name="Ding Nightly"; image=Ding-Nightly ;;
  *) usage ;;
esac

mkdir -p "$store/builds" "$store/dmg"
# One at a time. The lock goes away with this process, however it ends.
exec 9> "$store/lock"
/usr/bin/lockf -s -t 0 9 || fail "Another release.sh is at work."

trash=$(mktemp -d)
mounted=; started=; keep_list=1
tidy() {
  kill $(jobs -p) 2>/dev/null || true
  [ -z "$started" ] || kill -9 "$started" 2>/dev/null || true
  [ -z "$mounted" ] || hdiutil detach -quiet -force "$mounted" || true
  [ -n "$keep_list" ] || cp "$trash/releases.json" "$list"
  rm -rf "$trash"
}
trap tidy EXIT
trap 'exit 130' INT TERM

# 9>&- so that nothing Blood leaves running can keep the lock.
keeper() { blood run ding.release.main -- "$@" 9>&-; }
fact() { jq -r "$1" "$build/entry.json"; }
sum_of() { shasum -a 256 "$1" | cut -d ' ' -f 1; }

# ---- What to build ----

# Sets commit, and build when it was built before.
choose() {
  git fetch -q origin main --tags
  if [ "$channel" = stable ]; then
    [ "$(git cat-file -t "refs/tags/$tag" 2>/dev/null)" = tag ] || fail "$tag isn't an annotated tag. Make one: git tag -a $tag -m 'Ding ${tag#v}'"
    [ "$(git ls-remote origin "refs/tags/$tag" | cut -f 1)" = "$(git rev-parse "refs/tags/$tag")" ] || stop "$tag isn't on GitHub, or is a different one there: git push origin $tag"
    commit=$(git rev-parse "refs/tags/$tag^{commit}")
  else
    commit=$(git rev-parse origin/main)
  fi
  build=
  for entry in "$store"/builds/*/entry.json; do
    if [ -f "$entry" ] && [ "$(jq -r '.channel + .commit' "$entry")" = "$channel$commit" ]; then build=$(dirname "$entry"); fi
  done
}

# Ends here when this very thing is out already.
done_before() {
  local version last
  if [ "$channel" = stable ]; then
    jq -e --arg v "${tag#v}" 'any(.releases[]; .version == $v)' "$list" > /dev/null || return 0
    echo "Ding ${tag#v} is published already."; exit
  fi
  last=$(jq -r '[.releases[] | select(.channel == "nightly")][0].commit // empty' "$list")
  # Recording a release changes the list and nothing else. That's no reason for another nightly.
  [ -n "$last" ] && git diff --quiet "$last" "$commit" -- . ":!$list" || return 0
  version=$(jq -r '[.releases[] | select(.channel == "nightly")][0].version' "$list")
  echo "Nothing new on main since Ding $version."; exit
}

# ---- Build ----

build() {
  if [ -n "$build" ]; then echo "Built already: $build/$(fact '.url | split("/") | last')"; return; fi
  local wants version number file src=$trash/src began=$SECONDS
  wants=$(git show "$commit:package.blood" | sed -n 's/^ *version: "\(.*\)"$/\1/p')
  [ "$channel" = nightly ] || [ "v$wants" = "$tag" ] || fail "package.blood at $tag says version $wants."
  git cat-file -e "$commit:core/build.blood" 2>/dev/null || fail "${commit:0:7} is from before Ding knew its channel, so it can't be built this way."
  keeper next "$channel" "$wants" "$commit" "$(date -u +%Y%m%d)" "$(git rev-list --count "$commit")" > "$trash/next"
  version=$(sed -n 's/^version=//p' "$trash/next"); number=$(sed -n 's/^build=//p' "$trash/next")
  [ -n "$version" ] && [ -n "$number" ] || fail "No version for ${commit:0:7}."
  file=$image-${version/+/-}.dmg
  echo "$name $version, build $number, from ${commit:0:7}"
  if [ -n "$dry" ]; then echo "Dry run: nothing was built."; exit; fi

  # Fresh copies of just that commit: whatever lies around in this folder can't get in. One is checked while the
  # other is built, and without both there is no release.
  local jobs=() job bad=
  mkdir "$src" "$trash/checked"
  git archive "$commit" | tar -x -C "$src"
  git archive "$commit" | tar -x -C "$trash/checked"
  (cd "$src" && DING_VERSION=$version DING_COMMIT=$commit DING_BUILD=$number ./mac/bundle.sh "$channel") > "$trash/build.log" 2>&1 9>&- & jobs+=("build:$!")
  (cd "$trash/checked" && blood check) > "$trash/check.log" 2>&1 9>&- & jobs+=("check:$!")
  (cd "$trash/checked" && blood lint && grep -q '^ok: 0 lint findings' "$trash/lint.log") > "$trash/lint.log" 2>&1 9>&- & jobs+=("lint:$!")
  (cd "$trash/checked" && blood test) > "$trash/test.log" 2>&1 9>&- & jobs+=("test:$!")
  for job in "${jobs[@]}"; do
    if wait "${job#*:}"; then echo "  ${job%:*}: $(tail -1 "$trash/${job%:*}.log")"
    else bad=1; say "${job%:*} failed"; cat "$trash/${job%:*}.log"; fi >&2
  done
  [ -z "$bad" ] || fail "Nothing was built."

  # The notes are written by hand in CHANGELOG.md. A nightly has those of what comes next, if there are any.
  local notes='{"added":[],"changed":[],"fixed":[],"removed":[],"deprecated":[],"security":[]}'
  local part=unreleased; [ "$channel" = nightly ] || part=$version
  if [ -f "$src/CHANGELOG.md" ] && (cd "$src" && blood run ding.changelog.main -- notes "$part") > "$trash/notes"; then
    notes=$(cat "$trash/notes")
  elif [ "$channel" = stable ]; then fail "CHANGELOG.md at $tag has no notes for $version."
  else echo "No notes for this nightly."; fi

  build=$store/builds/$version
  rm -rf "$build.part"; mkdir "$build.part"
  mv "$src/build/$image.dmg" "$build.part/$file"
  jq -n --arg version "$version" --arg channel "$channel" --arg commit "$commit" --arg tag "$tag" --argjson build "$number" \
    --arg min "$(plutil -extract LSMinimumSystemVersion raw "$src/mac/Info.plist")" --arg url "$site/downloads/$file" \
    --argjson size "$(stat -f %z "$build.part/$file")" --arg sum "$(sum_of "$build.part/$file")" --argjson notes "$notes" \
    '{version: $version, channel: $channel, date: null, commit: $commit, tag: (if $tag == "" then null else $tag end), build: $build,
      minMacOS: $min, arch: "arm64", url: $url, sizeBytes: $size, sha256: $sum, notes: $notes, benchmarks: null, yanked: false}' > "$build.part/entry.json"
  rm -rf "$build"; mv "$build.part" "$build"
  say "Built in $((SECONDS - began)) s: $build/$file"
  echo "SHA-256 $(fact .sha256)"
}

# ---- Verify ----

is() { [ "$2" = "$3" ] || fail "$1 is \"$2\" and should be \"$3\"."; echo "  $1: $2"; }

# Starts the app for a few seconds: launch SECONDS LOG VARIABLE=VALUE… The folder with the real to-dos is closed to it
# by the system, whatever the app itself does.
launch() {
  local secs=$1 log=$2; shift 2
  local rules="(version 1)(allow default)(deny file-read-data file-write* (subpath \"$HOME/Library/Application Support/Ding\"))"
  env "$@" sandbox-exec -p "$rules" "$app/Contents/MacOS/$program" > "$log" 2>&1 & started=$!
  for ((i = 0; i < secs * 10; i++)); do kill -0 "$started" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$started" 2>/dev/null; then
    kill "$started"; wait "$started" 2>/dev/null || true; started=; return 0
  fi
  local code=0; wait "$started" || code=$?; started=
  return $((code == 0 ? 99 : code))
}

verify() {
  local file sum program app home want_id
  file=$build/$(fact '.url | split("/") | last'); sum=$(sum_of "$file")
  say "Verify $(basename "$file")"
  is "SHA-256" "$sum" "$(fact .sha256)"
  is "Size" "$(stat -f %z "$file")" "$(fact .sizeBytes)"
  if [ "$(cat "$build/verified" 2>/dev/null)" = "$sum" ]; then echo "  Verified before."; return; fi

  hdiutil verify -quiet "$file" || fail "The disk image is damaged."
  mounted=$trash/image; mkdir "$mounted"
  hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$mounted" "$file"
  app="$mounted/$name.app"
  [ "$(readlink "$mounted/Applications")" = /Applications ] || fail "The image has no link to Applications."
  codesign --verify --strict --deep "$app" || fail "The signature doesn't fit the app."
  plist() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }
  want_id=local.ding.app; [ "$channel" = stable ] || want_id=local.ding.app.nightly
  is Identifier "$(plist CFBundleIdentifier)" "$want_id"
  is "Signed as" "$(codesign -d --verbose=1 "$app" 2>&1 | sed -n 's/^Identifier=//p')" "$want_id"
  is Name "$(plist CFBundleDisplayName)" "$name"
  is Version "$(plist CFBundleShortVersionString)" "$(fact '.version | split("-")[0]')"
  is Build "$(plist CFBundleVersion)" "$(fact .build)"
  is "Full version" "$(plist DingVersion)" "$(fact .version)"
  is Channel "$(plist DingChannel)" "$channel"
  is Commit "$(plist DingCommit)" "$(fact .commit)"
  program=$(plist CFBundleExecutable)
  is Processor "$(lipo -archs "$app/Contents/MacOS/$program")" arm64
  is "Built for macOS" "$(vtool -show-build "$app/Contents/MacOS/$program" | awk '$1 == "minos" { print $2 }')" "$(fact .minMacOS)"

  # With a home of its own there is nothing of anybody's in reach.
  home=$trash/home; mkdir -p "$home/Library/Application Support/Ding" "$trash/todos"
  launch 6 "$trash/log" HOME="$home" DING_HOME="$trash/todos" || { cat "$trash/log" >&2; fail "It doesn't stay open."; }
  ! grep -q '^ding' "$trash/log" || { cat "$trash/log" >&2; fail "It started with an error."; }
  [ -n "$(ls -A "$trash/todos")" ] || fail "It didn't use its folder."
  echo "  Starts, and stays open"
  if [ "$channel" = nightly ]; then
    launch 6 "$trash/log" -u DING_HOME HOME="$home" || { cat "$trash/log" >&2; fail "It doesn't stay open without DING_HOME."; }
    [ -n "$(ls -A "$home/Library/Application Support/Ding Nightly")" ] || fail "It has no folder of its own."
    if launch 6 "$trash/log" HOME="$home" DING_HOME="$home/Library/Application Support/Ding"; then fail "It opens the to-dos of the stable Ding."; fi
    [ -z "$(ls -A "$home/Library/Application Support/Ding")" ] || fail "It wrote into the folder of the stable Ding."
    echo "  Keeps to its own folder, and refuses that of the stable Ding"
  fi
  hdiutil detach -quiet "$mounted"; mounted=
  echo "$sum" > "$build/verified"
}

# ---- Publish ----

ready() {
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || stop "This isn't origin/main. Publish from an up-to-date main."
  [ "$(git branch --show-current)" = main ] || stop "This is the branch $(git branch --show-current). Publish from main."
  [ -z "$(git status --porcelain)" ] || stop "There are changes that aren't committed."
}

# Puts online what the list says now, and commits the list. If that fails, the list is as it was.
online() { # MESSAGE
  if [ -n "$dry" ]; then git diff --stat -- "$list"; fi
  # A stable version comes with the pages of main. For the rest, only the downloads change.
  local how=(--as-live)
  [ "$does $channel" != "publish stable" ] || how=()
  DING_MOVES=$channel ./site/deploy.sh ${how[@]+"${how[@]}"} ${dry:+--dry-run}
  [ -z "$dry" ] || exit 0
  keep_list=1
  git commit -q -m "$1" -- "$list"
  if [ -n "$push" ]; then
    git push -q origin HEAD:main || { git pull -q --rebase origin main && git push -q origin HEAD:main; }
    echo "$1: online and recorded."
  else echo "$1: online. Now record it for everyone: git push origin main"; fi
}

change_list() { cp "$list" "$trash/releases.json"; keep_list=; }

case $does in
  build) choose; done_before; build ;;
  verify)
    choose; [ -n "$build" ] || fail "Not built yet: ./releases/release.sh build $channel${tag:+ $tag}"
    verify ;;
  publish)
    choose; done_before; ready
    if [ -n "$dry" ] && [ -z "$build" ]; then build; fi
    build; verify
    # The date stays the same if this has to be run again.
    if [ "$(fact .date)" = null ]; then
      jq --arg now "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '.date = $now' "$build/entry.json" > "$trash/entry.json"
      if [ -z "$dry" ]; then cp "$trash/entry.json" "$build/entry.json"; fi
    else cp "$build/entry.json" "$trash/entry.json"; fi
    cp "$build/$(fact '.url | split("/") | last')" "$store/dmg/"
    change_list
    keeper add "$trash/entry.json" "$nightlies"
    online "Publish $name $(fact .version)" ;;
  rollback)
    git fetch -q origin main; ready
    change_list
    keeper yank "$channel" | tee "$trash/yank"
    online "Withdraw $name $(sed -n 's/^from=//p' "$trash/yank")" ;;
esac
