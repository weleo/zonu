#!/bin/bash
# Puts every disk image that releases.json lists into DIR/downloads, and what the latest pointers name into
# DIR/Zonu.dmg and DIR/Zonu-Nightly.dmg: ./releases/fetch.sh DIR
# Try the local cache, the website and the configured GitHub release. Stop at the first file that isn't
# byte for byte what is recorded, so nothing else can ever be published.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/assets.sh"
list=${2:-$here/releases.json}
kept="${ZONU_RELEASES:-$HOME/.zonu-releases}/dmg"
out=${1:?Say where to: ./releases/fetch.sh DIR}

mkdir -p "$kept" "$out/downloads"
scratch=$(mktemp -d "$kept/.part.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
part=$scratch/download
jq -r '.releases[] | [.version, .url, .sizeBytes, .sha256], (select(.update) | [.version, .update.url, .update.sizeBytes, .update.sha256]) | @tsv' "$list" | while IFS=$'\t' read -r version url size sum; do
  file=$kept/${url##*/}
  if [ -f "$file" ] && ! matches "$file" "$size" "$sum"; then
    echo "$file isn't the Zonu $version that was recorded. Move it away and try again." >&2; exit 1
  fi
  if [ ! -f "$file" ] && recover "$part" "$url" "$size" "$sum"; then
    mv "$part" "$file"
  fi
  [ -f "$file" ] || { echo "Zonu $version is neither in $kept nor online with the recorded checksum. releases/README.md says what to do." >&2; exit 1; }
  cp "$file" "$out/downloads/"
done

for channel in stable:Zonu nightly:Zonu-Nightly; do
  url=$(jq -r --arg c "${channel%:*}" '.latest[$c] as $v | .releases[] | select(.version == $v) | .url' "$list")
  [ -z "$url" ] || cp "$out/downloads/${url##*/}" "$out/${channel#*:}.dmg"
done
