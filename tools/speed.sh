#!/bin/bash
# Measures how fast Ding is and adds the result to docs/speed.json.
#   ./tools/speed.sh                   the last commit, built and packed as for people to download
#   ./tools/speed.sh --commit COMMIT   another one
#   ./tools/speed.sh --dmg IMAGE       a disk image that was released, a file or an https address, instead of building one
#   ./tools/speed.sh --before COMMIT   also an older one, or an IMAGE, mixed with it, so that the two can be compared
#   ./tools/speed.sh --quick           a few minutes to see that it works. Its numbers go to build/speed and mean nothing
#   ./tools/speed.sh --again NOTES     works out the numbers once more from kept notes, a folder or a notes.tar.xz
# Only images that releases/releases.json on GitHub's main lists by their SHA-256 are opened: the test ticks off to-dos, and nothing
# else about an image shows that it leaves the real ones alone. The commit is the one listed there.
# Ding opens in front again and again for about an hour per build. Plug the Mac in, quit Ding, start this and leave the Mac alone.
set -euo pipefail
cd "$(dirname "$0")/.."

from_here=$OLDPWD
# Files are named as seen from where this was started.
place() { case $1 in /* | https://*) echo "$1" ;; *) echo "$from_here/$1" ;; esac; }
usage() { sed -n '2,12s/^# *//p' "$0"; exit 64; }
how=full commit='' image='' before='' again=''
while [ $# -gt 0 ]; do
  case $1 in
    --quick) how=quick; shift; continue ;;
    --commit | --dmg | --before | --again) [ -n "${2:-}" ] || usage ;;
    *) usage ;;
  esac
  case $1 in --commit) commit=$2 ;; --dmg) image=$(place "$2") ;; --before) before=$2 ;; --again) again=$(place "$2") ;; esac
  shift 2
done
[ -z "$commit" ] || [ -z "$image" ] || usage
# Kept notes say themselves what they are of, and whether they were a trial.
[ -z "$again" ] || [ "$how$commit$image$before" = full ] || usage

here=$PWD
work=$here/build/speed
results=$here/docs/speed.json
mkdir -p "$work"
blood build --release ding.speed.main -o "$work/bench"

if [ -n "$again" ]; then
  notes=$again
  if [ -f "$again" ]; then
    notes=$(mktemp -d "$work/again-XXXXXX")
    tar -xf "$again" -C "$notes"
  fi
  mkdir -p "$work/again"
  "$work/bench" read "$notes" "$work/again/speed.json"
  echo "$work/again/speed.json"
  exit
fi

flags="-std=c23 -O2 -Wall -mmacosx-version-min=15.0 -arch arm64"
clang $flags -dynamiclib mac/speed_watch.m -o "$work/watch.dylib" -framework AppKit -framework Metal -framework QuartzCore & one=$!
clang $flags -fobjc-arc mac/speed_open.m -o "$work/open" -framework AppKit -framework IOKit -framework QuartzCore \
  -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo & two=$!
wait $one; wait $two
# What it decides with, tried out on made-up pictures and processes.
"$work/open" try > "$work/try.txt" || { cat "$work/try.txt" >&2; exit 1; }

seed=$(date +%s)
notes=$work/notes-$seed
mkdir "$notes"

# Which commit a released image is from, by the list that ./releases/release.sh keeps. Sets $commit. A signature proves nothing,
# since Ding's is one that anybody can make, and neither does what is written into the app.
approve() { # image
  local sum entry channel version
  sum=$(shasum -a 256 "$1" | cut -d ' ' -f 1)
  git fetch -q origin main
  entry=$(git show origin/main:releases/releases.json 2>/dev/null | jq -r --arg sum "$sum" '.releases[] | select(.sha256 == $sum) | "\(.channel) \(.version) \(.commit)"' | head -1) || true
  [ -n "$entry" ] || { echo "No release in releases/releases.json on GitHub's main has the SHA-256 $sum. The image wasn't opened. For a version that isn't released use --commit." >&2; exit 1; }
  read -r channel version commit <<< "$entry"
  # A nightly has a folder of its own, which DING_HOME doesn't move.
  [ "$channel" = stable ] || { echo "$version is a $channel. This test knows the made-up to-dos of the stable Ding only." >&2; exit 1; }
}

# Takes a version out of its disk image, as people do, so that what is measured is what they get. The image is one that was
# released, or else built here from a clean copy of the commit. Image and app are kept in build/speed/kept. Any step that fails
# ends the test, which it wouldn't inside of $(...).
# The app may have another name by now. What it is called and where its program is, it says itself.
key() { plutil -extract "$2" raw -o - "$1/Contents/Info.plist" 2>/dev/null || true; }
unpack() { # now or before, commit or nothing, image or nothing
  local commit=$2 image=$3 source=built to=$work/kept/$1-$seed from at app exe version said
  mkdir -p "$to"
  if [ -n "$image" ]; then
    source=released
    case $image in
      https://*) curl -fL --proto '=https' --no-progress-meter -o "$to/image.dmg" "$image" ;;
      *) cp "$image" "$to/image.dmg" ;;
    esac
    approve "$to/image.dmg"
  fi
  # In our own source, and not in a program that could say anything. The listener looks once more before it types.
  git grep -q '"DING_HOME"' "$commit" -- store.blood || { echo "The Ding of $commit doesn't know DING_HOME, so it would open somebody's real to-dos. It wasn't opened." >&2; exit 1; }
  if [ -z "$image" ]; then
    from=$work/checkout-$commit
    rm -rf "$from"; mkdir -p "$from"
    git archive "$commit" | tar -x -C "$from"
    "$from/mac/bundle.sh" >&2
    mv "$from/build/Ding.dmg" "$to/image.dmg"
  fi
  hdiutil verify -quiet "$to/image.dmg"
  at=$(mktemp -d)
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$at" "$to/image.dmg"
  app=$(basename "$(ls -d "$at"/*.app | head -1)")
  ditto "$at/$app" "$to/$app" || { hdiutil detach -quiet "$at"; exit 1; }
  hdiutil detach -quiet "$at"
  app=$to/$app
  codesign --verify --strict "$app"
  # A browser marks what it loads, and macOS would ask about the first launch, which isn't measured. This is one of our own releases.
  [ "$source" = built ] || xattr -dr com.apple.quarantine "$app" 2>/dev/null || true
  exe=$(key "$app" CFBundleExecutable)
  version=$(key "$app" DingVersion); [ -n "$version" ] || version=$(key "$app" CFBundleShortVersionString)
  said=$(key "$app" DingCommit)
  if [ -n "$said" ] && [ "$(git rev-parse "$said^{commit}")" != "$(git rev-parse "$commit^{commit}")" ]; then
    echo "The app says it is from $said, and not from $commit." >&2; exit 1
  fi
  commit=$(git rev-parse --short "$commit^{commit}")
  if [ -z "$image" ]; then
    cmp "$from/build/$(basename "$app")/Contents/MacOS/$exe" "$app/Contents/MacOS/$exe"
    rm -rf "$from"
  fi
  jq -n --arg name "$1" --arg version "$version" --arg commit "$commit" --arg date "$(git log -1 --format=%cs "$commit")" --arg app "$app" \
    --arg image "$to/image.dmg" --arg exe "$exe" --arg source "$source" '$ARGS.named' >> "$notes/builds.txt"
}

[ -n "$commit$image" ] || commit=HEAD
unpack now "${commit:+$(git rev-parse --short "$commit")}" "$image"
case $before in
  "") ;;
  https://* | *.dmg) unpack before "" "$(place "$before")" ;;
  *) unpack before "$(git rev-parse --short "$before")" "" ;;
esac
jq -s . "$notes/builds.txt" > "$notes/builds.json"

# What it was measured with. A changed copy of the test says so.
changed=
[ -z "$(git status --porcelain -- tools mac)" ] || changed=" with changes"
{
  echo "harness $(git rev-parse HEAD)$changed"
  echo "blood $(blood --version | head -1)"
  echo "clang $(clang --version | head -1)"
  echo "sdk macOS $(xcrun --show-sdk-version)"
  echo "build ./mac/bundle.sh, but for images that were released"
  shasum -a 256 "$work/open" "$work/watch.dylib" "$work/bench" | sed "s|$work/||; s/^/sha256 /"
} > "$notes/tools.txt"

# The word $how alone decides whether this is a trial.
[ "$how" = full ] || { results=$work/quick/speed.json; rm -rf "$work/quick"; mkdir "$work/quick"; }
"$work/bench" run "$notes" "$seed" "$how"
"$work/bench" read "$notes" "$results"
echo "$results"
