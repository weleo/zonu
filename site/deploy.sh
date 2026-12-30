#!/bin/bash
# Makes the website what GitHub's main says: its pages, and the downloads that releases/releases.json lists there. It
# builds no app. What a download serves never changes: a new version goes online with ./releases/release.sh, which
# records it and then calls this.
#
#   ./site/deploy.sh [--dry-run]    with --dry-run everything happens except publishing
#
# The first time: cd site && vercel link --project ding
#
# For release.sh: with --as-live the pages stay as they are online and only the downloads change, so that a nightly
# doesn't also publish what is new on the website. A new stable version does bring the pages of main along.
# --at COMMIT takes that commit for main's. Without --dry-run it has to be on GitHub's main, with the list main has now.
#
# It uploads first, looks at what arrived, and only then lets people have it, if nobody else published meanwhile.
set -euo pipefail
cd "$(dirname "$0")/.."
. releases/shared.sh
# Another address is for rehearsals, with a stand-in for vercel.
site=${DING_SITE:-https://ding-gules.vercel.app}
usage() { echo "usage: ./site/deploy.sh [--dry-run]" >&2; exit 2; }
dry=; as_live=; at=
while [ $# -gt 0 ]; do case $1 in
  --dry-run) dry=1 ;;
  --as-live) as_live=1 ;;
  --at) shift; at=${1:-}; [ -n "$at" ] || usage ;;
  *) usage ;;
esac; shift; done
fail() { echo "$1" >&2; exit 1; }
# In a dry run, what would stop the real one is only mentioned, and the exit code says so at the end.
would=
stop() { if [ -n "$dry" ]; then echo "Would stop: $1"; would=1; else fail "$1"; fi; }

lock
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT TERM
export VERCEL_TELEMETRY_DISABLED=1

# ---- What is online now ----

link=$work/link; mkdir "$link" "$work/live"
if [ -d site/.vercel ]; then cp -R site/.vercel "$link/"
else [ -n "${VERCEL_PROJECT_ID:-}" ] || stop "Not linked to Vercel yet: cd site && vercel link --project ding"; fi
# Vercel's name for a deployment, given its address.
name_of() { (cd "$link" && vercel inspect "$1" --json 2>/dev/null) | jq -er .id; }
# First of all, so that whatever anybody publishes from here on is noticed.
[ -n "$dry" ] || before=$(name_of "${site#*://}") || fail "Vercel doesn't say which deployment is online."

# Only a clear "not found" counts as none.
get() { curl -sS --max-time 120 -o "$2" -w '%{http_code}' "$site/$1?now=$RANDOM$RANDOM"; }
online() { # PATH FILE
  local code
  code=$(get "$1" "$2") || fail "Can't reach $site."
  case $code in 200) ;; 404) rm -f "$2" ;; *) fail "$site/$1 answers with $code." ;; esac
}
for file in releases.json commit.txt; do
  online $file "$work/live/$file"
  # If it got lost there, what was last seen online counts.
  if [ ! -f "$work/live/$file" ] && [ -f "$store/online/$file" ]; then cp "$store/online/$file" "$work/live/"; fi
done

# ---- What should be ----

git fetch -q origin main
if [ -z "$at" ]; then
  at=origin/main
  why=$(not_main)
  if [ -n "$why" ]; then stop "$why"; at=HEAD; fi
fi
at=$(git rev-parse "$at^{commit}")
git show "$at:$list" > "$work/releases.json"
# Whoever calls: nothing goes online that isn't recorded on GitHub.
if [ -z "$dry" ]; then
  git merge-base --is-ancestor "$at" origin/main || fail "${at:0:7} isn't on GitHub's main."
  git show "origin/main:$list" | cmp -s - "$work/releases.json" || fail "GitHub's main has another $list than ${at:0:7}. Run this again."
fi
# release.sh looks for them there, and so does what follows.
jq -e 'all(.releases[]; .url | test("^https://[^/]+/downloads/[^/]+$"))' "$work/releases.json" > /dev/null || stop "$list has a url outside /downloads/."
export DING_RELEASES_FILE=$work/releases.json

new_stable=
if [ -f "$work/live/releases.json" ]; then
  # No download that is out may change, vanish or go back, whatever main says.
  keeper moves "$work/live/releases.json" "$work/releases.json" >&2 || stop "What is online can't become what is on main."
  [ -z "$(jq -r --slurpfile live "$work/live/releases.json" '[.releases[] | select(.channel == "stable") | .version] - [$live[0].releases[].version] | .[]' "$work/releases.json")" ] || new_stable=1
else
  # Before there was a list there was only Ding.dmg.
  keeper check >&2 || stop "Something is wrong with $list on main."
  online Ding.dmg "$work/live/Ding.dmg"
  if [ -f "$work/live/Ding.dmg" ]; then
    sum=$(sum_of "$work/live/Ding.dmg")
    jq -e --arg sum "$sum" 'any(.releases[]; .sha256 == $sum)' "$work/releases.json" > /dev/null || stop "The Ding.dmg online isn't in $list on main."
    jq -e --arg sum "$sum" '.latest.stable as $v | any(.releases[]; .version == $v and .sha256 == $sum)' "$work/releases.json" > /dev/null || new_stable=1
  fi
fi

pages=$at
if [ -n "$as_live" ] && [ -z "$new_stable" ]; then
  if [ -f "$work/live/commit.txt" ]; then pages=$(tr -d '[:space:]' < "$work/live/commit.txt")
  else stop "The website doesn't say yet which commit it shows. Run ./site/deploy.sh once first."; fi
fi

from=$work/pages; mkdir "$from"
git archive "$pages" | tar -x -C "$from"
# These pages may be older than the list. Then what it says about a version is the later word: tools/pages.blood.
cmp -s "$work/releases.json" "$from/$list" || export DING_LIST_IS_NEWER=1
cp "$work/releases.json" "$from/$list"
[ ! -d site/.vercel ] || cp -R site/.vercel "$from/site/"
# 9>&- for the same reason as in shared.sh.
"$from/site/stamp.sh" 9>&-
built=$from/build/site
echo "$pages" > "$built/commit.txt"
# Vercel's free plan takes 100 MB at a time.
[ "$(du -sm "$built" | cut -f 1)" -lt 95 ] || stop "The site is over 95 MB, and Vercel takes 100. Old stable versions need another place now: releases/README.md."

if [ -n "$dry" ]; then
  rm -rf build/site; mkdir -p build; cp -R "$built" build/site
  echo "Dry run: nothing was published. It's all in build/site, the pages from ${pages:0:7}."
  [ -z "$would" ] || { echo "The real one would stop, see above."; exit 1; }
  exit
fi

# What matters most: the record, the commit, and each file that people download.
must=$(cd "$built" && ls releases.json commit.txt ./*.dmg downloads/*.dmg | sed 's|^\./||')

# Whether people get exactly those files. Names the ones that aren't right.
served() {
  local file got=$work/got; rm -rf "$got"; mkdir -p "$got/downloads"
  for file in $must; do
    { [ "$(get "$file" "$got/$file" 2>/dev/null)" = 200 ] && cmp -s "$got/$file" "$built/$file"; } || echo "$file" >> "$got/wrong" &
  done
  wait
  [ ! -f "$got/wrong" ]
}
remember() { mkdir -p "$store/online"; cp "$built/releases.json" "$built/commit.txt" "$store/online/"; }

if cmp -s "$work/live/releases.json" "$built/releases.json" && cmp -s "$work/live/commit.txt" "$built/commit.txt" && served; then
  remember
  echo "Online already, and every download matches its checksum."; exit
fi

# ---- Upload, look, and only then let people have it ----

(cd "$built" && vercel deploy --prod --skip-domain --yes) > "$work/deployed" || { cat "$work/deployed" >&2; fail "The upload failed. The website is as it was."; }
staged=$(grep -o 'https://[a-z0-9.-]*\.vercel\.app' "$work/deployed" | head -1) || fail "Vercel doesn't say where the upload is. The website is as it was."
id=$(name_of "$staged") || fail "Vercel doesn't know $staged. The website is as it was."

# Vercel lists each file it has with its SHA-1.
(cd "$link" && vercel api "/v6/deployments/$id/files" --raw) > "$work/files.json" || fail "Vercel doesn't list what was uploaded. The website is as it was."
jq -r 'def flat($in): if .type == "directory" then ($in + .name + "/") as $in | .children[] | flat($in) else "\(.uid)  \($in)\(.name)" end;
  .[] | select(.name == "src") | .children[] | flat("")' "$work/files.json" > "$work/arrived"
for file in $must; do grep -q "  $file\$" "$work/arrived" || fail "$file didn't arrive at Vercel. The website is as it was."; done
(cd "$built" && shasum -a 1 -c "$work/arrived") > "$work/compared" 2>&1 || { grep -v ': OK$' "$work/compared" >&2; fail "What arrived at Vercel is something else. The website is as it was."; }

[ "$(name_of "${site#*://}")" = "$before" ] || fail "Somebody else published meanwhile. The website is as they left it. Run this again."
(cd "$link" && vercel promote "$staged" --yes) >&2 || echo "Vercel reports a failure. Looking at what is online:" >&2

# See for yourself: what people get now has to be what is recorded.
for wait in ${DING_WAITS:-0 2 4 8 16}; do
  sleep "$wait"
  if served; then remember; echo "Online, and every download matches its checksum."; exit; fi
done
echo "Not online as recorded:" >&2; cat "$work/got/wrong" >&2
fail "Run this again. If it stays so: cd site && vercel rollback"
