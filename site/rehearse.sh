#!/bin/bash
# Tries the rules of vercel.json, and those of the old address, on this Mac: ./site/rehearse.sh [DIR]
# DIR is a finished copy of the website, build/site if nothing is said: ./site/deploy.sh --dry-run makes one.
# Vercel's own program turns the rules into what its servers follow. That needs no sign-in and no network, and nothing is
# uploaded or changed. Then site/live.sh asks what it asks the real website, and tools/dates.mjs tries the dates in Quick Add.
set -euo pipefail
cd "$(dirname "$0")/.."
built=${1:-build/site}
[ -f "$built/index.html" ] || { echo "There is no website in $built. ./site/deploy.sh --dry-run makes one." >&2; exit 1; }
work=$(mktemp -d); server=
# Stopping the server makes "wait" fail, which is no reason for this to fail, or to leave its folder behind.
tidy() {
  local result=$?
  trap - EXIT; trap '' INT TERM
  if [ -n "$server" ]; then kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; fi
  rm -rf "$work" || true
  exit "$result"
}
trap tidy EXIT
trap 'exit 130' INT; trap 'exit 143' TERM
mkdir -p "$work"/{home,zonu,ding}
cp -R "$built/." "$work/zonu"; rm -rf "$work/zonu/.vercel"
cp releases/old-address/vercel.json "$work/ding/"
kept=$HOME/.ding-releases/dmg/Ding-0.1.0.dmg
if [ -f "$kept" ]; then cp "$kept" "$work/ding/Ding.dmg"; else echo "a stand-in" > "$work/ding/Ding.dmg"; ZONU_OLD_SUM=$(shasum -a 256 "$work/ding/Ding.dmg" | cut -d ' ' -f 1); export ZONU_OLD_SUM; fi
for site in zonu ding; do
  mkdir "$work/$site/.vercel"; echo '{"projectId":"none","orgId":"none","settings":{"framework":null}}' > "$work/$site/.vercel/project.json"
  # With an empty home it can't be signed in, whatever this Mac is.
  (cd "$work/$site" && env -u VERCEL_TOKEN -u VERCEL_PROJECT_ID -u VERCEL_ORG_ID HOME="$work/home" VERCEL_TELEMETRY_DISABLED=1 vercel build --prod --yes) > "$work/log" 2>&1 || { cat "$work/log" >&2; echo "Vercel doesn't take the vercel.json of $site." >&2; exit 1; }
done
port=${ZONU_PORT:-4177}
node site/rehearse.mjs "$port" "ding-gules.vercel.app=$work/ding" "zo.nu|zonu.vercel.app=$work/zonu" & server=$!
for _ in 1 2 3 4 5 6 7 8 9 10; do curl -s -o /dev/null "http://127.0.0.1:$port/" && break; sleep 0.2; done
node tools/dates.mjs
ZONU_VIA=127.0.0.1:$port ./site/live.sh --old --other zonu.vercel.app
