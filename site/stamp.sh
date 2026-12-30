#!/bin/bash
# Copies the website and the downloads that releases/releases.json lists to build/site, ready to publish:
# - the disk images are the recorded ones, checked against their checksums. Nothing is built here
# - the page shows version, size and checksum of the latest stable Zonu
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

IFS=$'\t' read -r version bytes sum < <(jq -r '.latest.stable as $v | .releases[] | select(.version == $v) | [.version, .sizeBytes, .sha256] | @tsv' releases/releases.json) ||
  { echo "There is no stable version in releases/releases.json to make the website for." >&2; exit 1; }
size=$(blood run zonu.size.main -- "$bytes")
SAYS="Version $version · $size" perl -0pi -e 's{Version \d[^ ]* · [\d.]+ MB}{$ENV{SAYS}} or die "no place for the version\n"' "$out/index.html"
SUM=$sum perl -0pi -e 's{<!-- checksum:.*?-->}{<details class="sum"><summary>Check the download</summary>
          <p>Run <kbd>shasum -a 256 ~/Downloads/Zonu.dmg</kbd> in Terminal. You should see:</p>
          <code>$ENV{SUM}</code></details>}s or die "no place for the checksum\n"' "$out/index.html"

# The page about speed, and what the first page says of it. First, as the release page only leads there if it's there.
if [ -f docs/speed.json ]; then
  cp docs/speed.json "$out/"
  cp -R docs/speed/. "$out/speed/"
  # Whatever Blood leaves running mustn't keep the lock of a deployment.
  blood run --release zonu.speed_page.main -- "$out" 9>&-
else
  rm -rf "$out/speed"
fi

# The release page, the changelog and its feed, from CHANGELOG.md and releases/releases.json.
blood run zonu.pages.main -- "$out"

# What a file names is stamped before the file itself: pictures and fonts, then the style and scripts, then the pages.
cd "$out"
stamp() {
  perl -MDigest::SHA -pi -e '
    sub mark { my $f = shift; -f ".$f" or die "$ARGV names $f, which is missing\n"; Digest::SHA->new(256)->addfile(".$f")->hexdigest =~ /^(.{10})/; "$f?v=$1" }
    next if /rel="(?:icon|apple-touch-icon|manifest)"/;
    s{(?<=["\x27(\s])(/(?:(?:img|fonts)/[\w.-]+|(?:speed/)?\w+\.(?:css|js)))(?:\?v=\w+)?(?=["\x27)\s])}{mark($1)}ge
  ' "$@"
}
stamp *.css *.js
[ ! -d speed ] || stamp speed/*.css speed/*.js
stamp *.html */index.html
cd - > /dev/null

# What search engines may find is what is there now, under the addresses it has now.
blood run zonu.sitemap.main -- "$out"

# Downloads, checksums and links as people will get them, and what search engines and link previews read. Anything wrong
# stops the publication: tools/final.blood, tools/seo.blood.
blood run zonu.final.main -- "$out"
echo "$out: Zonu $version, $size, SHA-256 $sum"
