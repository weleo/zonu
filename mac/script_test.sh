#!/bin/bash
# Tries mac/script.m on made-up Apple events and checks the dictionary. Sends nothing and starts no app.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
xmllint --noout --nonet --valid mac/Zonu.sdef
clang -std=c23 -fobjc-arc -Wall -Wno-four-char-constants -Wno-multichar -framework AppKit mac/script_test.m -o "$box/try"
"$box/try"
