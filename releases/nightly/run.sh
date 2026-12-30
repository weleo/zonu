#!/bin/bash
# Publishes tonight's Ding Nightly, if main has anything new. For a machine that nobody watches: it works in a copy of
# the repository of its own, so it never meets what somebody is doing in another one.
# Not switched on. releases/nightly/README.md says how, and what speaks for and against it.
set -euo pipefail
store=${DING_RELEASES:-$HOME/.ding-releases}
copy=$store/repository
[ -d "$copy/.git" ] || git clone -q "$(git -C "$(dirname "$0")" remote get-url origin)" "$copy"
cd "$copy"
git fetch -q origin main
git checkout -q main
# Only this script works in here. Whatever it left behind when it was cut off can go.
git reset -q --hard origin/main
echo "$(date '+%Y-%m-%d %H:%M') main is at $(git log -1 --format='%h %s')"
exec ./releases/release.sh publish nightly --push
