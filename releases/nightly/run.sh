#!/bin/bash
# Publishes tonight's Zonu Nightly, if main has anything new. For a machine that nobody watches: it works in a copy of
# the repository of its own, so it never meets what somebody is doing in another one.
# Not switched on. releases/nightly/README.md says how, and what speaks for and against it.
set -euo pipefail
[ $# = 0 ] || { echo "usage: $0" >&2; exit 2; }
[ -z "${ZONU_SIGN:-}" ] || { echo "Signed nightlies need a person at the Mac. Use release.sh by hand." >&2; exit 1; }
cd "$(dirname "$0")/../.."
. releases/shared.sh
# Before anything is touched: a release may be at work in the copy. release.sh gets the lock along.
lock
mkdir -p "$store"
copy=$store/repository
if [ ! -d "$copy/.git" ]; then
  rm -rf "$copy.part"
  git clone -q "$(git remote get-url origin)" "$copy.part"
  mv "$copy.part" "$copy"
fi
cd "$copy"
git fetch -q origin main
# Only this script works in here, and release.sh leaves nothing behind that isn't on GitHub.
[ -z "$(git rev-list origin/main..HEAD)" ] || { echo "$copy has commits that aren't on GitHub. Look at them first." >&2; exit 1; }
git checkout -q -f -B main origin/main
echo "$(date '+%Y-%m-%d %H:%M') main is at $(git log -1 --format='%h %s')"
exec ./releases/release.sh publish nightly
