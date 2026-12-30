#!/bin/bash
set -euo pipefail
id=local.zonu.iconlab.$(uuidgen)
for n in 1 2; do
  dest=IconLab.app
  if [ "$n" = 2 ]; then dest=ready-2; fi
  test ! -e "$dest"
  mkdir -p "$dest/Contents/"{MacOS,Resources}
  cp probe "$dest/Contents/MacOS/probe"
  cp Red.icns "$dest/Contents/Resources/Zonu.icns"
  cp art/blue.png "$dest/Contents/Resources/blue.png"
  plist="$dest/Contents/Info.plist"
  cp proto/mac/Info.plist "$plist"
  plutil -replace CFBundleIdentifier -string "$id" "$plist"
  plutil -replace CFBundleName -string IconLab "$plist"
  plutil -replace CFBundleDisplayName -string IconLab "$plist"
  plutil -replace CFBundleExecutable -string probe "$plist"
  plutil -replace CFBundleVersion -string "$n" "$plist"
  codesign -fs - --options runtime "$dest"
  codesign --verify --strict --deep "$dest"
done
