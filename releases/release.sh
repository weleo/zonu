#!/bin/bash
# Builds, checks and publishes Zonu. releases/README.md says how it all fits together.
#
#   ./releases/release.sh build    stable vX.Y.Z | nightly      makes the disk image, from exactly that tag or GitHub's main
#   ./releases/release.sh verify   stable vX.Y.Z | nightly      looks at the finished image and starts the app in it
#   ./releases/release.sh publish  stable vX.Y.Z | nightly      both of these if still needed, records it on GitHub's main
#                                                               and puts it online
#   ./releases/release.sh rollback stable vX.Y.Z | nightly VERSION   withdraws that version for the one before it
#
#   ./releases/release.sh refresh  stable | nightly                 renews the signed feed for 60 days
#   --recovery=/Volumes/NAME   use the offline recovery key to sign
#   --abandon=VERSION   expressly leave this version unable to verify this feed (repeat for each)
#   --repair-list=COMMIT   rollback only, confirm the last deployment against this pre-withdrawal commit
#   --dry-run   build: only says what would be built. The others skip the shell suites, publishing and recording, using a
#               scratch copy of ~/.zonu-releases that is thrown away
#
# Off unless they are set, for an app that Apple has looked at (releases/README.md):
#   ZONU_SIGN    whose signature, see mac/bundle.sh
#   ZONU_NOTARY  the keychain profile that Apple's notarytool signs in with. It only makes sense along with ZONU_SIGN
#
# Each of them can be run again: what is done already isn't done twice, and what was cut off is finished.
set -euo pipefail
cd "$(dirname "$0")/.."
. releases/shared.sh
. releases/feeds.sh
. releases/archive.sh
. releases/assets.sh

site=https://zo.nu
# A week of nightlies, and every stable version. Vercel takes 100 MB at a time.
nightlies=7

usage() { sed -n 's/^#   /  /p' "$0" >&2; exit 2; }
fail() { echo "$1" >&2; exit 1; }
say() { printf '\n%s\n' "$1"; }
# In a dry run, what would stop the real one is only mentioned, and the exit code says so at the end.
would=
stop() { if [ -n "$dry" ]; then echo "Would stop: $1"; would=1; else fail "$1"; fi; }

# Nothing is guessed here: a mistyped --dry-run must not become a release.
dry=; recovery=; repair=; abandon=(); words=()
for arg in "$@"; do case $arg in
  --dry-run) dry=1 ;;
  --recovery=/Volumes/?*) recovery=${arg#*=} ;;
  --abandon=?*) abandon+=("${arg#*=}") ;;
  --repair-list=?*) [ -z "$repair" ] || usage; repair=${arg#*=} ;;
  -*) echo "There is no $arg." >&2; usage ;;
  *) words+=("$arg") ;;
esac; done
does=${words[0]:-}; channel=${words[1]:-}; tag=${words[2]:-}
[ -z "$repair" ] || [ "$does" = rollback ] || usage
case "$does $channel ${#words[@]}" in
  "build stable 3" | "verify stable 3" | "publish stable 3" | "rollback stable 3")
    [[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "$tag isn't a version like v0.2.0." ;;
  "refresh stable 2" | "refresh nightly 2" | "build nightly 2" | "verify nightly 2" | "publish nightly 2" | "rollback nightly 3") ;;
  "build stable 2" | "verify stable 2" | "publish stable 2" | "rollback stable 2" | "rollback nightly 2")
    fail "Which version? ./releases/release.sh $does $channel $([ "$channel" = stable ] && echo vX.Y.Z || echo VERSION)" ;;
  *) usage ;;
esac
[ -z "${ZONU_NOTARY:-}" ] || [ "${ZONU_SIGN:--}" != - ] || fail "ZONU_NOTARY is set without ZONU_SIGN. Apple only accepts what is signed with a certificate of its own: set ZONU_SIGN too, or unset ZONU_NOTARY."
# How mac/bundle.sh will sign. With a certificate the hardened runtime is always on.
signs=${ZONU_SIGN:--}; [ "$signs" != - ] || signs="-${ZONU_RUNTIME:+ with the hardened runtime}"
if [ "$channel" = stable ]; then name=Zonu; image=Zonu; else name="Zonu Nightly"; image=Zonu-Nightly; fi

lock
trash=$(mktemp -d)
mounted=; started=
tidy() {
  kill $(jobs -p) 2>/dev/null || true
  [ -z "$started" ] || kill -9 "$started" 2>/dev/null || true
  [ -z "$mounted" ] || hdiutil detach -quiet -force "$mounted" || true
  rm -rf "$trash"
}
trap tidy EXIT
trap 'exit 130' INT TERM

touch "$trash/abandon"
for v in ${abandon[@]+"${abandon[@]}"}; do
  [[ $v =~ ^[0-9]+[.][0-9]+[.][0-9]+(-nightly[.][0-9]+([.][0-9]+)?[+][a-f0-9]+)?$ ]] || fail "Expected --abandon=VERSION."
  case $does in build|verify) usage ;; esac
  printf '%s\n' "$v" >> "$trash/abandon"
done

mkdir -p "$store/builds" "$store/dmg"
if [ -n "$dry" ]; then
  mkdir "$trash/store"
  for part in builds dmg build online; do [ ! -e "$store/$part" ] || cp -Rc "$store/$part" "$trash/store/"; done
  store=$trash/store
fi
export ZONU_RELEASES=$store

# The list as GitHub's main has it. The one in this folder is neither read nor written.
git fetch -q origin main --tags
main=$(git rev-parse origin/main)
export ZONU_RELEASES_FILE=$trash/releases.json
git show "$main:$list" > "$ZONU_RELEASES_FILE"
keeper check >&2 || fail "Something is wrong with $list on main."

fact() { jq -r "$1" "$build/entry.json"; }
file_of() { echo "$build/$(fact '.url | split("/") | last')"; }

# ---- What to build ----

# Sets commit, and build when a build of it is here that can still go out.
choose() {
  local entry wants why
  if [ "$channel" = stable ]; then
    [ "$(git cat-file -t "refs/tags/$tag" 2>/dev/null)" = tag ] || fail "$tag isn't an annotated tag. Make one: git tag -a $tag -m 'Zonu ${tag#v}'"
    [ "$(git ls-remote origin "refs/tags/$tag" | cut -f 1)" = "$(git rev-parse "refs/tags/$tag")" ] || stop "$tag isn't on GitHub, or is a different one there: git push origin $tag"
    commit=$(git rev-parse "refs/tags/$tag^{commit}")
    wants=$(version_at "$commit")
    [ "v$wants" = "$tag" ] || fail "package.blood at $tag says version $wants."
  else
    commit=$main
  fi
  build=
  for entry in "$store"/builds/*/entry.json; do
    [ -f "$entry" ] || continue
    jq -e --arg channel "$channel" --arg commit "$commit" --arg tag "$tag" \
      '.channel == $channel and .commit == $commit and .tag == (if $tag == "" then null else $tag end) and
       (if $tag == "" then .version | endswith("+" + $commit[:7]) else .version == $tag[1:] end)' "$entry" > /dev/null || continue
    build=$(dirname "$entry")
    # One from before that was switched on must not go out in place of one that Apple has seen.
    if [ -n "${ZONU_NOTARY:-}" ] && [ ! -f "$build/notarised" ]; then
      echo "The build of $(fact .version) that is here isn't notarised, so it isn't used."
      build=; continue
    fi
    # Whoever changes the signature wants to see it on what goes out, and nobody else's in its place.
    if [ "$(cat "$build/signed" 2>/dev/null)" != "$signs" ]; then
      echo "The build of $(fact .version) that is here is signed another way than now, so it isn't used."
      build=; continue
    fi
    # Its number may be taken meanwhile, or something newer may be out. Then it's too late for this one.
    if why=$(listed 2>&1); then break; fi
    echo "The build of $(fact .version) that is here can't go out any more: $why"
    build=
  done
}

version_at() { git show "$1:package.blood" | sed -n 's/^ *version: "\(.*\)"$/\1/p'; }

# The entry with the time of now, and the list with it, both in the scratch folder.
listed() {
  jq --arg now "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '.date = $now' "$build/entry.json" > "$trash/entry.json"
  git show "$main:$list" > "$ZONU_RELEASES_FILE"
  keeper add "$trash/entry.json" "$nightlies" > "$trash/added"
}

# Ends here when this very thing is recorded already. verify looks at the image all the same.
done_before() {
  local version last
  if [ "$channel" = stable ]; then
    jq -e --arg v "${tag#v}" 'any(.releases[]; .version == $v)' "$ZONU_RELEASES_FILE" > /dev/null || return 0
    version=${tag#v}
    say "Zonu $version is published already."
  else
    last=$(jq -r '[.releases[] | select(.channel == "nightly")][0].commit // empty' "$ZONU_RELEASES_FILE")
    # Recording a release changes the list and nothing else. That's no reason for another nightly.
    [ -n "$last" ] && git diff --quiet "$last" "$main" -- . ":!$list" ":!releases/updates/*.txt" || return 0
    version=$(jq -r '[.releases[] | select(.channel == "nightly")][0].version' "$ZONU_RELEASES_FILE")
    say "Nothing new on main since Zonu $version."
  fi
  case $does in
    verify) recorded "$version"; verify ;;
    publish) catch_up ;;
  esac
  exit
}

deploy() {
  if [ -n "$repair" ]; then set -- "$@" --repair-list "$repair" "$channel" "${tag#v}"; fi
  ./site/deploy.sh --as-live "$@"
}

# Recorded isn't online yet, if somebody pulled the plug in between.
catch_up() {
  deploy --at "$main" ${dry:+--dry-run}
  if [ -z "$dry" ]; then sweep; elif [ -n "$would" ]; then fail "The real one would stop, see above."; fi
}

# Takes a version from the list, and its files from here or a verified download.
recorded() { # VERSION
  local file url
  build=$trash/recorded; mkdir "$build"
  jq --arg v "$1" '.releases[] | select(.version == $v)' "$ZONU_RELEASES_FILE" > "$build/entry.json"
  commit=$(fact .commit); url=$(fact .url); file=$(file_of)
  if [ -f "$store/dmg/${file##*/}" ]; then cp "$store/dmg/${file##*/}" "$file"
  else recover "$file" "$url" "$(fact .sizeBytes)" "$(fact .sha256)" ||
    fail "The image of $name $1 is neither in $store/dmg nor available online."; fi
  if [ "$(fact .update)" != null ]; then
    file=${file%.dmg}.aar
    if [ -f "$store/dmg/${file##*/}" ]; then cp "$store/dmg/${file##*/}" "$file"
    else recover "$file" "$(fact .update.url)" "$(fact .update.sizeBytes)" "$(fact .update.sha256)" ||
      fail "Missing archive."; fi
    git show "$main:releases/updates/$channel.txt" > "$trash/recorded.txt"
    release_keys "$ZONU_RELEASES_FILE" "$channel" "$trash/recorded.keys"
    check_feed "$trash" "$channel" "$trash/recorded.keys" "$trash/recorded.txt" "$ZONU_RELEASES_FILE"
  fi
}

# ---- Build ----

# Has Apple look at the image and puts its ticket on it, which changes the file.
notarise() { # IMAGE
  local answer=$trash/notary.json status id
  say "Send it to Apple. The answer usually takes a few minutes"
  # The answer counts, not the exit code.
  xcrun notarytool submit "$1" --keychain-profile "$ZONU_NOTARY" --wait --output-format json > "$answer" || true
  status=$(jq -r '.status // empty' "$answer" 2>/dev/null) || true
  if [ "$status" != Accepted ]; then
    cat "$answer" >&2
    id=$(jq -r '.id // empty' "$answer" 2>/dev/null) || true
    [ -z "$id" ] || xcrun notarytool log "$id" --keychain-profile "$ZONU_NOTARY" >&2 || true
    if [ -n "$status" ]; then fail "Apple didn't accept it, and says \"$status\". Its reasons are above. Nothing was built."; fi
    fail "Apple didn't answer. Are you online, and is there a keychain profile $ZONU_NOTARY? Nothing was built."
  fi
  { xcrun stapler staple "$1" && xcrun stapler validate "$1"; } > "$trash/staple.log" 2>&1 ||
    { cat "$trash/staple.log" >&2; fail "Apple accepted it, but its ticket didn't get onto the image. Nothing was built. Run this again."; }
  echo "  Accepted, and the ticket is on the image"
}

# Nightly versions use the three numbers before -nightly.
updating() { [ "${ZONU_SIGN:--}" != - ] && [[ $1 != 0.[012].* ]]; }

unsent=
build() {
  if [ -n "$build" ]; then look; echo "Built already: $(file_of)"; return; fi
  local wants version number file src=$trash/src began=$SECONDS
  wants=$(version_at "$commit")
  git cat-file -e "$commit:core/build.blood" 2>/dev/null || fail "${commit:0:7} is from before Zonu knew its channel, so it can't be built this way."
  keeper next "$channel" "$wants" "$commit" "$(date -u +%Y%m%d)" "$(git rev-list --count "$commit")" "$(cat "$store/build" 2>/dev/null || echo 0)" > "$trash/next"
  version=$(sed -n 's/^version=//p' "$trash/next"); number=$(sed -n 's/^build=//p' "$trash/next")
  [ -n "$version" ] && [ -n "$number" ] || fail "No version for ${commit:0:7}."
  file=$image-${version/+/-}.dmg
  echo "$name $version, build $number, from ${commit:0:7}"
  if [ "$does" = build ] && [ -n "$dry" ]; then echo "Dry run: nothing was built."; exit; fi
  if updating "$version"; then
    identity_team >/dev/null
    [ -n "${ZONU_NOTARY:-}" ] || fail "A signed update needs ZONU_NOTARY."
    git show "$commit:releases/updates/$channel.keys" > "$trash/source.keys" || fail "Missing $channel update keys."
    verifier "$trash" keys "$trash/source.keys"
  fi
  # Nobody else gets this number, whatever becomes of this build.
  echo "$number" > "$store/build"

  # Fresh copies of just that commit: whatever lies around in this folder can't get in. One is checked while the
  # other is built, and without both there is no release.
  local jobs=() job bad=
  mkdir "$src" "$trash/checked"
  unpack "$commit" "$src" && unpack "$commit" "$trash/checked" || fail "Nothing was built."
  # An inherited ZONU_OUT would put the app and the image outside of the copy, over whatever is there.
  (cd "$src" && unset ZONU_OUT && { [ -z "$dry" ] || unset ZONU_NOTARY; } && ZONU_VERSION=$version ZONU_COMMIT=$commit ZONU_BUILD=$number ./mac/bundle.sh "$channel") > "$trash/build.log" 2>&1 9>&- & jobs+=("build:$!")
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
  local code=1
  if [ -f "$src/CHANGELOG.md" ]; then code=0; (cd "$src" && blood run zonu.changelog.main -- notes "$part" 9>&-) > "$trash/notes" || code=$?; fi
  if [ $code = 0 ]; then notes=$(cat "$trash/notes")
  elif [ $code = 3 ]; then fail "The notes couldn't be written. Nothing was built."
  elif [ "$channel" = stable ]; then fail "CHANGELOG.md at $tag has no notes for $version."
  else echo "No notes for this nightly."; fi

  # Before size and checksum are taken, and before anything is where a build would be looked for.
  mv "$src/build/$image.dmg" "$trash/$file"
  if [ -z "${ZONU_NOTARY:-}" ]; then :
  elif [ -n "$dry" ]; then unsent=1; echo "Dry run: nothing is sent to Apple."
  else notarise "$trash/$file"; fi

  build=$store/builds/$version
  rm -rf "$build.part"; mkdir "$build.part"
  mv "$trash/$file" "$build.part/$file"
  [ -z "${ZONU_NOTARY:-}" ] || [ -n "$unsent" ] || touch "$build.part/notarised"
  echo "$signs" > "$build.part/signed"
  jq -n --arg version "$version" --arg channel "$channel" --arg commit "$commit" --arg tag "$tag" --argjson build "$number" \
    --arg min "$(plutil -extract LSMinimumSystemVersion raw "$src/mac/Info.plist")" --arg url "$site/downloads/$file" \
    --argjson size "$(stat -f %z "$build.part/$file")" --arg sum "$(sum_of "$build.part/$file")" --argjson notes "$notes" \
    '{version: $version, channel: $channel, date: null, commit: $commit, tag: (if $tag == "" then null else $tag end), build: $build,
      minMacOS: $min, arch: "arm64", url: $url, sizeBytes: $size, sha256: $sum, notes: $notes, benchmarks: null, yanked: false}' > "$build.part/entry.json"
  if updating "$version"; then
    pack_update "$src/build/$name.app" "$build.part/${file%.dmg}.aar"
    jq --slurpfile a "$trash/update.json" '.update = $a[0]' "$build.part/entry.json" > "$trash/updated"
    mv "$trash/updated" "$build.part/entry.json"
  fi
  rm -rf "$build"; mv "$build.part" "$build"
  say "Built in $((SECONDS - began)) s: $build/$file"
  look
}

# ---- Verify ----

is() { [ "$2" = "$3" ] || fail "$1 is \"$2\" and should be \"$3\"."; echo "  $1: $2"; }

# Starts the app for a few seconds: launch LOG VARIABLE=VALUE… The folder with the real to-dos is closed to it
# by the system, whatever the app itself does.
launch() {
  local log=$1 tenths=${ZONU_LAUNCH:-60}; shift
  local rules="(version 1)(allow default)(deny file-read-data file-write* (subpath \"$HOME/Library/Application Support/Zonu\"))"
  env "$@" sandbox-exec -p "$rules" "$app/Contents/MacOS/$program" > "$log" 2>&1 9>&- & started=$!
  for ((i = 0; i < tenths; i++)); do kill -0 "$started" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$started" 2>/dev/null; then
    kill "$started"; wait "$started" 2>/dev/null || true; started=; return 0
  fi
  local code=0; wait "$started" || code=$?; started=
  return $((code == 0 ? 99 : code))
}

# Whether Macs will take the image and the app in it for one that Apple has seen.
seen_by_apple() { # IMAGE
  local log=$trash/apple.log signed
  refused() { cat "$log" >&2; fail "$1"; }
  xcrun stapler validate "$1" > "$log" 2>&1 || refused "The image has no ticket from Apple. To look at one that never had any, unset ZONU_NOTARY and ZONU_SIGN."
  spctl --assess --type open --context context:primary-signature -v "$1" > "$log" 2>&1 || refused "macOS wouldn't open the image."
  spctl --assess --type execute -vv "$app" > "$log" 2>&1 || refused "macOS wouldn't start the app."
  grep -q '^source=Notarized Developer ID$' "$log" || refused "macOS doesn't take the app for one that Apple has seen."
  codesign -dvv "$app" > "$log" 2>&1 || refused "The app's signature can't be read."
  signed=$(cat "$log")
  grep -qE 'flags=0x[0-9a-f]+\(([a-z-]+,)*runtime[,)]' <<< "$signed" || refused "The app is signed without the hardened runtime."
  grep '^TeamIdentifier=' <<< "$signed" | grep -qv 'not set' || refused "The app's signature names no team."
  grep -q '^Timestamp=' <<< "$signed" || refused "The app's signature has no time from Apple's clock."
  codesign -d --entitlements - "$app" > "$log" 2>&1 || refused "What the app is allowed to do can't be read."
  ! grep -q get-task-allow "$log" || refused "The app lets other programs reach into it (get-task-allow), as only a build for testing may."
  echo "  Notarised by Apple, and $(grep '^TeamIdentifier=' <<< "$signed")"
}

# Whether the image is the one that was asked for, down to what is written into the signed app. Leaves it open.
look() {
  local file want_id
  [ -z "$mounted" ] || return 0
  file=$(file_of)
  say "Look at $(basename "$file")"
  is "SHA-256" "$(sum_of "$file")" "$(fact .sha256)"
  is "Size" "$(stat -f %z "$file")" "$(fact .sizeBytes)"
  hdiutil verify -quiet "$file" || fail "The disk image is damaged."
  mkdir -p "$trash/image"
  hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$trash/image" "$file" && mounted=$trash/image
  app="$mounted/$name.app"
  [ "$(readlink "$mounted/Applications")" = /Applications ] || fail "The image has no link to Applications."
  codesign --verify --strict --deep "$app" || fail "The signature doesn't fit the app."
  if [ -n "$unsent" ]; then echo "  Not seen by Apple, because this is a dry run"
  elif [ -n "${ZONU_NOTARY:-}" ] || [ -f "$build/notarised" ] || [ "$(fact .update)" != null ]; then seen_by_apple "$file"; fi
  plist() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }
  want_id=nu.zo.app; [ "$channel" = stable ] || want_id=nu.zo.app.nightly
  is Identifier "$(plist CFBundleIdentifier)" "$want_id"
  is "Signed as" "$(codesign -d --verbose=1 "$app" 2>&1 | sed -n 's/^Identifier=//p')" "$want_id"
  is Name "$(plist CFBundleDisplayName)" "$name"
  is Version "$(plist CFBundleShortVersionString)" "$(version_at "$commit" | if [ "$channel" = stable ]; then cat; else fact '.version | split("-")[0]'; fi)"
  is Build "$(plist CFBundleVersion)" "$(fact .build)"
  is "Full version" "$(plist ZonuVersion)" "$(fact .version)"
  is Channel "$(plist ZonuChannel)" "$channel"
  is Commit "$(plist ZonuCommit)" "$commit"
  for part in LICENSE THIRD_PARTY_NOTICES.md; do git show "$commit:$part" | cmp -s - "$app/Contents/Resources/$part" || fail "$part isn't in the app as it is in the repository."; done
  program=$(plist CFBundleExecutable)
  is Processor "$(lipo -archs "$app/Contents/MacOS/$program")" arm64
  is "Built for macOS" "$(vtool -show-build "$app/Contents/MacOS/$program" | awk '$1 == "minos" { print $2 }')" "$(fact .minMacOS)"
  if [ "$(fact .update)" != null ]; then
    if [ "$build" != "$trash/recorded" ]; then
      updating "$(fact .version)" && [ -n "${ZONU_NOTARY:-}" ] || fail "A signed update needs Developer ID and notarisation."
      [ -n "$unsent" ] || [ -f "$build/notarised" ] || fail "Missing notarisation record."
    fi
    check_archive "$file"
  elif [ "$build" != "$trash/recorded" ] && updating "$(fact .version)"; then
    fail "This build lacks the required update archive."
  elif plutil -extract ZonuUpdateKey raw "$app/Contents/Info.plist" >/dev/null 2>&1 ||
       [ -n "$(find "$app" -name 'libzonu-update*.dylib' -print -quit)" ]; then
    fail "Updater in a manual-only release."
  fi
}

verify() {
  local mark home=$trash/home stable="$trash/home/Library/Application Support/Zonu" nightly="$trash/home/Library/Application Support/Zonu Nightly"
  look
  # Good for exactly this entry, and the checksum of the image is in it.
  mark=$(sum_of "$build/entry.json")
  if [ "$(cat "$build/verified" 2>/dev/null)" = "$mark" ]; then echo "  Started before, and that went well"; return; fi

  # With a home of its own there is nothing of anybody's in reach.
  mkdir -p "$stable" "$trash/todos"
  runs() { launch "$trash/log" "$@" || { cat "$trash/log" >&2; fail "It doesn't stay open."; }
    ! grep -q '^zonu' "$trash/log" || { cat "$trash/log" >&2; fail "It started with an error."; }; }
  if [ "$channel" = stable ]; then
    runs HOME="$home" ZONU_HOME="$trash/todos"
    [ -n "$(ls -A "$trash/todos")" ] || fail "It didn't use its folder."
    echo "  Starts, and stays open"
  else
    runs HOME="$home" ZONU_NIGHTLY_HOME="$trash/todos"
    [ -n "$(ls -A "$trash/todos")" ] || fail "It didn't use its folder."
    echo "  Starts, and stays open"
    # ZONU_HOME is the stable Zonu's.
    mkdir "$trash/theirs"; echo '{}' > "$trash/theirs/zonu.json"
    runs -u ZONU_NIGHTLY_HOME HOME="$home" ZONU_HOME="$trash/theirs"
    [ -n "$(ls -A "$nightly")" ] || fail "It has no folder of its own."
    if launch "$trash/log" HOME="$home" ZONU_NIGHTLY_HOME="$stable"; then fail "It opens the folder of the stable Zonu."; fi
    if launch "$trash/log" -u ZONU_HOME HOME="$home" ZONU_NIGHTLY_HOME="$trash/theirs"; then fail "It opens to-dos that aren't its own."; fi
    [ -z "$(ls -A "$stable")" ] && [ "$(ls -A "$trash/theirs"; cat "$trash/theirs/zonu.json")" = "$(printf 'zonu.json\n{}')" ] || fail "It wrote into a folder of the stable Zonu."
    echo "  Keeps to its own folder, and refuses those of the stable Zonu"
  fi
  echo "$mark" > "$build/verified"
}

# ---- Publish ----

# Records the list on GitHub's main and then makes the website what it says. In this order, whatever is cut off or
# fails in between can always be finished: the website is only behind, and what is online is never without a record.
out() { # MESSAGE
  local blob record trial=()
  if has_updates "$ZONU_RELEASES_FILE" "$channel"; then
    plan_feed
    trial=(--trial "$channel" "$trash")
  elif [ -s "$trash/abandon" ]; then fail "No signed release to abandon."
  elif [ "$does" = refresh ]; then fail "There is no $channel feed to refresh."; fi
  # A rehearsal commit on top of main, made without touching this folder.
  blob=$(git hash-object -w "$ZONU_RELEASES_FILE")
  export GIT_INDEX_FILE=$trash/index
  git read-tree "$main"
  git update-index --cacheinfo "100644,$blob,$list"
  record=$(git commit-tree "$(git write-tree)" -p "$main" -m "$1")
  unset GIT_INDEX_FILE
  git diff --stat "$main" "$record"

  say "Rehearse"
  if ! deploy --at "$record" --dry-run ${trial[@]+"${trial[@]}"}; then [ -n "$dry" ] || fail "Nothing was published."; would=1; fi
  if [ -n "$dry" ]; then
    [ -z "$would" ] || fail "The real one would stop, see above."
    exit 0
  fi

  if [ -f "$trash/payload" ]; then
    sign_feed
    export GIT_INDEX_FILE=$trash/index
    blob=$(git hash-object -w "$trash/feed")
    git update-index --add --cacheinfo "100644,$blob,releases/updates/$channel.txt"
    # Scope exceptions to the one signed record, including retries of that deployment.
    { printf '%s\n\n' "$1"; sed "s/^/Zonu-Abandon-$channel: /" "$trash/abandon"; } > "$trash/message"
    record=$(git commit-tree "$(git write-tree)" -p "$main" -F "$trash/message")
    unset GIT_INDEX_FILE
  fi
  if [ "$does" = publish ]; then
    save_assets "$trash/entry.json" "$store/dmg" "$trash" || fail "Could not verify the GitHub copies. Nothing was recorded."
  fi
  say "$1"
  # GitHub only takes it if main is still where it was.
  check_lock
  git push -q origin "$record:refs/heads/main" || echo "GitHub reports a failure. Looking at main there:" >&2
  git fetch -q origin main || fail "Can't see whether GitHub's main has it. Run this again."
  git merge-base --is-ancestor "$record" origin/main || fail "It isn't on GitHub's main. Nothing was published. Did somebody push meanwhile? Then run this again."
  deploy --at "$record" || fail "Recorded, but not online yet. Run this again, or ./site/deploy.sh."
  sweep
  echo "$1: recorded on GitHub's main, and online."
}

# What is online is in dmg/. Builds that are out or whose number is taken can't be used any more, nor can the images of
# nightlies that are no longer listed.
sweep() {
  local last entry file
  last=$(jq .lastBuild "$ZONU_RELEASES_FILE")
  for entry in "$store"/builds/*/entry.json; do
    if [ -f "$entry" ] && [ "$(jq .build "$entry")" -le "$last" ]; then rm -rf "$(dirname "$entry")"; fi
  done
  for file in "$store"/dmg/Zonu-Nightly-*.{dmg,aar}; do
    if [ -f "$file" ] && ! jq -e --arg f "/${file##*/}" 'any(.releases[]; (.url | endswith($f)) or ((.update.url // "" ) | endswith($f)))' "$ZONU_RELEASES_FILE" > /dev/null; then rm "$file"; fi
  done
}

ready() { local why; why=$(not_main); [ -z "$why" ] || stop "$why"; }

case $does in
  build) done_before; choose; build ;;
  verify)
    done_before; choose; [ -n "$build" ] || fail "Not built yet: ./releases/release.sh build $channel${tag:+ $tag}"
    verify ;;
  publish)
    ready
    # An interrupted publish can go online in done_before, even without another build.
    if [ "$channel" = stable ] && [ -z "$dry" ]; then
      say "Test the bundle and release scripts"
      ./mac/bundle_test.sh 9>&- || fail "Bundle tests failed. Nothing was published."
      ./releases/release_test.sh 9>&- || fail "Release trials failed. Nothing was published."
    fi
    done_before; choose; build; verify
    listed || fail "Nothing was published."
    # Before it's recorded, so that a record without its image can't be. Nothing recorded has this name, see done_before.
    cp "$(file_of)" "$store/dmg/"
    if [ "$(fact .update)" != null ]; then file=$(file_of); cp "${file%.dmg}.aar" "$store/dmg/"; fi
    out "Publish $name $(fact .version)" ;;
  refresh)
    ready
    out "Refresh the $name update feed" ;;
  rollback)
    ready
    version=${tag#v}
    keeper yank "$channel" "$version" > "$trash/yank"
    cat "$trash/yank"
    if grep -q '^already=' "$trash/yank"; then catch_up; exit; fi
    out "Withdraw $name $version" ;;
esac
