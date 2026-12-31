#!/bin/bash
# Tries out the parts of the speed test that aren't written in Blood: ./tools/speed_test.sh
# Everything is made up. No Zonu is built or opened, nothing is timed, and nothing goes over the network. Takes a few seconds.
set -euo pipefail
cd "$(dirname "$0")/.."
. tools/speed_shared.sh

top=$(mktemp -d)
trap 'rm -rf "$top"' EXIT
fail() { echo "NOT: $1" >&2; exit 1; }

# ---- What decides during a launch

# The listener knows the main window by the name of the app.
plutil -create xml1 "$top/try.plist"; plutil -insert CFBundleName -string Try "$top/try.plist"
clang -std=c23 -O2 -Wall -mmacosx-version-min=15.0 -arch arm64 mac/speed_try.m -o "$top/try" -Wl,-sectcreate,__TEXT,__info_plist,"$top/try.plist" -framework AppKit -framework Metal -framework QuartzCore & listener=$!
helpers "$top"
wait $listener
"$top/try" > /dev/null || fail "the listener types only into the made-up to-dos, and knows the main window and its wallpaper"
"$top/open" try > /dev/null || fail "the eye decides as it should"

# ---- Building beside a release

# A stand-in for mac/bundle.sh that listens to the same variables, and to one that nobody has thought of yet.
mkdir -p "$top/source/mac" "$top/elsewhere"
echo mine > "$top/elsewhere/Zonu.dmg"
cat > "$top/source/mac/bundle.sh" <<'END'
#!/bin/bash
cd "$(dirname "$0")/.."
out=${ZONU_OUT:-build}; mkdir -p "$out"
echo "version ${ZONU_VERSION:-} commit ${ZONU_COMMIT:-} build ${ZONU_BUILD:-} sign ${ZONU_SIGN:-} hard ${ZONU_RUNTIME:-} new ${ZONU_LATER:-}" > "$out/Zonu.dmg"
END
chmod +x "$top/source/mac/bundle.sh"
ZONU_OUT=$top/elsewhere ZONU_VERSION=9.9.9 ZONU_COMMIT=abc ZONU_BUILD=99 ZONU_SIGN=me ZONU_RUNTIME=1 ZONU_LATER=x pack_in "$top/source"
[ "$(cat "$top/elsewhere/Zonu.dmg")" = mine ] || fail "a build of the test leaves other builds alone"
[ "$(cat "$top/source/build/Zonu.dmg")" = "version  commit  build  sign  hard  new " ] || fail "a build of the test is told nothing by this shell"

# ---- Which images may be opened

image=$top/image; echo image > "$image"
sum=$(shasum -a 256 "$image" | cut -d ' ' -f 1); from=0123456789012345678901234567890123456789
# A sound list with this image in it, and then with one thing changed by the words for jq.
list() { jq --arg sum "$sum" --arg from $from "$whole | $1" <<< null > "$top/list"; }
whole='{ version: "0.2.0", channel: "stable", date: "2027-02-01T12:00:00Z", commit: $from, tag: "v0.2.0", build: 2, minMacOS: "15.0", arch: "arm64",
  url: "https://zo.nu/downloads/Zonu-0.2.0.dmg", sizeBytes: 6, sha256: $sum, benchmarks: null, yanked: false,
  notes: { added: ["A bell."], changed: [], fixed: [], removed: [], deprecated: [], security: [] } } as $new
  | { schema: 1, lastBuild: 2, latest: { stable: "0.2.0", nightly: null }, releases: [$new] }'
no() { if approve "$image" "$top/list" 2> /dev/null; then fail "$1"; fi; }
# One that a sound list has, but that isn't to be opened.
sound() { ZONU_RELEASES_FILE=$top/list blood run zonu.release.main -- check > /dev/null || fail "the list is sound: $1"; no "$1"; }
list .; commit='' version=''
approve "$image" "$top/list" || fail "a release is opened"
[ "$commit $version" = "$from 0.2.0" ] || fail "commit and version are those in the list"
list '.releases = [] | .latest.stable = null'; sound "with no releases no image is opened"
list '.releases[0].sha256 = ("0" * 64)'; sound "another image isn't opened"
list '.releases[0].yanked = true | .latest.stable = null'; sound "one that was withdrawn isn't opened"
list '.releases[0] += { version: "0.2.0-nightly.20270201+0123456", channel: "nightly", tag: null, url: "https://zo.nu/downloads/Zonu-Nightly-0.2.0-nightly.20270201-0123456.dmg" }
  | .latest = { stable: null, nightly: .releases[0].version }'; sound "a nightly isn't opened"
for name in version channel commit sha256 yanked build url tag; do list "del(.releases[0].$name)"; no "a release without its $name isn't opened"; done
for other in null '"false"' 0; do list ".releases[0].yanked = $other"; no "yanked has to be false, and not $other"; done
list '.releases[0].commit = "0123456"'; no "one with half a commit isn't opened"
list '.releases += .releases'; no "one that is there twice isn't opened"
list '.releases += [{}]'; no "nor any out of a list with something broken in it"
list 'del(.latest)'; no "nor out of half a list"
echo "not a list" > "$top/list"; no "without a list nothing is opened"
rm "$top/list"; no "nor without the file"

# What such an app has to say of itself.
said=$top/said/Zonu.app; mkdir -p "$said/Contents"
says() { # one key and what it says instead, or nothing
  local plist=$said/Contents/Info.plist name want
  plutil -create xml1 "$plist"
  while read -r name want; do plutil -insert "$name" -string "$want" "$plist"; done <<< "CFBundleIdentifier nu.zo.app
ZonuChannel stable
ZonuVersion 0.2.0
ZonuCommit $from"
  [ $# = 0 ] || if [ -n "$2" ]; then plutil -replace "$1" -string "$2" "$plist"; else plutil -remove "$1" "$plist"; fi
}
says; is_release "$said" 0.2.0 $from || fail "an app that says what the list says is opened"
while read -r name other; do
  says "$name" "$other"; if is_release "$said" 0.2.0 $from 2> /dev/null; then fail "an app that says \"$other\" as its $name isn't opened"; fi
done <<< "CFBundleIdentifier nu.zo.app.nightly
CFBundleIdentifier
ZonuChannel nightly
ZonuChannel
ZonuVersion 0.2.1
ZonuVersion
ZonuCommit ${from%?}0
ZonuCommit"

# ---- An app that lets nobody in

# Says "in" if a library was loaded beside it. No window, and not Zonu.
app=$top/apps/Try.app; mkdir -p "$app/Contents/MacOS"
echo 'int puts(const char *); __attribute__((constructor)) static void f(void) { puts("in"); }' > "$top/in.c"
echo 'int main(void) { return 0; }' > "$top/app.c"
clang -dynamiclib "$top/in.c" -o "$top/in.dylib"
clang "$top/app.c" -o "$app/Contents/MacOS/try"
plutil -create xml1 "$app/Contents/Info.plist"
plutil -insert CFBundleExecutable -string try "$app/Contents/Info.plist"; plutil -insert CFBundleIdentifier -string try.speed "$app/Contents/Info.plist"
is_in() { [ "$(DYLD_INSERT_LIBRARIES=$top/in.dylib "$1/Contents/MacOS/try")" = in ]; }
codesign --force --sign - "$app" 2> /dev/null
[ "$(for_listener "$app" "$top/listened")" = "$app" ] && [ ! -e "$top/listened" ] && is_in "$app" || fail "an app that lets the listener in is opened as it is"
codesign --force --options runtime --sign - "$app" 2> /dev/null
before=$(shasum -a 256 "$app/Contents/MacOS/try")
if is_in "$app"; then fail "the hardened runtime keeps the listener out"; fi
copy=$(for_listener "$app" "$top/listened") || fail "there is a copy for the listener"
[ "$copy" != "$app" ] && is_in "$copy" || fail "the copy lets the listener in"
[ "$before" = "$(shasum -a 256 "$app/Contents/MacOS/try")" ] && is_hardened "$app" && codesign --verify --strict "$app" || fail "the app itself stays as it was released"
echo ok
