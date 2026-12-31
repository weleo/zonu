#!/bin/bash
# Private pasteboards and local descriptors only.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
clang -std=c23 -fobjc-arc -Wall -framework AppKit -framework Carbon mac/drag_test.m -o "$box/try"
"$box/try"
