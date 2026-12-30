# One published GitHub pre-release, set up by hand. All checkouts of the release
# account share the switch, even when the build cache is somewhere else.
assets_enabled() { [ -e "$HOME/.zonu-releases/github" ]; }

matches() {
  [ -f "$1" ] && [ "$(stat -f %z "$1")" = "$2" ] && [ "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$3" ]
}

# A retry after a partial upload must never replace an asset. Only a definite
# 404 allows a new upload. Read back the public bytes before recording.
asset() { # OUTPUT SIZE SHA256 EXTENSION [FILE TO STORE]
  local code name=$3.$4 url
  [[ $3 =~ ^[0-9a-f]{64}$ && ( $4 = dmg || $4 = aar ) ]] || return 1
  url=https://github.com/weleo/zonu/releases/download/zonu-files/$name
  code=$(curl -q -sSL --proto '=https' --max-time 300 -o "$1" -w '%{http_code}' "$url") || return 1
  if [ "$code" = 404 ] && [ -n "${5:-}" ]; then
    gh release upload zonu-files "$5" --repo github.com/weleo/zonu </dev/null || return 1
    curl -q -fsSL --proto '=https' --max-time 300 -o "$1" "$url" || return 1
  else
    [ "$code" = 200 ] || return 1
  fi
  matches "$1" "$2" "$3"
}

save_assets() { # NEW ENTRY, LOCAL COPIES, SCRATCH
  local url size sum name
  assets_enabled || return 0
  jq -er '., (.update // empty) | [.url, .sizeBytes, .sha256] | @tsv' "$1" > "$3/assets" || return 1
  while IFS=$'\t' read -r url size sum; do
    name=$sum.${url##*.}
    cp "$2/${url##*/}" "$3/$name" && matches "$3/$name" "$size" "$sum" &&
      asset "$3/download" "$size" "$sum" "${url##*.}" "$3/$name" || return 1
  done < "$3/assets"
}

recover() { # OUTPUT URL SIZE SHA256
  if curl -fs --max-time 300 -o "$1" "$2" && matches "$1" "$3" "$4"; then return 0; fi
  assets_enabled && asset "$1" "$3" "$4" "${2##*.}"
}
