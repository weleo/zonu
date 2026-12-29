#!/bin/bash
# Builds build/Ding.app for both kinds of Mac and packs it into build/Ding.dmg.
# Needs Blood and Apple's Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."

app=build/Ding.app
art=build/art
rm -rf "$app" "$art" build/Ding.dmg build/dmg
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$art"

blood build --release --target macos-arm64 -o build/ding-macos-arm64 & arm=$!
blood build --release --target macos-x64 -o build/ding-macos-x64 & intel=$!
blood run --release ding.artwork.main -- "$art" & drawing=$!
wait $arm; wait $intel; wait $drawing
lipo -create build/ding-macos-arm64 build/ding-macos-x64 -output "$app/Contents/MacOS/ding"

iconutil -c icns "$art/Ding.iconset" -o "$app/Contents/Resources/Ding.icns"
cp mac/Info.plist "$app/Contents/Info.plist"
# Signed for this machine only. Without an Apple Developer ID, macOS asks before the first start.
codesign --force --sign - "$app"
codesign --verify --strict "$app"

mkdir build/dmg
cp -R "$app" build/dmg/
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname Ding -srcfolder build/dmg -fs HFS+ -format UDZO build/Ding.dmg
rm -rf build/dmg
echo "$app"
echo "build/Ding.dmg"
