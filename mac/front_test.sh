#!/bin/bash
# Tries mac/front.m: which questions go to which app, and what becomes of slow, wrong and late answers. Asks no other app.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
clang -std=c23 -fobjc-arc -Wall -Wno-four-char-constants -Wno-multichar -framework AppKit -framework Carbon -framework ApplicationServices mac/front_test.m -o "$box/try"
"$box/try"
