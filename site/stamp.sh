#!/bin/bash
# Copies the website and build/Ding.dmg to build/site, ready to publish:
# - every file the page loads gets an address that changes with it, so browsers can keep it for a year
# - the page shows the checksum of this very Ding.dmg
# - what is said about speed comes from docs/speed.json. Without a measurement, nothing is said and there is no page about it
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
  cp docs/speed/* "$out/speed/"
  EXE=$(shasum -a 256 build/Ding.app/Contents/MacOS/ding | cut -d ' ' -f 1) perl -MJSON::PP -Mutf8 -CSD -0pi -e '
    BEGIN {
      open my $f, "<:raw", "docs/speed.json"; local $/; my $all = decode_json(<$f>)->{runs};
      die "docs/speed.json has a trial in it, which must not be published\n" if grep { $_->{placeholder} } @$all;
      my $run = $all->[-1] or die "docs/speed.json has no measurement\n";
      my ($now) = grep { $_->{name} eq "now" } @{$run->{builds}};
      my ($was) = grep { $_->{name} eq "before" } @{$run->{builds}};
      my %n; $n{"$_->{what} $_->{todos}"} = $_ for grep { $_->{build} eq "now" } @{$run->{numbers}};
      my $ms = sub { sprintf "%.0f", ($n{$_[0]} or die "docs/speed.json lacks $_[0]\n")->{p50} };
      my ($gain) = grep { $_->{what} eq "launch.ready" && $_->{todos} == 100 && $_->{sure} && $_->{diff} < 0 } @{$run->{gains}};
      my ($y, $m, $d) = split /-/, $run->{date};
      my @months = qw(January February March April May June July August September October November December);
      %say = (
        ready => $ms->("launch.ready 100"), first => $ms->("launch.first 100"), slow => $ms->("launch.ready 5000"),
        letter => $ms->("input.letter 100"), search => $ms->("input.search 5000"),
        share => $n{"launch.ready 100"}{p50} / 10, n => $n{"launch.ready 100"}{n}, version => $now->{version},
        mac => "$run->{machine}{name} with $run->{machine}{chip}", macos => $run->{machine}{macos} =~ s/ .*//r, date => $d + 0 . " $months[$m - 1] $y",
        progress => $gain ? sprintf("%s it took %.0f ms in the same test.", $was->{version} eq $now->{version} ? "Before the latest changes" : "In version $was->{version}", $gain->{before}) : "",
      );
      warn "Careful: the speed shown is that of commit $now->{commit}, and this Ding.dmg has another program in it.\n" if $now->{exe_sha256} ne $ENV{EXE};
    }
    s{<!-- speed\b[^\n]*\n(.*?)-->}{ $1 =~ s/\{(\w+)\}/$say{$1} \/\/ die "nothing to say for $1\n"/ger }gse
  ' "$out/index.html" "$out/sitemap.xml"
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
