#!/bin/bash
# Private pasteboards and local descriptors only.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
clang -std=c23 -fobjc-arc -Wall -framework AppKit -framework Carbon mac/drag_test.m -o "$box/try"
clang -std=c23 -fobjc-arc -Wall -framework AppKit -framework Carbon mac/drop_test.m mac/drag.m mac/board.m -o "$box/drop"
"$box/drop"
"$box/try"
# A secondary viewer could still be chosen to open a document if no better handler is installed.
test "$(plutil -extract CFBundleDocumentTypes.0.LSHandlerRank raw mac/Info.plist)" = None
