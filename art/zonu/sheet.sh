#!/bin/bash
# Draws Zonu's icons, the sheet with their real sizes, the wordmark and the link preview into build/zonu.
# ./art/zonu/sheet.sh WINDOW, where WINDOW is a picture of the app over Night lake. Without one there is no link preview.
# Needs Google Chrome.
set -euo pipefail
window=${1:-}
[ -z "$window" ] || window=$(cd "$(dirname "$window")" && pwd)/$(basename "$window")
cd "$(dirname "$0")/../.."
out=$PWD/build/zonu
mkdir -p "$out/icons"
blood run zonu.mark_sheet.main -- "$out/icons"
shoot() { # name, width, height, what follows the # of the address
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --hide-scrollbars --force-device-scale-factor=1 \
    --window-size="$2,$3" --allow-file-access-from-files --screenshot="$out/$1.png" "file://$PWD/art/zonu/$1.html#$4" 2> /dev/null
}
shoot sheet 1600 2396 "$out/icons"
shoot wordmark 1600 900 "$out/icons"
[ -z "$window" ] || shoot preview 1200 630 "$out/icons,$window"
ls "$out"/*.png
