#!/bin/bash
# Copies the website and the downloads that releases/releases.json lists to build/site, ready to publish:
# - the disk images are the recorded ones, checked against their checksums. Nothing is built here
# - the page shows version, size and checksum of the latest stable Ding
# - every file the page loads gets an address that changes with it, so browsers can keep it for a year
# - what is said about speed comes from docs/speed.json, if that is fit to be published. Without a measurement, nothing is said and
#   there is no page about it. The download is only promised a speed if it has the measured program in it
set -euo pipefail
cd "$(dirname "$0")/.."

out=build/site
rm -rf "$out"
mkdir -p "$out"
cp -R site/. "$out"
rm -f "$out"/*.dmg
./releases/fetch.sh "$out"
cp releases/releases.json "$out/releases.json"

IFS=$'\t' read -r version bytes sum < <(jq -r '.latest.stable as $v | .releases[] | select(.version == $v) | [.version, .sizeBytes, .sha256] | @tsv' releases/releases.json)
size=$(awk -v b="$bytes" 'BEGIN { printf "%.1f MB", b / 1000000 }')
SAYS="Version $version · $size" perl -0pi -e 's{Version \d[^ ]* · [\d.]+ MB}{$ENV{SAYS}} or die "no place for the version\n"' "$out/index.html"
SUM=$sum perl -0pi -e 's{<!-- checksum:.*?-->}{<details class="sum"><summary>Check the download</summary>
          <p>Run <kbd>shasum -a 256 ~/Downloads/Ding.dmg</kbd> in Terminal. You should see:</p>
          <code>$ENV{SUM}</code></details>}s or die "no place for the checksum\n"' "$out/index.html"

# Pages made from releases.json belong here: the downloads are in place, the addresses not yet stamped.
if [ -f docs/speed.json ]; then
  cp docs/speed.json "$out/"
  cp -R docs/speed/. "$out/speed/"
  # Whatever Blood leaves running mustn't keep the lock of a deployment.
  blood run --release ding.speed_page.main -- "$out" 9>&-
else
  rm -rf "$out/speed"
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
