#!/bin/bash
# Tries mac/menu.m on a made-up menu bar: which menus it finds, where it puts items and what it calls them. Opens no window.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
clang -fobjc-arc -Wall -framework AppKit -framework Carbon mac/menu.m mac/menu_test.m -o "$box/try"
"$box/try"
