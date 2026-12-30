#!/bin/bash
# Builds build/Ding.app for Macs with Apple silicon and packs it into build/Ding.dmg.
# `./mac/bundle.sh nightly` makes "Ding Nightly.app" and Ding-Nightly.dmg, an app of its own that runs beside it.
# Needs Blood and Apple's Command Line Tools. A release also sets some of these:
#   DING_VERSION  in full, like 0.2.0-nightly.20261230+abc1234. Otherwise that of package.blood
#   DING_COMMIT   what it is built from. Without it the app calls itself a local build
#   DING_BUILD    the bundle's CFBundleVersion, otherwise 1
#   DING_OUT      the folder for the app and the image, seen from the top of the repository, otherwise build
set -euo pipefail
cd "$(dirname "$0")/.."

channel=${1:-stable}
case $channel in
  stable) name="Ding" id=local.ding.app exe=ding image=Ding.dmg constant=Stable ;;
  nightly) name="Ding Nightly" id=local.ding.app.nightly exe=ding-nightly image=Ding-Nightly.dmg constant=Nightly ;;
  *) echo "usage: ./mac/bundle.sh [stable|nightly]" >&2; exit 2 ;;
esac
version=${DING_VERSION:-$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)}
commit=${DING_COMMIT:-}
number=${DING_BUILD:-1}
out=${DING_OUT:-build}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$ ]] || { echo "DING_VERSION isn't a version: $version" >&2; exit 2; }
[[ $commit =~ ^[0-9a-f]*$ ]] || { echo "DING_COMMIT isn't a commit: $commit" >&2; exit 2; }
[[ $number =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || { echo "DING_BUILD isn't a build number: $number" >&2; exit 2; }

# Works in a copy of the source as it lies here, also what isn't committed. So two builds at once don't meet, and
# nothing in this folder changes but the two results.
work=$(mktemp -d)
staged=
# The compiler has to be gone before its folder is.
clean() { trap - EXIT; kill $(jobs -p) 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$work" ${staged:+"$staged"}; }
trap clean EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
mkdir "$work/source" "$work/art" "$work/image"
for item in * .[!.]*; do
  case $item in .git | .blood | build | site | Ding*.app | Ding*.dmg | .bundle.*) ;; *) if [ -e "$item" ]; then cp -R "$item" "$work/source/"; fi ;; esac
done

# The app is told what it is by three lines of its source.
source="$work/source/core/build.blood"
lines="pub const CHANNEL: ding.Channel = .$constant
pub const VERSION: str = \"$version\"
pub const COMMIT: str = \"$commit\""
while IFS= read -r line; do sed -i '' "s/^${line%%=*}=.*/$line/" "$source"; done <<< "$lines"
# A nightly that takes itself for Ding would open the real to-dos.
[ "$(grep -cxF "$lines" "$source")" = 3 ] || { echo "core/build.blood doesn't have its three lines" >&2; exit 1; }

(cd "$work/source" && exec blood build --release --target macos-arm64 -o "$work/$exe") & building=$!
(cd "$work/source" && exec blood run --release ding.artwork.main -- "$work/art" "$channel") & drawing=$!
wait $building; wait $drawing

app="$work/image/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$work/$exe" "$app/Contents/MacOS/$exe"
# Their licences ask for it, with every copy.
cp "$work/source/LICENSE" "$work/source/THIRD_PARTY_NOTICES.md" "$app/Contents/Resources/"
iconutil -c icns "$work/art/Ding.iconset" -o "$app/Contents/Resources/Ding.icns"
plist="$app/Contents/Info.plist"
cp "$work/source/mac/Info.plist" "$plist"
set_key() { plutil -replace "$1" -string "$2" "$plist"; }
set_key CFBundleIdentifier "$id"
set_key CFBundleName "$name"
set_key CFBundleDisplayName "$name"
set_key CFBundleExecutable "$exe"
# Apple allows three numbers and nothing else.
set_key CFBundleShortVersionString "${version%%[-+]*}"
set_key CFBundleVersion "$number"
set_key DingChannel "$channel"
set_key DingVersion "$version"
set_key DingCommit "$commit"
# Signed for this machine only. Without an Apple Developer ID, macOS asks before the first start.
codesign --force --sign - "$app"
codesign --verify --strict "$app"

ln -s /Applications "$work/image/Applications"
hdiutil create -quiet -volname "$name" -srcfolder "$work/image" -fs HFS+ -format UDZO "$work/$image"

# Both are ready beside the old ones before those go.
mkdir -p "$out"
staged=$(mktemp -d "$out/.bundle.XXXXXX")
cp -R "$app" "$work/$image" "$staged/"
# From here on Ctrl-C would leave neither the old ones nor the new.
trap '' INT TERM HUP
rm -rf "$out/$name.app" "$out/$image"
mv "$staged/$name.app" "$staged/$image" "$out/"
echo "$out/$name.app"
echo "$out/$image"
