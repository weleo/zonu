#!/bin/bash
# Measures how fast Ding is and adds the result to docs/speed.json, which the website shows.
#   ./tools/speed.sh                   the last commit, built and packed as for people to download
#   ./tools/speed.sh --commit COMMIT   another one
#   ./tools/speed.sh --before COMMIT   also an older one, mixed with it, so that the two can be compared
#   ./tools/speed.sh --quick           a few minutes to see that it works. Its numbers go to build/speed and mean nothing
# Ding opens in front again and again for about half an hour per build. Plug the Mac in, quit Ding, start this and leave the Mac alone.
set -euo pipefail
cd "$(dirname "$0")/.."

how=full commit=HEAD before=
while [ $# -gt 0 ]; do
  case $1 in
    --quick) how=quick; export DING_SPEED_TRIAL=1 ;;
    --commit) commit=$2; shift ;;
    --before) before=$(git rev-parse --short "$2"); shift ;;
    *) sed -n '2,7s/^# *//p' "$0"; exit 64 ;;
  esac
  shift
done
commit=$(git rev-parse --short "$commit")

here=$PWD
work=$here/build/speed
mkdir -p "$work"
flags="-std=c23 -O2 -Wall -mmacosx-version-min=15.0 -arch arm64"
clang $flags -dynamiclib mac/speed_watch.m -o "$work/watch.dylib" -framework AppKit -framework Metal -framework QuartzCore & one=$!
clang $flags -fobjc-arc mac/speed_open.m -o "$work/open" -framework AppKit -framework IOKit -framework QuartzCore \
  -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo & two=$!
wait $one; wait $two

# Builds a commit from a clean copy and takes Ding out of its disk image, as people do, so that what is measured is what they get.
unpack() { # name, commit
  local from=$work/checkout-$2 to=$work/$1 at
  rm -rf "$from" "$to"; mkdir -p "$from" "$to"
  git archive "$2" | tar -x -C "$from"
  "$from/mac/bundle.sh" >&2
  mv "$from/build/Ding.dmg" "$to/"
  at=$(mktemp -d)
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$at" "$to/Ding.dmg"
  ditto "$at/Ding.app" "$to/Ding.app"
  hdiutil detach -quiet "$at"
  cmp "$from/build/Ding.app/Contents/MacOS/ding" "$to/Ding.app/Contents/MacOS/ding"
  echo "$1,$(sed -n 's/^ *version: "\(.*\)"$/\1/p' "$from/package.blood"),$2,$(git log -1 --format=%cs "$2"),$to/Ding.app,$to/Ding.dmg"
  rm -rf "$from"
}

now=$(unpack now "$commit")
was=()
[ -z "$before" ] || was=("$(unpack before "$before")")

seed=$(date +%s)
notes=$work/notes-$seed
results=$here/docs/speed.json
[ "$how" = full ] || { results=$work/quick/speed.json; rm -rf "$work/quick"; mkdir "$work/quick"; }
blood build --release ding.speed.main -o "$work/bench"
"$work/bench" run "$notes" "$seed" "$how" "$now" ${was[@]+"${was[@]}"}
"$work/bench" read "$notes" "$results"
echo "$results"
