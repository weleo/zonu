#!/bin/bash
# Puts every disk image that releases.json lists into DIR/downloads, and what the latest pointers name into
# DIR/Zonu.dmg and DIR/Zonu-Nightly.dmg: ./releases/fetch.sh DIR
# They come from ~/.zonu-releases/dmg, or from the website if they aren't there. Stops at the first one that isn't
# byte for byte what is recorded, so nothing else can ever be published.
set -euo pipefail
list="$(cd "$(dirname "$0")" && pwd)/releases.json"
list=${2:-$list}
kept="${ZONU_RELEASES:-$HOME/.zonu-releases}/dmg"
out=${1:?Say where to: ./releases/fetch.sh DIR}

matches() { [ -f "$1" ] && [ "$(stat -f %z "$1")" = "$2" ] && [ "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$3" ]; }

mkdir -p "$kept" "$out/downloads"
part=$(mktemp "$kept/.part.XXXXXX")
trap 'rm -f "$part"' EXIT
jq -r '.releases[] | [.version, .url, .sizeBytes, .sha256], (select(.update) | [.version, .update.url, .update.sizeBytes, .update.sha256]) | @tsv' "$list" | while IFS=$'\t' read -r version url size sum; do
  file=$kept/${url##*/}
  if [ -f "$file" ] && ! matches "$file" "$size" "$sum"; then
    echo "$file isn't the Zonu $version that was recorded. Move it away and try again." >&2; exit 1
  fi
  if [ ! -f "$file" ] && curl -fs --max-time 300 -o "$part" "$url" && matches "$part" "$size" "$sum"; then cp "$part" "$file.part"; mv "$file.part" "$file"; fi
  [ -f "$file" ] || { echo "Zonu $version is neither in $kept nor online with the recorded checksum. releases/README.md says what to do." >&2; exit 1; }
  cp "$file" "$out/downloads/"
done

for channel in stable:Zonu nightly:Zonu-Nightly; do
  url=$(jq -r --arg c "${channel%:*}" '.latest[$c] as $v | .releases[] | select(.version == $v) | .url' "$list")
  [ -z "$url" ] || cp "$out/downloads/${url##*/}" "$out/${channel#*:}.dmg"
done
