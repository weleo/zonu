#!/bin/bash
# Measures how fast Ding is and adds the result to docs/speed.json.
#   ./tools/speed.sh                   the last commit, built and packed as for people to download
#   ./tools/speed.sh --commit COMMIT   another one
#   ./tools/speed.sh --before COMMIT   also an older one, mixed with it, so that the two can be compared
#   ./tools/speed.sh --quick           a few minutes to see that it works. Its numbers go to build/speed and mean nothing
#   ./tools/speed.sh --again NOTES     works out the numbers once more from kept notes, a folder or a notes.tar.xz
# Ding opens in front again and again for about an hour per build. Plug the Mac in, quit Ding, start this and leave the Mac alone.
set -euo pipefail
cd "$(dirname "$0")/.."

how=full commit=HEAD before= again=
while [ $# -gt 0 ]; do
  case $1 in
    --quick) how=quick; export DING_SPEED_TRIAL=1 ;;
    --commit) commit=$2; shift ;;
    --before) before=$(git rev-parse --short "$2"); shift ;;
    --again) again=$2; shift ;;
    *) sed -n '2,8s/^# *//p' "$0"; exit 64 ;;
  esac
  shift
done
commit=$(git rev-parse --short "$commit")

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

# Builds a commit from a clean copy and takes Ding out of its disk image, as people do, so that what is measured is what they get.
# Both are kept in build/speed/kept. Sets $built. Any step that fails ends the test, which it wouldn't inside of $(...).
unpack() { # name, commit
  local from=$work/checkout-$2 to=$work/kept/$2-$seed at
  rm -rf "$from"; mkdir -p "$from" "$to"
  git archive "$2" | tar -x -C "$from"
  "$from/mac/bundle.sh" >&2
  mv "$from/build/Ding.dmg" "$to/"
  hdiutil verify -quiet "$to/Ding.dmg"
  at=$(mktemp -d)
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$at" "$to/Ding.dmg"
  ditto "$at/Ding.app" "$to/Ding.app" || { hdiutil detach -quiet "$at"; exit 1; }
  hdiutil detach -quiet "$at"
  codesign --verify --strict "$to/Ding.app"
  cmp "$from/build/Ding.app/Contents/MacOS/ding" "$to/Ding.app/Contents/MacOS/ding"
  built="$1,$(sed -n 's/^ *version: "\(.*\)"$/\1/p' "$from/package.blood"),$2,$(git log -1 --format=%cs "$2"),$to/Ding.app,$to/Ding.dmg"
  rm -rf "$from"
}

unpack now "$commit"; builds=("$built")
if [ -n "$before" ]; then unpack before "$before"; builds+=("$built"); fi

# What it was measured with. A changed copy of the test says so.
changed=
[ -z "$(git status --porcelain -- tools mac)" ] || changed=" with changes"
{
  echo "harness $(git rev-parse HEAD)$changed"
  echo "blood $(blood --version | head -1)"
  echo "clang $(clang --version | head -1)"
  echo "sdk macOS $(xcrun --show-sdk-version)"
  echo "build ./mac/bundle.sh"
  shasum -a 256 "$work/open" "$work/watch.dylib" "$work/bench" | sed "s|$work/||; s/^/sha256 /"
} > "$notes/tools.txt"

[ "$how" = full ] || { results=$work/quick/speed.json; rm -rf "$work/quick"; mkdir "$work/quick"; }
"$work/bench" run "$notes" "$seed" "$how" "${builds[@]}"
"$work/bench" read "$notes" "$results"
echo "$results"
