#!/bin/bash
# Tries mac/bundle.sh on a copy, with stand-ins for the compiler and Apple's tools, so nothing is really built:
# ./mac/bundle_test.sh
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$box"' EXIT
fail() { echo "failed: $*" >&2; exit 1; }
# Ten seconds at most.
until_there() { for ((n = 0; n < 200; n++)); do [ -e "$1" ] && return; sleep 0.05; done; fail "$1 never came"; }

mkdir "$box/bin" "$box/tmp" "$box/repo"
cp -R mac core art package.blood LICENSE THIRD_PARTY_NOTICES.md "$box/repo/"
cat > "$box/bin/blood" <<'END'
#!/bin/bash
# RUN names the build. With a file $RUN.wait it stops before it reads the source, until $RUN.go is there.
if [ "$1 $2" = "build zonu.cli.main" ]; then
  while [ "$1" != -o ]; do shift; done
  { echo cli; grep '^pub const' core/build.blood; } > "$2"
elif [ "$1" = build ]; then
  echo $$ > "$BOX/$RUN.pid"; touch "$BOX/$RUN.started"
  if [ -e "$BOX/$RUN.wait" ]; then until [ -e "$BOX/$RUN.go" ]; do sleep 0.05; done; fi
  [ ! -e "$BOX/$RUN.breaks" ] || exit 7
  while [ "$1" != -o ]; do shift; done
  grep '^pub const' core/build.blood > "$2"; LC_ALL=C ls -A > "$BOX/$RUN.source"
else
  [ "$1 $2 $3 $4" = "run --release zonu.iconset.main --" ] || exit 1
  mkdir -p "$5/Zonu.iconset"; echo "$6" > "$5/Zonu.iconset/icon"; echo "$6" > "$5/Zonu.iconset/icon_512x512.png"; echo bell > "$5/Reminder.wav"
fi
END
cat > "$box/bin/iconutil" <<'END'
#!/bin/bash
cp "$3/icon" "$5"
END
cat > "$box/bin/hdiutil" <<'END'
#!/bin/bash
while [ "$1" != -srcfolder ]; do shift; done
if [ -n "${ZONU_NOTARY:-}" ]; then [ -f "$2/$TEST_NAME.app/ticket" ] || exit 1; fi
LC_ALL=C ls "$2" > "${!#}"
END
# Notes what it's called with, one call a line, and of each path only the end.
cat > "$box/bin/codesign" <<'END'
#!/bin/bash
for arg in "$@"; do case $arg in /*) arg=${arg##*/} ;; esac; printf '[%s]' "$arg"; done >> "$BOX/$RUN.codesign"
echo >> "$BOX/$RUN.codesign"
if [ "$1" = -dvv ]; then echo "TeamIdentifier=${TEST_TEAM:-ABC1234567}" >&2; fi
if [[ $* = *' -R '* && $RUN = wrong-id ]]; then exit 1; fi
END
cat > "$box/bin/swiftc" <<'END'
#!/bin/bash
[[ $* = *' -target arm64-apple-macos15.0 '* && $* != *TRIAL* ]] || exit 1
touch "${!#}"
END
cat > "$box/bin/strip" <<'END'
#!/bin/bash
[ -f "$2" ]
END
cat > "$box/bin/xcrun" <<'END'
#!/bin/bash
case "$1 $2" in
  'notarytool submit') [ -s "$3" ] || exit 1; printf '{"status":"%s"}\n' "${TEST_RESULT:-Accepted}" ;;
  'stapler staple') touch "$3/ticket" ;;
  'stapler validate') [ -f "$3/ticket" ] ;;
  *) exit 1 ;;
esac
END
chmod +x "$box/bin/"*
export BOX=$box PATH="$box/bin:$PATH" TMPDIR="$box/tmp"
unset ZONU_VERSION ZONU_COMMIT ZONU_BUILD ZONU_OUT ZONU_SIGN ZONU_RUNTIME ZONU_NOTARY TEST_TEAM TEST_RESULT
cd "$box/repo"
# What must be the same after every build: all files and what is in them.
sums() { find . -type f -not -path './out/*' -not -path './Zonu*' -exec shasum {} + | sort; }
before=$(sums)
unchanged() { [ "$(sums)" = "$before" ] || fail "$1: the source changed"; [ -z "$(ls -A "$TMPDIR")" ] || fail "$1: something was left in $TMPDIR"; }
key() { plutil -extract "$2" raw "$1/Contents/Info.plist"; }

# Two at once: the second starts while the first has not read its source yet, and both compile together.
touch "$box/one.wait" "$box/two.wait"
RUN=one ZONU_OUT=out/one ZONU_VERSION=0.2.0-nightly.20261230+abc1234 ZONU_COMMIT=abc1234def ZONU_BUILD=42 ./mac/bundle.sh nightly > "$box/one.log" & one=$!
until_there "$box/one.started"
RUN=two ZONU_OUT=out/two ./mac/bundle.sh stable > "$box/two.log" & two=$!
until_there "$box/two.started"
touch "$box/one.go"; wait $one; touch "$box/two.go"; wait $two
app="out/one/Zonu Nightly.app"
[ "$(grep -E '^pub const (CHANNEL|VERSION|COMMIT):' "$app/Contents/MacOS/zonu-nightly")" = 'pub const CHANNEL: zonu.Channel = .Nightly
pub const VERSION: str = "0.2.0-nightly.20261230+abc1234"
pub const COMMIT: str = "abc1234def"' ] || fail "the nightly was compiled as something else"
grep -q '= .Stable$' out/two/Zonu.app/Contents/MacOS/zonu || fail "Zonu was compiled as something else"
# The tool belongs to the same channel as its app, and is a program of its own rather than a link.
for tool in "$app/Contents/MacOS/zonu-nightly-cli:Nightly" out/two/Zonu.app/Contents/MacOS/zonu-cli:Stable; do
  [ "$(head -1 "${tool%:*}")" = cli ] && [ ! -L "${tool%:*}" ] && grep -q "= .${tool##*:}\$" "${tool%:*}" || fail "no tool in ${tool%:*}"
done
[ "$(LC_ALL=C ls -A "$app/Contents/MacOS" out/two/Zonu.app/Contents/MacOS | grep -c zonu)" = 4 ] || fail "something else beside the programs"
# The extension holds the same tool, which can be started, and a manifest without anything left to fill in.
for pair in "$app|Zonu-Nightly|zonu-nightly|0.2.0-nightly.20261230+abc1234" "out/two/Zonu.app|Zonu|zonu|$(key out/two/Zonu.app ZonuVersion)"; do
  IFS='|' read -r from file exe version <<< "$pair"
  rm -rf "$box/open"; mkdir "$box/open"
  unzip -q "$from/Contents/Resources/$file.mcpb" -d "$box/open"
  [ "$(cd "$box/open" && find . -type f | LC_ALL=C sort | tr '\n' ' ')" = "./icon.png ./manifest.json ./server/$exe-cli " ] || fail "something else in $file.mcpb"
  [ -x "$box/open/server/$exe-cli" ] && cmp -s "$box/open/server/$exe-cli" "$from/Contents/MacOS/$exe-cli" || fail "another tool in $file.mcpb"
  manifest() { plutil -extract "$1" raw "$box/open/manifest.json"; }
  [ "$(manifest name) $(manifest version) $(manifest server.entry_point) $(manifest server.mcp_config.command)" = "$exe $version server/$exe-cli \${__dirname}/server/$exe-cli" ] || fail "wrong manifest in $file.mcpb"
  ! grep -q ZONU_ "$box/open/manifest.json" || fail "a gap in the manifest of $file.mcpb"
done
scheme=CFBundleURLTypes.0.CFBundleURLSchemes.0
[ "$(key "$app" "$scheme") $(key out/two/Zonu.app "$scheme")" = "zonu-nightly zonu" ] || fail "wrong URL scheme"
[ "$(cat "$app/Contents/Resources/Zonu.icns") $(cat out/two/Zonu.app/Contents/Resources/Zonu.icns)" = "nightly stable" ] || fail "wrong icon"
for part in LICENSE THIRD_PARTY_NOTICES.md; do cmp -s $part "$app/Contents/Resources/$part" || fail "no $part in the app"; done
[ "$(key "$app" CFBundleIdentifier) $(key "$app" CFBundleShortVersionString) $(key "$app" CFBundleVersion) $(key "$app" ZonuVersion)" = \
  "nu.zo.app.nightly 0.2.0 42 0.2.0-nightly.20261230+abc1234" ] || fail "wrong Info.plist"
[ "$(key "$app" NSServices.0.NSPortName) $(key "$app" NSServices.0.NSMenuItem.default) $(key out/two/Zonu.app NSServices.0.NSPortName)" = \
  "nu.zo.app.nightly Add to Zonu Nightly nu.zo.app" ] || fail "wrong entry in the Services menu"
plutil -lint -s "$app/Contents/Resources/de.lproj/ServicesMenu.strings" && [ -f "$app/Contents/Resources/Reminder.wav" ] || fail "no German entry, or no bell"
[ "$(LC_ALL=C ls -A out/one) / $(LC_ALL=C ls -A out/two)" = "Zonu Nightly.app
Zonu-Nightly.dmg / Zonu.app
Zonu.dmg" ] || fail "something else in ZONU_OUT"
[ "$(cat out/two/Zonu.dmg)" = "Applications
Zonu.app" ] || fail "wrong image"
[ "$(cat "$box/two.log")" = "out/two/Zonu.app
out/two/Zonu.dmg" ] || fail "it doesn't say where they are"
unchanged "two at once"

# Signed for this Mac only, unless somebody asks for more.
signed() { # RUN WANTED
  [ "$(cat "$box/$1.codesign")" = "$2" ] || fail "$1 was signed with: $(cat "$box/$1.codesign")"
}
signed two '[--force][--sign][-][--identifier][nu.zo.app.cli][zonu-cli]
[--force][--sign][-][Zonu.app]
[--verify][--strict][Zonu.app]'
RUN=hard ZONU_OUT=out/hard ZONU_RUNTIME=1 ./mac/bundle.sh stable > /dev/null
signed hard '[--force][--sign][-][--options][runtime][--identifier][nu.zo.app.cli][zonu-cli]
[--force][--sign][-][--options][runtime][Zonu.app]
[--verify][--strict][Zonu.app]'
RUN=apple ZONU_OUT=out/apple ZONU_VERSION=0.2.0 ZONU_SIGN="Developer ID Application: NAME (TEAM)" ./mac/bundle.sh nightly > /dev/null
signed apple '[--force][--sign][Developer ID Application: NAME (TEAM)][--options][runtime][--timestamp][--identifier][nu.zo.app.nightly.cli][zonu-nightly-cli]
[--force][--sign][Developer ID Application: NAME (TEAM)][--options][runtime][--timestamp][Zonu Nightly.app]
[--verify][--strict][Zonu Nightly.app]
[--force][--timestamp][--sign][Developer ID Application: NAME (TEAM)][Zonu-Nightly.dmg]'
! RUN=odd ZONU_OUT=out/odd ZONU_RUNTIME=yes ./mac/bundle.sh stable > /dev/null 2>&1 || fail "it takes ZONU_RUNTIME=yes"
[ ! -e out/odd ] || fail "ZONU_RUNTIME=yes left results"
unchanged "signing"

# What isn't committed goes along, what doesn't belong there doesn't. The output may be the repository itself.
mkdir site .git Zonu.app; touch new.blood site/page .git/config Zonu.dmg; before=$(sums)
RUN=here ZONU_OUT=. ./mac/bundle.sh nightly > /dev/null
[ -d "Zonu Nightly.app" ] && [ -f Zonu-Nightly.dmg ] || fail "no result in the repository"
[ "$(tr '\n' ' ' < "$box/here.source")" = "LICENSE THIRD_PARTY_NOTICES.md art core mac new.blood out package.blood " ] || fail "copied: $(cat "$box/here.source")"
[ -d Zonu.app ] && [ -f Zonu.dmg ] || fail "a nightly took Zonu's results away"
unchanged "ZONU_OUT=."

# A build that breaks leaves the results of the one before.
touch "$box/broken.breaks"; code=0
RUN=broken ZONU_OUT=out/two ./mac/bundle.sh stable > /dev/null || code=$?
[ $code = 7 ] && [ -f out/two/Zonu.dmg ] && [ -d out/two/Zonu.app ] || fail "a broken build ended with $code"
unchanged "a broken build"

# Ctrl-C and TERM, in the middle of compiling. A script's background jobs ignore INT unless they are told not to.
for signal in INT:130 TERM:143; do
  run=cut-${signal%:*}; touch "$box/$run.wait"; code=0
  RUN=$run ZONU_OUT=out/cut perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV' ./mac/bundle.sh stable > /dev/null & cut=$!
  until_there "$box/$run.started"
  kill "-${signal%:*}" $cut; wait $cut || code=$?
  [ $code = "${signal#*:}" ] || fail "$run ended with $code"
  ! kill -0 "$(cat "$box/$run.pid")" 2>/dev/null || fail "$run left the compiler running"
  [ ! -e out/cut ] || fail "$run left results"
  unchanged "$run"
done

# Public pin fixtures are random strings. This never signs a feed or touches the keychain.
no_update() {
  [ ! -e "$1/Contents/Frameworks" ] || fail "an updater was bundled in $1"
  ! key "$1" ZonuUpdateKey > /dev/null 2>&1 || fail "a key was bundled in $1"
  grep -qx 'pub const UPDATE_KEY: str = ""' "$1/Contents/MacOS/$2" || fail "the updater was enabled in $1"
}
no_update "out/apple/Zonu Nightly.app" zonu-nightly
export ZONU_VERSION=0.3.0 ZONU_BUILD=417 ZONU_OUT=out/check
RUN=manual ZONU_RUNTIME=1 ./mac/bundle.sh > /dev/null
no_update out/check/Zonu.app zonu
export ZONU_SIGN="Developer ID Application: NAME (TEAM)"
refuse() { ! RUN="$1" ./mac/bundle.sh > /dev/null 2>&1 || fail "accepted $1"; no_update out/check/Zonu.app zonu; }
refuse missing-keys
mkdir -p releases/updates
pins=releases/updates
for channel in stable nightly; do
  { head -c 32 /dev/urandom | base64; head -c 32 /dev/urandom | base64; } > "$pins/$channel.keys"
done
cp "$pins/stable.keys" "$box/pins"
cp "$pins/nightly.keys" "$pins/stable.keys"; refuse shared-keys
sed '1s/=$//' "$box/pins" > "$pins/stable.keys"; refuse bad-key
cp "$box/pins" "$pins/stable.keys"
ZONU_BUILD=2147483648 refuse huge-build
TEST_TEAM=bad refuse no-team
refuse wrong-id
export ZONU_NOTARY=profile
TEST_RESULT=Rejected refuse refused-by-apple
for channel in stable nightly; do
  if [ "$channel" = stable ]; then name=Zonu; exe=zonu; else name="Zonu Nightly"; exe=zonu-nightly; fi
  RUN=$channel TEST_NAME="$name" ./mac/bundle.sh "$channel" > /dev/null
  app="$ZONU_OUT/$name.app"
  [ -f "$app/Contents/Frameworks/libzonu-update-417.dylib" ] || fail "no build-specific library"
  [ "$(key "$app" ZonuUpdateTeam)" = ABC1234567 ] || fail "wrong team"
  [ "$(key "$app" ZonuUpdateKey)" = "$(sed -n 1p "$pins/$channel.keys")" ] || fail "wrong public key"
  [ "$(key "$app" ZonuRecoveryKey)" = "$(sed -n 2p "$pins/$channel.keys")" ] || fail "wrong recovery key"
  [ "$(key "$app" ZonuBuildTime)" -gt 0 ] || fail "missing build time"
  grep -qxF "pub const BUILT: i64 = $(key "$app" ZonuBuildTime)" "$app/Contents/MacOS/$exe" || fail "different time in app"
  grep -qxF "pub const UPDATE_KEY: str = \"$(key "$app" ZonuUpdateKey)\"" "$app/Contents/MacOS/$exe" || fail "different key in app"
  [[ $(head -1 "$box/$channel.codesign") = *'[--options][runtime][--timestamp][libzonu-update-417.dylib]' ]] || fail "library wasn't signed first"
  [ "$(grep -nF "[$exe-cli]" "$box/$channel.codesign" | cut -d: -f1 | head -1)" -lt "$(grep -nF "[$name.app]" "$box/$channel.codesign" | cut -d: -f1 | head -1)" ] || fail "the tool wasn't signed before the app"
done
echo "ok: mac/bundle.sh"
