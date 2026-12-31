#!/bin/bash
# Exercise NSAccessibility on a real window, with only the starter to-dos.
set -euo pipefail
out=
if [[ $# -gt 0 ]]; then out=$(cd "$1" && pwd); fi
cd "$(dirname "$0")/.."
if pgrep -f 'tools/[s]peed[.]sh( |$)' >/dev/null; then echo "Speed test in progress" >&2; exit 1; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export ZONU_HOME="$work/home" ZONU_NIGHTLY_HOME="$work/nightly"
mkdir "$work/source"
cp -R ./*.blood package.lock art core mac tools view "$work/source/"
cd "$work/source"
printf '\n#include "access_test.m"\n' >> mac/access.m
blood build --release -o "$work/probe"
if [[ -z "$out" ]]; then
    "$work/probe"
else
    for mode in light dark; do
        ZONU_HOME="$work/$mode" ZONU_NIGHTLY_HOME="$work/nightly-$mode" ZONU_RING_SHOT="$mode" "$work/probe"
        cp focus.png "$out/focus-star-$mode.png"
    done
fi
