#!/bin/bash
# Cuts site/fonts/caveat.woff2 out of the whole font, in one weight and with only the letters of the notes in handwriting,
# and caveat-de.woff2 with those of the German ones, so that each page loads no letters it doesn’t need:
# ./art/letters.sh Caveat[wght].ttf, from https://github.com/googlefonts/caveat. New words may need new letters here.
# Needs Python with fontTools and brotli: pip install fonttools brotli.
set -euo pipefail
font=${1:?Say where the whole font is: ./art/letters.sh FILE}
part=$(mktemp -d); trap 'rm -r "$part"' EXIT
fonttools varLib.instancer -q "$font" wght=650 -o "$part/caveat.ttf"
cut() { pyftsubset "$part/caveat.ttf" --text="$2" --layout-features='*' --flavor=woff2 --output-file="$(dirname "$0")/../site/fonts/$1.woff2"; }
cut caveat "Done sounds good. Press them, or click! Tap to try it!"
cut caveat-de "Erledigt klingt gut. Drück sie, oder klick! Tipp mal drauf!"
