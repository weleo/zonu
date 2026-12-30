#!/bin/bash
# Builds Ding.dmg, puts it on the website and publishes both.
# The first time: cd site && vercel link --project ding
set -euo pipefail
cd "$(dirname "$0")"
[ -d .vercel ] || { echo "Not linked to Vercel yet: cd site && vercel link --project ding" >&2; exit 1; }
../mac/bundle.sh
./stamp.sh
cd ../build/site
vercel deploy --prod --yes
