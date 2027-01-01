#!/bin/bash
# Builds build/Zonu.app for Macs with Apple silicon and packs it into build/Zonu.dmg.
# `./mac/bundle.sh nightly` makes "Zonu Nightly.app" and Zonu-Nightly.dmg, an app of its own that runs beside it.
# Needs Blood and Apple's Command Line Tools. A release also sets some of these:
#   ZONU_VERSION  in full, like 0.2.0-nightly.20261230+abc1234. Otherwise that of package.blood
#   ZONU_COMMIT   what it is built from. Without it the app calls itself a local build
#   ZONU_BUILD    the bundle's CFBundleVersion, otherwise 1
#   ZONU_OUT      the folder for the app and the image, seen from the top of the repository, otherwise build
#   ZONU_SIGN     whose signature, like "Developer ID Application: NAME (TEAM)". Otherwise it's signed for this Mac only
#   ZONU_NOTARY   notarytool profile for the app inside the image. release.sh submits the image separately
#   ZONU_RUNTIME  1 turns on Apple's hardened runtime without a certificate, to try it. With ZONU_SIGN it is always on
set -euo pipefail
cd "$(dirname "$0")/.."

channel=${1:-stable}
case $channel in
  stable) name="Zonu" id=nu.zo.app exe=zonu image=Zonu.dmg constant=Stable ;;
  nightly) name="Zonu Nightly" id=nu.zo.app.nightly exe=zonu-nightly image=Zonu-Nightly.dmg constant=Nightly ;;
  *) echo "usage: ./mac/bundle.sh [stable|nightly]" >&2; exit 2 ;;
esac
version=${ZONU_VERSION:-$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)}
commit=${ZONU_COMMIT:-}
number=${ZONU_BUILD:-1}
out=${ZONU_OUT:-build}
identity=${ZONU_SIGN:--}
hard=${ZONU_RUNTIME:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$ ]] || { echo "ZONU_VERSION isn't a version: $version" >&2; exit 2; }
[[ $commit =~ ^[0-9a-f]*$ ]] || { echo "ZONU_COMMIT isn't a commit: $commit" >&2; exit 2; }
[[ $number =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || { echo "ZONU_BUILD isn't a build number: $number" >&2; exit 2; }
[[ $hard =~ ^1?$ ]] || { echo "ZONU_RUNTIME is 1 or nothing, not $hard" >&2; exit 2; }
if [ -n "${ZONU_NOTARY:-}" ] && [ "$identity" = - ]; then echo "ZONU_NOTARY needs ZONU_SIGN." >&2; exit 2; fi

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
  case $item in .git | .blood | build | site | Zonu*.app | Zonu*.dmg | .bundle.*) ;; *) if [ -e "$item" ]; then cp -R "$item" "$work/source/"; fi ;; esac
done

# Sign from the inside out. The library has its build in its name so an old process can't load a newer interface.
seal=(--force --sign "$identity")
[ "$identity" = - ] || hard=1
[ -z "$hard" ] || seal+=(--options runtime)
[ "$identity" = - ] || seal+=(--timestamp)
updates=
key='' recovery='' team='' built=0 build=0
# The first update-capable version is 0.3.0, including its nightlies.
if [ "$identity" != - ] && [[ ! $version =~ ^0+\.0*[012]\. ]]; then
  updates=1
  [[ $number =~ ^[1-9][0-9]{0,9}$ ]] && [ "$number" -le 2147483647 ] || { echo "Updates need a positive 31-bit build number." >&2; exit 2; }
  build=$number
  built=$(date +%s)
  # Two distinct Ed25519 public keys per channel, one of them for recovery. Only this channel's pair goes in.
  pins="$work/source/releases/updates"
  for which in stable nightly; do
    file="$pins/$which.keys"
    [ -f "$file" ] && [ ! -L "$file" ] || { echo "Missing releases/updates/$which.keys." >&2; exit 1; }
    first=$(sed -n 1p "$file")
    second=$(sed -n 2p "$file")
    printf '%s\n%s\n' "$first" "$second" | cmp -s - "$file" || { echo "Expected two lines in $which.keys." >&2; exit 1; }
    for pin in "$first" "$second"; do
      [[ $pin =~ ^[A-Za-z0-9+/]{43}=$ ]] && [ "$(printf %s "$pin" | base64 -D | base64)" = "$pin" ] ||
        { echo "Expected a Base64 public key in $which.keys." >&2; exit 1; }
    done
    if [ "$which" = "$channel" ]; then key=$first; recovery=$second; fi
  done
  [ "$(LC_ALL=C sort -u "$pins/stable.keys" "$pins/nightly.keys" | wc -l)" -eq 4 ] || { echo "A key is used twice." >&2; exit 1; }

  lib=libzonu-update-$number.dylib
  swiftc -O -wmo -parse-as-library -emit-library -target arm64-apple-macos15.0 -module-name ZonuUpdate \
    -Xlinker -install_name -Xlinker "@rpath/$lib" -Xlinker -dead_strip "$work/source/mac/update.swift" -o "$work/$lib"
  strip -x "$work/$lib"
  codesign "${seal[@]}" "$work/$lib"
  # Verify the Developer ID before trusting the team written into the app.
  developer='anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists'
  codesign --verify --strict -R "=$developer" "$work/$lib"
  team=$(codesign -dvv "$work/$lib" 2>&1 | sed -n 's/^TeamIdentifier=//p')
  [[ $team =~ ^[A-Z0-9]{10}$ ]] || { echo "No Developer ID team on the update library." >&2; exit 1; }
  # Stamp the updater with that team's identity.
fi

# Always clear all five updater values when building without it.
source="$work/source/core/build.blood"
lines="pub const CHANNEL: zonu.Channel = .$constant
pub const VERSION: str = \"$version\"
pub const COMMIT: str = \"$commit\"
pub const BUILD: u64 = $build
pub const BUILT: i64 = $built
pub const UPDATE_KEY: str = \"$key\"
pub const RECOVERY_KEY: str = \"$recovery\"
pub const UPDATE_TEAM: str = \"$team\""
while IFS= read -r line; do
  sed -i '' "s|^${line%%=*}=.*|$line|" "$source"
  # A nightly that takes itself for Zonu would open the real to-dos.
  [ "$(grep -cxF "$line" "$source")" = 1 ] || { echo "Missing or repeated ${line%%:*} in core/build.blood." >&2; exit 1; }
done <<< "$lines"

(cd "$work/source" && exec blood build --release --target macos-arm64 -o "$work/$exe") & building=$!
(cd "$work/source" && exec blood build zonu.cli.main --release --target macos-arm64 -o "$work/$exe-cli") & tooling=$!
(cd "$work/source" && exec blood run --release zonu.iconset.main -- "$work/art" "$channel") & drawing=$!
wait $building; wait $tooling; wait $drawing

app="$work/image/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$work/$exe" "$app/Contents/MacOS/$exe"
# What assistants and the terminal use to talk to the app (docs/assistant.md).
cp "$work/$exe-cli" "$app/Contents/MacOS/"
cp "$work/source/mac/Zonu.sdef" "$app/Contents/Resources/"
# Their licences ask for it, with every copy.
cp "$work/source/LICENSE" "$work/source/THIRD_PARTY_NOTICES.md" "$app/Contents/Resources/"
iconutil -c icns "$work/art/Zonu.iconset" -o "$app/Contents/Resources/Zonu.icns"
plist="$app/Contents/Info.plist"
cp "$work/source/mac/Info.plist" "$plist"
set_key() { plutil -replace "$1" -string "$2" "$plist"; }
plutil -replace NSAppleScriptEnabled -bool YES "$plist"
set_key OSAScriptingDefinition Zonu.sdef
set_key CFBundleIdentifier "$id"
set_key CFBundleName "$name"
set_key CFBundleDisplayName "$name"
set_key CFBundleExecutable "$exe"
# Links and Services must reach the right app even with both installed.
set_key CFBundleURLTypes.0.CFBundleURLName "$id"
set_key CFBundleURLTypes.0.CFBundleURLSchemes.0 "$exe"
# Apple allows three numbers and nothing else.
set_key CFBundleShortVersionString "${version%%[-+]*}"
set_key CFBundleVersion "$number"
set_key ZonuChannel "$channel"
set_key ZonuVersion "$version"
set_key ZonuCommit "$commit"
# Each app has its own entry in the Services menu, in both languages, and only hears what is meant for it.
set_key NSServices.0.NSPortName "$id"
set_key NSServices.0.NSMenuItem.default "Add to $name"
mkdir "$app/Contents/Resources/de.lproj"
printf '"Add to %s" = "Zu %s hinzufügen";\n' "$name" "$name" > "$app/Contents/Resources/de.lproj/ServicesMenu.strings"
set_key NSAppleEventsUsageDescription "$name asks for a link to what you have open when you call Quick Add with a link, and shows a day in Calendar when you click an event."
set_key NSCalendarsFullAccessUsageDescription "$name shows the events of the calendars you choose above your to-dos. It never changes your calendars."
set_key NSRemindersFullAccessUsageDescription "$name shows a list of Reminders in the Inbox, or copies your reminders, when you ask for it. It never changes or deletes anything there."
{
  printf 'NSAppleEventsUsageDescription = "%s fragt nach einem Link zu dem, was du offen hast, wenn du die Schnelleingabe mit Link aufrufst, und zeigt einen Tag in Kalender, wenn du auf ein Ereignis klickst.";\n' "$name"
  printf 'NSCalendarsFullAccessUsageDescription = "%s zeigt die Ereignisse der Kalender, die du auswählst, über deinen To-dos. An deinen Kalendern ändert sich nie etwas.";\n' "$name"
  printf 'NSRemindersFullAccessUsageDescription = "%s zeigt eine Liste aus Erinnerungen im Eingang oder kopiert deine Erinnerungen, wenn du es möchtest. Dort wird nie etwas geändert oder gelöscht.";\n' "$name"
} > "$app/Contents/Resources/de.lproj/InfoPlist.strings"
cat "$work/source/mac/InfoPlist-de.strings" >> "$app/Contents/Resources/de.lproj/InfoPlist.strings"
# macOS rings with it when a reminder comes while Zonu isn't running.
cp "$work/art/Reminder.wav" "$app/Contents/Resources/"
if [ -n "$updates" ]; then
  mkdir "$app/Contents/Frameworks"
  mv "$work/$lib" "$app/Contents/Frameworks/"
  set_key ZonuUpdateKey "$key"
  set_key ZonuRecoveryKey "$recovery"
  set_key ZonuUpdateTeam "$team"
  set_key ZonuBuildTime "$built"
fi
codesign "${seal[@]}" --identifier "$id.cli" "$app/Contents/MacOS/$exe-cli"
# An extension for Claude Desktop: a zip with the same signed tool, so it finds the to-dos wherever the app lies.
bundle="$work/extension"
mkdir -p "$bundle/server"
cp "$app/Contents/MacOS/$exe-cli" "$bundle/server/"
chmod 755 "$bundle/server/$exe-cli"
cp "$work/art/Zonu.iconset/icon_512x512.png" "$bundle/icon.png"
sed -e "s/ZONU_NAME/$name/g" -e "s/ZONU_EXE/$exe/g" -e "s/ZONU_VERSION/$version/g" "$work/source/mac/extension.json" > "$bundle/manifest.json"
(cd "$bundle" && zip -q -X -r "$app/Contents/Resources/${name// /-}.mcpb" manifest.json icon.png server)
codesign "${seal[@]}" "$app"
codesign --verify --strict "$app"
if [ -n "$updates" ]; then
  codesign --verify --strict --deep -R "=$developer and certificate leaf[subject.OU] = \"$team\" and identifier \"$id\"" "$app"
  # The update comes without a disk image. Put Apple's ticket on the app before either copy is made.
  if [ -n "${ZONU_NOTARY:-}" ]; then
    ditto -c -k --keepParent "$app" "$work/app.zip"
    xcrun notarytool submit "$work/app.zip" --keychain-profile "$ZONU_NOTARY" --wait --output-format json > "$work/notary.json"
    [ "$(plutil -extract status raw "$work/notary.json")" = Accepted ] || { echo "Apple didn't accept the app." >&2; exit 1; }
    xcrun stapler staple "$app"
    xcrun stapler validate "$app"
  fi
fi

ln -s /Applications "$work/image/Applications"
hdiutil create -quiet -volname "$name" -srcfolder "$work/image" -fs HFS+ -format UDZO "$work/$image"
[ "$identity" = - ] || codesign --force --timestamp --sign "$identity" "$work/$image"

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
