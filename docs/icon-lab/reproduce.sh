#!/bin/bash
# Run from this checkout. Creates a new, disposable directory and leaves it for inspection.
set -euo pipefail
cd "$(dirname "$0")/../.."
lab=$PWD/docs/icon-lab
if pgrep -f '(^| )([^ ]*/)?tools/speed[.]sh( |$)' >/dev/null; then
    echo 'Wait until the speed run is over.' >&2
    exit 1
fi
mkdir -p build
work=$(mktemp -d "$PWD/build/icon-lab.XXXXXX")
echo "$work"
mkdir "$work"/{proto,home,night,art}
git archive 419feb28f3f9a9acf6ba9c43fd8fd62eec9b3647 | tar -xf - -C "$work/proto"
export ZONU_HOME="$work/home" ZONU_NIGHTLY_HOME="$work/night" BLOOD_JOBS=2
unset LAB_AX LAB_TOUR LAB_TIME
cd "$work/proto"
patch -s -p1 < "$lab/prototype.patch"
blood check
blood lint
blood test zonu.settings_view_tests
blood build --release --target macos-arm64 -o ../probe
blood run --release zonu.artwork.main -- ../red
blood run --release zonu.artwork.main -- ../blue nightly
cd "$work"
iconutil -c icns red/Zonu.iconset -o Red.icns
cp blue/Zonu.iconset/icon_256x256.png art/blue.png
clang -O2 -dynamiclib "$lab/visible.c" -framework CoreGraphics -framework CoreFoundation -o visible.dylib
clang -O2 -fobjc-arc "$lab/mac/inspect.m" -framework Cocoa -o inspect
bash "$lab/seal.sh"
./inspect
./inspect before
/usr/bin/python3 -u "$lab/run.py"
./inspect after
shasum -a 256 *-file.png *-alias.png *-process.png
ls -lab@ Empty
LAB_AX=1 LAB_TOUR=1 ./IconLab.app/Contents/MacOS/probe
codesign --verify --strict --deep IconLab.app
