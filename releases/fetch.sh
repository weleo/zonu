#!/bin/bash
# Puts every disk image that releases.json lists into DIR/downloads, and what the latest pointers name into
# DIR/Ding.dmg and DIR/Ding-Nightly.dmg: ./releases/fetch.sh DIR
# They come from ~/.ding-releases/dmg, or from the website if they aren't there. Stops at the first one that isn't
# byte for byte what is recorded, so nothing else can ever be published.
set -euo pipefail
list="$(cd "$(dirname "$0")" && pwd)/releases.json"
kept="${DING_RELEASES:-$HOME/.ding-releases}/dmg"
site=https://ding-gules.vercel.app
out=${1:?Say where to: ./releases/fetch.sh DIR}

matches() { [ -f "$1" ] && [ "$(stat -f %z "$1")" = "$2" ] && [ "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$3" ]; }

mkdir -p "$kept" "$out/downloads"
part=$(mktemp "$kept/.part.XXXXXX")
trap 'rm -f "$part"' EXIT
jq -r '.releases[] | [.version, .url, .sizeBytes, .sha256] | @tsv' "$list" | while IFS=$'\t' read -r version url size sum; do
  file=$kept/${url##*/}
  if [ -f "$file" ] && ! matches "$file" "$size" "$sum"; then
    echo "$file isn't the Ding $version that was recorded. Move it away and try again." >&2; exit 1
  fi
  # 0.1.0 was online as Ding.dmg before it had an address of its own.
  for from in "$url" "$site/Ding.dmg"; do
    [ -f "$file" ] && break
    if curl -fs --max-time 300 -o "$part" "$from" && matches "$part" "$size" "$sum"; then cp "$part" "$file.part"; mv "$file.part" "$file"; fi
  done
  [ -f "$file" ] || { echo "Ding $version is neither in $kept nor online with the recorded checksum. releases/README.md says what to do." >&2; exit 1; }
  cp "$file" "$out/downloads/"
done

for channel in stable:Ding nightly:Ding-Nightly; do
  url=$(jq -r --arg c "${channel%:*}" '.latest[$c] as $v | .releases[] | select(.version == $v) | .url' "$list")
  [ -z "$url" ] || cp "$out/downloads/${url##*/}" "$out/${channel#*:}.dmg"
done
