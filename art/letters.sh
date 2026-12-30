#!/bin/bash
# Cuts site/fonts/caveat.woff2 out of the whole font, in one weight and with only the letters of the notes in handwriting:
# ./art/letters.sh Caveat[wght].ttf, from https://github.com/googlefonts/caveat. New words may need new letters here.
# Needs Python with fontTools and brotli: pip install fonttools brotli.
set -euo pipefail
font=${1:?Say where the whole font is: ./art/letters.sh FILE}
words="Done sounds good. Press them, or click! Tap to try it!"
part=$(mktemp -d); trap 'rm -r "$part"' EXIT
fonttools varLib.instancer -q "$font" wght=650 -o "$part/caveat.ttf"
pyftsubset "$part/caveat.ttf" --text="$words" --layout-features='*' --flavor=woff2 --output-file="$(dirname "$0")/../site/fonts/caveat.woff2"
