#!/bin/bash
# Builds Ding.dmg, puts it on the website and publishes both.
# The first time: cd site && vercel link --project ding
set -euo pipefail
cd "$(dirname "$0")"
../mac/bundle.sh
cp ../build/Ding.dmg Ding.dmg
vercel deploy --prod --yes
