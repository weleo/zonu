#!/bin/bash
# Measures how fast Ding is and adds the result to docs/speed.json.
#   ./tools/speed.sh                   the last commit, built and packed as for people to download
#   ./tools/speed.sh --commit COMMIT   another one
#   ./tools/speed.sh --dmg IMAGE       a disk image that was released, a file or an https address, instead of building one
#   ./tools/speed.sh --before COMMIT   also an older one, or an IMAGE, mixed with it, so that the two can be compared
#   ./tools/speed.sh --quick           a few minutes to see that it works. Its numbers go to build/speed and mean nothing
#   ./tools/speed.sh --again NOTES     works out the numbers once more from kept notes, a folder or a notes.tar.xz
# An image says itself which commit it is from. For one that doesn't, name it with --commit.
# Ding opens in front again and again for about an hour per build. Plug the Mac in, quit Ding, start this and leave the Mac alone.
set -euo pipefail
cd "$(dirname "$0")/.."

from_here=$OLDPWD
# Files are named as seen from where this was started.
place() { case $1 in /* | https://*) echo "$1" ;; *) echo "$from_here/$1" ;; esac; }
usage() { sed -n '2,11s/^# *//p' "$0"; exit 64; }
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

seed=$(date +%s)
notes=$work/notes-$seed
mkdir "$notes"

# Takes a version out of its disk image, as people do, so that what is measured is what they get. The image is one that was
# released, or else built here from a clean copy of the commit. Image and app are kept in build/speed/kept. Sets $built. Any step
# that fails ends the test, which it wouldn't inside of $(...).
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
  else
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
  # A browser marks what it loads, and macOS would ask about the first launch. That one isn't measured.
  xattr -dr com.apple.quarantine "$app" 2>/dev/null || true
  exe=$(key "$app" CFBundleExecutable)
  # An app that has never heard of the scratch folder would open somebody's real to-dos.
  for word in DING_HOME ding.json; do
    LC_ALL=C grep -qaF "$word" "$app/Contents/MacOS/$exe" || { echo "$image: this app doesn't know $word, so it can't be opened with made-up to-dos. It wasn't opened." >&2; exit 1; }
  done
  version=$(key "$app" DingVersion); [ -n "$version" ] || version=$(key "$app" CFBundleShortVersionString)
  said=$(key "$app" DingCommit)
  if [ -n "$said" ] && [ -n "$commit" ] && [ "$(git rev-parse "$said^{commit}")" != "$(git rev-parse "$commit^{commit}")" ]; then
    echo "$image says it is from $said, and not from $commit." >&2; exit 1
  fi
  commit=${said:-$commit}
  [ -n "$commit" ] || { echo "$image doesn't say which commit it is from. For --dmg, name it with --commit." >&2; exit 1; }
  commit=$(git rev-parse --short "$commit^{commit}")
  if [ -z "$image" ]; then
    cmp "$from/build/$(basename "$app")/Contents/MacOS/$exe" "$app/Contents/MacOS/$exe"
    rm -rf "$from"
  fi
  built="$1,$version,$commit,$(git log -1 --format=%cs "$commit"),$app,$to/image.dmg,$exe,$source"
}

[ -n "$commit$image" ] || commit=HEAD
unpack now "${commit:+$(git rev-parse --short "$commit")}" "$image"; builds=("$built")
case $before in
  "") ;;
  https://* | *.dmg) unpack before "" "$(place "$before")"; builds+=("$built") ;;
  *) unpack before "$(git rev-parse --short "$before")" ""; builds+=("$built") ;;
esac

# What it was measured with. A changed copy of the test says so.
changed=
[ -z "$(git status --porcelain -- tools mac)" ] || changed=" with changes"
{
  echo "harness $(git rev-parse HEAD)$changed"
  echo "blood $(blood --version | head -1)"
  echo "clang $(clang --version | head -1)"
  echo "sdk macOS $(xcrun --show-sdk-version)"
  echo "build ./mac/bundle.sh${image:+, but for a released image: $(basename "$image")}"
  shasum -a 256 "$work/open" "$work/watch.dylib" "$work/bench" | sed "s|$work/||; s/^/sha256 /"
} > "$notes/tools.txt"

# The word $how alone decides whether this is a trial.
[ "$how" = full ] || { results=$work/quick/speed.json; rm -rf "$work/quick"; mkdir "$work/quick"; }
"$work/bench" run "$notes" "$seed" "$how" "${builds[@]}"
"$work/bench" read "$notes" "$results"
echo "$results"
