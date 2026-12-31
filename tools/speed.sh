#!/bin/bash
# Measures how fast Zonu is and adds the result to docs/speed.json.
#   ./tools/speed.sh                   the last commit, built and packed as for people to download
#   ./tools/speed.sh --commit COMMIT   another one
#   ./tools/speed.sh --dmg IMAGE       a disk image that was released, a file or an https address, instead of building one
#   ./tools/speed.sh --before COMMIT   also an older one, or an IMAGE, mixed with it, so that the two can be compared
#   ./tools/speed.sh --quick           a few minutes to see that it works. Its numbers go to build/speed and mean nothing
#   ./tools/speed.sh --again NOTES     works out the numbers once more from kept notes, a folder or a notes.tar.xz
# Only images that releases/releases.json on GitHub's main lists by their SHA-256 are opened: the test ticks off to-dos, and nothing
# else about an image shows that it leaves the real ones alone. The commit is the one listed there.
# Zonu opens in front again and again for about an hour per build. Plug the Mac in, quit Zonu, start this and leave the Mac alone.
set -euo pipefail
cd "$(dirname "$0")/.."
. tools/speed_shared.sh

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
blood build --release zonu.speed.main -o "$work/bench"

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

helpers "$work"
# What it decides with, tried out on made-up pictures and processes.
"$work/open" try > "$work/try.txt" || { cat "$work/try.txt" >&2; exit 1; }

seed=$(date +%s)
notes=$work/notes-$seed
mkdir "$notes"

# Takes a version out of its disk image, as people do, so that what is measured is what they get. The image is one that was
# released, or else built here from a clean copy of the commit. Image and app are kept in build/speed/kept. Any step that fails
# ends the test, which it wouldn't inside of $(...).
# The app may have another name by now. What it is called and where its program is, it says itself.
unpack() { # now or before, commit or nothing, image or nothing
  local commit=$2 image=$3 source=built to=$work/kept/$1-$seed from at app heard exe version='' said
  mkdir -p "$to"
  if [ -n "$image" ]; then
    source=released
    case $image in
      https://*) curl -fL --proto '=https' --no-progress-meter -o "$to/image.dmg" "$image" ;;
      *) cp "$image" "$to/image.dmg" ;;
    esac
    fetch_list "$notes/releases.json"
    approve "$to/image.dmg" "$notes/releases.json"
  fi
  # In our own source, and not in a program that could say anything. The listener looks once more before it types.
  git grep -q '"ZONU_HOME"' "$commit" -- store.blood || { echo "The Zonu of $commit doesn't know ZONU_HOME, so it would open somebody's real to-dos. It wasn't opened." >&2; exit 1; }
  # The updater has a folder of its own, by the home folder it is told. mac/speed_open.m tells it one, and looks whether that arrived.
  if git cat-file -e "$commit:update_worker.blood" 2> /dev/null && ! git grep -q 'std.sys.home_dir()' "$commit" -- update_worker.blood; then
    echo "The updater of $commit doesn't go by HOME, so it could reach somebody's real updates. It wasn't opened." >&2; exit 1
  fi
  if [ -z "$image" ]; then
    from=$work/checkout-$commit
    rm -rf "$from"; mkdir -p "$from"
    git archive "$commit" | tar -x -C "$from"
    pack_in "$from" >&2
    mv "$from/build/Zonu.dmg" "$to/image.dmg"
  fi
  hdiutil verify -quiet "$to/image.dmg"
  at=$(mktemp -d)
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$at" "$to/image.dmg"
  app=$(basename "$(ls -d "$at"/*.app | head -1)")
  ditto "$at/$app" "$to/$app" || { hdiutil detach -quiet "$at"; exit 1; }
  hdiutil detach -quiet "$at"
  app=$to/$app
  codesign --verify --strict "$app"
  [ -z "$image" ] || is_release "$app" "$version" "$commit"
  # A browser marks what it loads, and macOS would ask about the first launch, which isn't measured. This is one of our own releases.
  [ "$source" = built ] || xattr -dr com.apple.quarantine "$app" 2>/dev/null || true
  exe=$(key "$app" CFBundleExecutable)
  version=$(key "$app" ZonuVersion); [ -n "$version" ] || version=$(key "$app" CFBundleShortVersionString)
  said=$(key "$app" ZonuCommit)
  if [ -n "$said" ] && [ "$(git rev-parse "$said^{commit}")" != "$(git rev-parse "$commit^{commit}")" ]; then
    echo "The app says it is from $said, and not from $commit." >&2; exit 1
  fi
  commit=$(git rev-parse --short "$commit^{commit}")
  if [ -z "$image" ]; then
    cmp "$from/build/$(basename "$app")/Contents/MacOS/$exe" "$app/Contents/MacOS/$exe"
    rm -rf "$from"
  fi
  heard=$(for_listener "$app" "$to/listened")
  jq -n --arg name "$1" --arg version "$version" --arg commit "$commit" --arg date "$(git log -1 --format=%cs "$commit")" --arg app "$app" --arg heard "$heard" \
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
