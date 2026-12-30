#!/bin/bash
# Tries out the parts of the speed test that aren't written in Blood: ./tools/speed_test.sh
# Everything is made up. No Ding is built or opened, nothing is timed, and nothing goes over the network. Takes a few seconds.
set -euo pipefail
cd "$(dirname "$0")/.."
. tools/speed_shared.sh

top=$(mktemp -d)
trap 'rm -rf "$top"' EXIT
fail() { echo "NOT: $1" >&2; exit 1; }

# ---- What decides during a launch

clang -std=c23 -O2 -Wall -mmacosx-version-min=15.0 -arch arm64 mac/speed_try.m -o "$top/try" -framework AppKit -framework Metal -framework QuartzCore & listener=$!
helpers "$top"
wait $listener
"$top/try" > /dev/null || fail "the listener types only into the made-up to-dos"
"$top/open" try > /dev/null || fail "the eye decides as it should"

# ---- Building beside a release

# A stand-in for mac/bundle.sh that listens to the same variables, and to one that nobody has thought of yet.
mkdir -p "$top/source/mac" "$top/elsewhere"
echo mine > "$top/elsewhere/Ding.dmg"
cat > "$top/source/mac/bundle.sh" <<'END'
#!/bin/bash
cd "$(dirname "$0")/.."
out=${DING_OUT:-build}; mkdir -p "$out"
echo "version ${DING_VERSION:-} commit ${DING_COMMIT:-} build ${DING_BUILD:-} sign ${DING_SIGN:-} new ${DING_LATER:-}" > "$out/Ding.dmg"
END
chmod +x "$top/source/mac/bundle.sh"
DING_OUT=$top/elsewhere DING_VERSION=9.9.9 DING_COMMIT=abc DING_BUILD=99 DING_SIGN=me DING_LATER=x pack_in "$top/source"
[ "$(cat "$top/elsewhere/Ding.dmg")" = mine ] || fail "a build of the test leaves other builds alone"
[ "$(cat "$top/source/build/Ding.dmg")" = "version  commit  build  sign  new " ] || fail "a build of the test is told nothing by this shell"

# ---- Which images may be opened

image=$top/image; echo image > "$image"
sum=$(shasum -a 256 "$image" | cut -d ' ' -f 1); from=0123456789012345678901234567890123456789
list() { echo "{\"releases\":[$1]}" > "$top/list"; }
entry() { echo "{\"version\":\"0.2.0\",\"channel\":\"$1\",\"commit\":\"$2\",\"sha256\":\"$3\",\"yanked\":$4}"; }
no() { if approve "$image" "$top/list" 2> /dev/null; then fail "$1"; fi; }
list ""; no "with no releases no image is opened"
cp releases/releases.json "$top/list"; no "the real list doesn't have this one"
list "$(entry stable $from "${sum/[0-9]/x}" false)"; no "another image isn't opened"
list "$(entry nightly $from "$sum" false)"; no "a nightly isn't opened"
list "$(entry stable $from "$sum" true)"; no "one that was withdrawn isn't opened"
list "$(entry stable "" "$sum" false)"; no "one without a commit isn't opened"
echo "not a list" > "$top/list"; no "without a list nothing is opened"
rm "$top/list"; no "nor without the file"
list "$(entry stable $from "$sum" false)"; commit=
approve "$image" "$top/list" || fail "a release is opened"
[ "$commit" = $from ] || fail "the commit is the one in the list"
echo ok
