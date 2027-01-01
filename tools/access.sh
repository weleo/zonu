#!/bin/bash
# Exercise NSAccessibility on a real window, with only the starter to-dos.
set -euo pipefail
out=
if [[ $# -gt 0 ]]; then out=$(cd "$1" && pwd); fi
cd "$(dirname "$0")/.."
if pgrep -f 'tools/[s]peed[.]sh( |$)' >/dev/null; then echo "Speed test in progress" >&2; exit 1; fi
work=$(mktemp -d)
# The probe takes away the right to write for a moment.
trap 'chmod -R u+w "$work"; rm -rf "$work"' EXIT
export ZONU_HOME="$work/home" ZONU_NIGHTLY_HOME="$work/nightly"
mkdir "$work/source"
cp -R ./*.blood package.lock art core mac sync tools view "$work/source/"
cd "$work/source"
printf '\n#include "access_test.m"\n' >> mac/access.m
blood build --release -o "$work/probe"
# No global shortcut: they would be taken from the person at this Mac while the probe runs.
keys='{"classic":false,"changes":[{"id":"quick","classic":false,"chord":{"key":"","mods":0}},{"id":"capture","classic":false,"chord":{"key":"","mods":0}}]}'
# The last line comes from the end of the process, after the last save.
probe() { mkdir -p "$ZONU_HOME" "$ZONU_NIGHTLY_HOME"; printf '%s' "$keys" | tee "$ZONU_HOME/shortcuts.json" > "$ZONU_NIGHTLY_HOME/shortcuts.json"; "$work/probe" 2>&1 | tee "$work/log" >&2 && grep -q "^Quit checks passed" "$work/log"; }
if [[ -z "$out" ]]; then
    probe
else
    for mode in light dark; do
        ZONU_HOME="$work/$mode" ZONU_NIGHTLY_HOME="$work/nightly-$mode" ZONU_RING_SHOT="$mode" probe
        cp focus.png "$out/focus-star-$mode.png"
    done
fi
