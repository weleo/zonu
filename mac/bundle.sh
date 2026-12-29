#!/bin/bash
# Builds Ding.app into build/. Needs Blood and Apple's Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."

app=build/Ding.app
art=build/art
rm -rf "$app" "$art"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$art/Ding.iconset"

blood build --release -o "$app/Contents/MacOS/ding"
blood run --release ding.artwork.main -- "$art"
for size in 16 32 128 256 512; do
  sips -z $size $size "$art/icon.png" --out "$art/Ding.iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$art/icon.png" --out "$art/Ding.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$art/Ding.iconset" -o "$app/Contents/Resources/Ding.icns"
cp mac/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "$app"
