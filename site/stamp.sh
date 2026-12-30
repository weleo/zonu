#!/bin/bash
# Copies the website and build/Ding.dmg to build/site, ready to publish:
# - every file the page loads gets an address that changes with it, so browsers can keep it for a year
# - the page shows the checksum of this very Ding.dmg
# - what is said about speed comes from docs/speed.json, if that is complete. Without a measurement, nothing is said and there is
#   no page about it. The download is only promised a speed if it has the measured program in it
# Stops if the page names another version or size than the disk image has.
set -euo pipefail
cd "$(dirname "$0")/.."

out=build/site
[ -f build/Ding.dmg ] || { echo "No build/Ding.dmg. Run ./mac/bundle.sh first." >&2; exit 1; }
rm -rf "$out"
mkdir -p "$out"
cp -R site/. "$out"
cp build/Ding.dmg "$out/Ding.dmg"

version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)
size=$(stat -f %z build/Ding.dmg | awk '{ printf "%.1f MB", $1 / 1000000 }')
grep -q "Version $version · $size " site/index.html || {
  echo "site/index.html should say: Version $version · $size" >&2; exit 1
}

sum=$(shasum -a 256 "$out/Ding.dmg" | cut -d ' ' -f 1)
SUM=$sum perl -0pi -e 's{<!-- checksum:.*?-->}{<details class="sum"><summary>Check the download</summary>
          <p>Run <kbd>shasum -a 256 ~/Downloads/Ding.dmg</kbd> in Terminal. You should see:</p>
          <code>$ENV{SUM}</code></details>}s or die "no place for the checksum\n"' "$out/index.html"

if [ -f docs/speed.json ]; then
  cp docs/speed.json "$out/"
  cp -R docs/speed/. "$out/speed/"
  blood run --release ding.speed_page.main -- "$out"
else
  rm -r "$out/speed"
fi

# What a file names is stamped before the file itself: pictures and fonts, then the style and scripts, then the page.
cd "$out"
stamp() {
  perl -MDigest::SHA -pi -e '
    sub mark { my $f = shift; -f ".$f" or die "$ARGV names $f, which is missing\n"; Digest::SHA->new(256)->addfile(".$f")->hexdigest =~ /^(.{10})/; "$f?v=$1" }
    next if /rel="(?:icon|apple-touch-icon|manifest)"/;
    s{(?<=["\x27(\s])(/(?:(?:img|fonts)/[\w.-]+|style\.css|ding\.js|quick\.js|speed/speed\.(?:css|js)))(?:\?v=\w+)?(?=["\x27)\s])}{mark($1)}ge
  ' "$@"
}
stamp style.css ding.js quick.js
[ ! -d speed ] || stamp speed/speed.css speed/speed.js
for page in index.html */index.html; do [ ! -f "$page" ] || stamp "$page"; done
echo "$out: Ding $version, $size, SHA-256 $sum"
