#!/bin/bash
# Publishes the website with the downloads that are recorded in releases/releases.json. It builds no app and never
# changes what a download serves: a new version goes online with ./releases/release.sh, which calls this.
# With --dry-run everything happens except publishing.
# The first time: cd site && vercel link --project ding
#
# For release.sh: DING_MOVES names the channel whose latest version may change. With --as-live the pages stay as they
# are online and only the downloads change, so that a nightly doesn't also publish what is new on the website.
set -euo pipefail
cd "$(dirname "$0")/.."
# Another address is for rehearsals, with a stand-in for vercel.
site=${DING_SITE:-https://ding-gules.vercel.app}
dry=; as_live=
for arg in "$@"; do case $arg in
  --dry-run) dry=1 ;;
  --as-live) as_live=1 ;;
  *) echo "usage: ./site/deploy.sh [--dry-run]" >&2; exit 2 ;;
esac; done
# In a dry run, what would stop the real one is only mentioned.
stop() { if [ -n "$dry" ]; then echo "Would stop: $1"; else echo "$1" >&2; exit 1; fi; }

# What is online now. Only a clear "not found" counts as none.
live=$(mktemp -d)
trap 'rm -rf "$live"' EXIT
online() { # PATH FILE
  local code
  code=$(curl -sS --max-time 60 -o "$2" -w '%{http_code}' "$site/$1?now=$(date +%s)") || { echo "Can't reach $site." >&2; exit 1; }
  case $code in 200) ;; 404) rm -f "$2" ;; *) echo "$site/$1 answers with $code." >&2; exit 1 ;; esac
}
online releases.json "$live/releases.json"
online commit.txt "$live/commit.txt"

[ -d site/.vercel ] || [ -n "${VERCEL_PROJECT_ID:-}" ] || stop "Not linked to Vercel yet: cd site && vercel link --project ding"
if [ -z "$as_live" ]; then
  git fetch -q origin main
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || stop "This isn't origin/main. Publish from an up-to-date main."
  [ -z "$(git status --porcelain -- . ':!releases/releases.json')" ] || stop "There are changes that aren't committed."
  [ -n "${DING_MOVES:-}" ] || [ -z "$(git status --porcelain)" ] || stop "releases/releases.json has changes that aren't committed."
fi

# The downloads that are online must be the ones listed here, except in the channel that is being released.
facts='[.releases[] | select(.channel != $but) | {version, sha256, yanked}], (.latest | del(.[$but]))'
if [ -f "$live/releases.json" ]; then
  if [ "$(jq -c --arg but "${DING_MOVES:-}" "$facts" "$live/releases.json")" != "$(jq -c --arg but "${DING_MOVES:-}" "$facts" releases/releases.json)" ]; then
    stop "The downloads online aren't the ones in releases/releases.json. Pull main; a new version goes online with ./releases/release.sh."
  fi
elif [ "${DING_MOVES:-}" != stable ]; then
  # Before there was a list there was only Ding.dmg.
  online Ding.dmg "$live/Ding.dmg"
  sum=$(jq -r '.latest.stable as $v | .releases[] | select(.version == $v) | .sha256' releases/releases.json)
  [ "$(shasum -a 256 "$live/Ding.dmg" | cut -d ' ' -f 1)" = "$sum" ] || stop "The Ding.dmg online isn't the one in releases/releases.json."
fi

from=$PWD
if [ -n "$as_live" ]; then
  if [ -f "$live/commit.txt" ]; then
    commit=$(tr -d '[:space:]' < "$live/commit.txt")
    from=$live/pages
    mkdir "$from"
    git archive "$commit" | tar -x -C "$from"
    cp releases/releases.json "$from/releases/releases.json"
    [ ! -d site/.vercel ] || cp -R site/.vercel "$from/site/"
  else
    stop "The website doesn't say yet which commit it shows. Run ./site/deploy.sh once first."
    commit=$(git rev-parse HEAD)
  fi
else
  commit=$(git rev-parse HEAD)
fi

"$from/site/stamp.sh"
echo "$commit" > "$from/build/site/commit.txt"
# Vercel's free plan takes 100 MB at a time.
[ "$(du -sm "$from/build/site" | cut -f 1)" -lt 95 ] || stop "The site is over 95 MB, and Vercel takes 100. Old stable versions need another place now: releases/README.md."
if [ -n "$dry" ]; then
  [ "$from" = "$PWD" ] || { rm -rf build/site; mkdir -p build; cp -R "$from/build/site" build/site; }
  echo "Dry run: nothing was published. It's all in build/site, the pages from $commit."
  exit
fi
(cd "$from/build/site" && vercel deploy --prod --yes)

# Vercel says it's done. See for yourself: what people get now has to be what is recorded.
for channel in stable:Ding nightly:Ding-Nightly; do
  sum=$(jq -r --arg c "${channel%:*}" '.latest[$c] as $v | .releases[] | select(.version == $v) | .sha256' releases/releases.json)
  [ -n "$sum" ] || continue
  online "${channel#*:}.dmg" "$live/check.dmg"
  [ "$(shasum -a 256 "$live/check.dmg" | cut -d ' ' -f 1)" = "$sum" ] || { echo "$site/${channel#*:}.dmg isn't the recorded version. Run this again; if it stays so: cd site && vercel rollback" >&2; exit 1; }
done
echo "Online, and the downloads match their checksums."
