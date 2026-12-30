#!/bin/bash
# Draws art/preview.html as site/img/preview.jpg, the picture that a link to the website shows. Needs Google Chrome.
set -euo pipefail
cd "$(dirname "$0")/.."
png=$(mktemp -d)/preview.png
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --hide-scrollbars --force-device-scale-factor=1 \
  --window-size=1200,630 --allow-file-access-from-files --screenshot="$png" "file://$PWD/art/preview.html" 2> /dev/null
sips -s format jpeg -s formatOptions 85 "$png" --out site/img/preview.jpg > /dev/null
rm -r "$(dirname "$png")"
sips -g pixelWidth -g pixelHeight site/img/preview.jpg
