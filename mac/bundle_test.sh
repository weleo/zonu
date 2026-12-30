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
if [ "$1" = build ]; then
  echo $$ > "$BOX/$RUN.pid"; touch "$BOX/$RUN.started"
  if [ -e "$BOX/$RUN.wait" ]; then until [ -e "$BOX/$RUN.go" ]; do sleep 0.05; done; fi
  [ ! -e "$BOX/$RUN.breaks" ] || exit 7
  while [ "$1" != -o ]; do shift; done
  grep '^pub const' core/build.blood > "$2"; ls -A > "$BOX/$RUN.source"
else mkdir -p "$5/Ding.iconset"; echo "$6" > "$5/Ding.iconset/icon"; fi
END
cat > "$box/bin/iconutil" <<'END'
#!/bin/bash
cp "$3/icon" "$5"
END
cat > "$box/bin/hdiutil" <<'END'
#!/bin/bash
while [ "$1" != -srcfolder ]; do shift; done
ls "$2" > "${!#}"
END
printf '#!/bin/bash\n' > "$box/bin/codesign"
chmod +x "$box/bin/"*
export BOX=$box PATH="$box/bin:$PATH" TMPDIR="$box/tmp"
unset DING_VERSION DING_COMMIT DING_BUILD DING_OUT
cd "$box/repo"
# What must be the same after every build: all files and what is in them.
sums() { find . -type f -not -path './out/*' -not -path './Ding*' -exec shasum {} + | sort; }
before=$(sums)
unchanged() { [ "$(sums)" = "$before" ] || fail "$1: the source changed"; [ -z "$(ls -A "$TMPDIR")" ] || fail "$1: something was left in $TMPDIR"; }
key() { plutil -extract "$2" raw "$1/Contents/Info.plist"; }

# Two at once: the second starts while the first has not read its source yet, and both compile together.
touch "$box/one.wait" "$box/two.wait"
RUN=one DING_OUT=out/one DING_VERSION=0.2.0-nightly.20261230+abc1234 DING_COMMIT=abc1234def DING_BUILD=42 ./mac/bundle.sh nightly > "$box/one.log" & one=$!
until_there "$box/one.started"
RUN=two DING_OUT=out/two ./mac/bundle.sh stable > "$box/two.log" & two=$!
until_there "$box/two.started"
touch "$box/one.go"; wait $one; touch "$box/two.go"; wait $two
app="out/one/Ding Nightly.app"
[ "$(cat "$app/Contents/MacOS/ding-nightly")" = 'pub const CHANNEL: ding.Channel = .Nightly
pub const VERSION: str = "0.2.0-nightly.20261230+abc1234"
pub const COMMIT: str = "abc1234def"' ] || fail "the nightly was compiled as something else"
grep -q '= .Stable$' out/two/Ding.app/Contents/MacOS/ding || fail "Ding was compiled as something else"
[ "$(cat "$app/Contents/Resources/Ding.icns") $(cat out/two/Ding.app/Contents/Resources/Ding.icns)" = "nightly stable" ] || fail "wrong icon"
for part in LICENSE THIRD_PARTY_NOTICES.md; do cmp -s $part "$app/Contents/Resources/$part" || fail "no $part in the app"; done
[ "$(key "$app" CFBundleIdentifier) $(key "$app" CFBundleShortVersionString) $(key "$app" CFBundleVersion) $(key "$app" DingVersion)" = \
  "local.ding.app.nightly 0.2.0 42 0.2.0-nightly.20261230+abc1234" ] || fail "wrong Info.plist"
[ "$(ls -A out/one) / $(ls -A out/two)" = "Ding Nightly.app
Ding-Nightly.dmg / Ding.app
Ding.dmg" ] || fail "something else in DING_OUT"
[ "$(cat out/two/Ding.dmg)" = "Applications
Ding.app" ] || fail "wrong image"
[ "$(cat "$box/two.log")" = "out/two/Ding.app
out/two/Ding.dmg" ] || fail "it doesn't say where they are"
unchanged "two at once"

# What isn't committed goes along, what doesn't belong there doesn't. The output may be the repository itself.
mkdir site .git Ding.app; touch new.blood site/page .git/config Ding.dmg; before=$(sums)
RUN=here DING_OUT=. ./mac/bundle.sh nightly > /dev/null
[ -d "Ding Nightly.app" ] && [ -f Ding-Nightly.dmg ] || fail "no result in the repository"
[ "$(tr '\n' ' ' < "$box/here.source")" = "LICENSE THIRD_PARTY_NOTICES.md art core mac new.blood out package.blood " ] || fail "copied: $(cat "$box/here.source")"
[ -d Ding.app ] && [ -f Ding.dmg ] || fail "a nightly took Ding's results away"
unchanged "DING_OUT=."

# A build that breaks leaves the results of the one before.
touch "$box/broken.breaks"; code=0
RUN=broken DING_OUT=out/two ./mac/bundle.sh stable > /dev/null || code=$?
[ $code = 7 ] && [ -f out/two/Ding.dmg ] && [ -d out/two/Ding.app ] || fail "a broken build ended with $code"
unchanged "a broken build"

# Ctrl-C and TERM, in the middle of compiling. A script's background jobs ignore INT unless they are told not to.
for signal in INT:130 TERM:143; do
  run=cut-${signal%:*}; touch "$box/$run.wait"; code=0
  RUN=$run DING_OUT=out/cut perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV' ./mac/bundle.sh stable > /dev/null & cut=$!
  until_there "$box/$run.started"
  kill "-${signal%:*}" $cut; wait $cut || code=$?
  [ $code = "${signal#*:}" ] || fail "$run ended with $code"
  ! kill -0 "$(cat "$box/$run.pid")" 2>/dev/null || fail "$run left the compiler running"
  [ ! -e out/cut ] || fail "$run left results"
  unchanged "$run"
done
echo "ok: mac/bundle.sh"
