#!/bin/bash
# Builds Ding's part of the phone app: `phone/build.sh ios-arm64` for an iPhone, `ios-sim-arm64` for the simulator,
# `maccatalyst-arm64` to try the phone app as a window on the Mac. Xcode runs this by itself.
# `phone/build.sh check` checks, lints and tests it without Xcode.
#
# Everything is made in build/phone, so the Mac app never sees the newer Blood or the phone's code.
set -euo pipefail
cd "$(dirname "$0")/.."

version=0.0.28
# Xcode's own settings would lead Blood's compiler to the wrong SDK, and its PATH doesn't know Blood.
if [ -z "${DING_CLEAN:-}" ]; then
    exec env -i DING_CLEAN=1 HOME="$HOME" TMPDIR="${TMPDIR:-/tmp}" ${DEVELOPER_DIR:+DEVELOPER_DIR="$DEVELOPER_DIR"} \
        ${PLATFORM_NAME:+BLOOD_IOS_SDK="$SDKROOT" BLOOD_IOS_SIMULATOR_SDK="$SDKROOT"} \
        PATH="$HOME/.blood/toolchains/v$version:$HOME/.blood/bin:$HOME/.local/share/mise/shims:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
        BLOOD_TOOLCHAIN_AUTO=1 "$PWD/phone/build.sh" "$@"
fi
command -v blood >/dev/null || { echo "error: Blood isn't installed, see https://blood-lang.org"; exit 1; }

out=$PWD/build/phone
src=$out/src
mkdir -p "$src"
# Ding's shared code without its tests, which run on the Mac, and without Quick Add, which only a Mac has. And the phone's own.
rsync -a --delete --delete-excluded --exclude '*_tests.blood' --exclude .blood --exclude package.blood --exclude package.lock --exclude /view/quick.blood core view art "$src/"
rsync -a --delete --delete-excluded --exclude package.blood --include '*.blood' --include no_host.c --exclude '*' phone/ "$src/phone/"
cp phone/package.blood phone/package.lock "$src/"
cd "$src"

if [ "${1:-}" = check ]; then
    blood check
    blood lint
    blood test
    exit
fi

target=${1:?which target? ios-arm64, ios-sim-arm64, maccatalyst-arm64 or check}
blood build ding.phone --release --emit staticlib --emit-header "$out/BloodApp.h" --target "$target" -o "$out/libding.a"
# Blood's own iPhone host and renderer, which phone/host.m and phone/metal.m include.
ui=$(blood pkg info ui | sed -n 's/^ *cached: //p')
[ -d "$ui/ui" ] || [ -d "$ui/ios" ] || { echo "error: can't find the sources of Blood's ui package"; exit 1; }
# Without the Blood in it, which `blood check` for the Mac app would come across.
rsync -aL --delete --chmod=u+w --exclude '*.blood' --prune-empty-dirs "$ui/" "$out/ui/"
