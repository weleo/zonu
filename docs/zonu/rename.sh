#!/bin/bash
# Turns every "Ding" in the tree into "Zonu" and stages it: ./docs/zonu/rename.sh, from a clean tree. It commits nothing.
# Purely mechanical, so that it can be run again on a newer state of the old names: ./docs/zonu/bring.sh does that.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[ -z "$(git status --porcelain)" ] || { echo "Commit first: this has to start from a clean tree." >&2; exit 1; }

move() { if [ -e "$1" ]; then git mv "$1" "$2"; fi; }
move site/ding.js site/zonu.js
move site/img/ding.m4a site/img/done.m4a
move docs/ding.png docs/zonu.png
move docs/ding-dark.png docs/zonu-dark.png
move releases/nightly/local.ding.nightly.plist releases/nightly/nu.zo.nightly.plist

read -r -d '' rules <<'RULES' || true
# The recording is called done, wherever the site asks for it.
if ($ARGV =~ m{^site/\w+\.js$}) { s/(['"])ding\1/$1done$1/g; s/^(\s*)ding:/$1done:/ }
s{img/ding\.m4a}{img/done.m4a}g;
# Identifiers and addresses before the plain name.
s/\blocal\.ding\b/nu.zo/g;
s/\bding-gules\.vercel\.app/zo.nu/gi;
# A test keeps the word "ding" in a file, and its SHA-256 beside it. This is the one of "zonu".
s/ca46a3f7dabfcc476e496bf8b5100d6091734186c6cdd1c50d132ff61e0f4b7c/211abeac629c85acfae03a62a5027e230fb54a5c09c66c12cfd2a4c9683c003f/g;
# The name itself. No letter before it, except the end of an escape such as \n or %2F, and no small letter after it.
s/(?:(?<![A-Za-z])|(?<=\\[nrt])|(?<=%[0-9A-Fa-f]{2}))ding(?=s?(?![a-z]))/zonu/g;
s/(?:(?<![A-Za-z])|(?<=\\[nrt])|(?<=%[0-9A-Fa-f]{2}))DING(?=S?(?![a-z]))/ZONU/g;
s/(?<![A-Z])Ding(?=s?(?![a-z]))/Zonu/g;
RULES
git grep -z -l -I -i -e ding -- . ':!docs/zonu' ':!docs/history' ':!releases/old-address' ':!LICENSE' ':!package.lock' |
  xargs -0 perl -pi -e "$rules"
git add -A
git diff --stat HEAD | tail -1
