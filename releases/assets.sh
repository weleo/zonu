# One published GitHub pre-release, set up by hand. All checkouts of the release
# account share the switch, even when the build cache is somewhere else.
assets_enabled() { [ -e "$HOME/.zonu-releases/github" ]; }

matches() {
  [ -f "$1" ] && [ "$(stat -f %z "$1")" = "$2" ] && [ "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$3" ]
}

github() { gh api --hostname github.com "$@" < /dev/null; }

# Every asset there is, one per line: its number, name, state, size and GitHub's own checksum.
listed_assets() {
  local release
  release=$(github repos/weleo/zonu/releases/tags/zonu-files --jq .id) && [[ $release =~ ^[0-9]+$ ]] &&
    github --paginate "repos/weleo/zonu/releases/$release/assets?per_page=100" \
      --jq '.[] | [.id, .name, .state, .size // 0, .digest // "none"] | map(tostring) | @tsv' ||
    { echo "Can't see what is stored on GitHub. Nothing was changed there. Run this again later." >&2; return 1; }
}

# Whether the checksum name is free. What has it already is never touched here, complete or not.
name_free() { # NAME SIZE SHA256 LIST
  local id name state size digest
  while IFS=$'\t' read -r id name state size digest; do
    [ "$name" = "$1" ] || continue
    if [ "$digest" = "sha256:$3" ]; then echo "$1 is complete on GitHub, but doesn't download correctly yet. Run this again later." >&2
    else echo "$1 is taken on GitHub by something incomplete or with other bytes ($state, $size of $2 bytes). It was left alone. Look at it, remove it by hand if it is broken, and run this again." >&2; fi
    return 1
  done <<< "$4"
}

# Gives a finished temporary upload its checksum name, after reading back all its bytes. An asset's bytes can't change
# under its number, so what gets the name is what was checked. Fails with 1 if there is none, and with 2 if renaming fails.
name_upload() { # SCRATCH SIZE SHA256 EXTENSION LIST
  local id name state size digest
  while IFS=$'\t' read -r id name state size digest; do
    [[ $name = upload-$3-*.$4 && $id =~ ^[0-9]+$ && $state = uploaded && $size = "$2" ]] || continue
    [ "$digest" = none ] || [ "$digest" = "sha256:$3" ] || continue
    github -H "Accept: application/octet-stream" "repos/weleo/zonu/releases/assets/$id" > "$1" && matches "$1" "$2" "$3" || continue
    github --method PATCH "repos/weleo/zonu/releases/assets/$id" -f "name=$3.$4" > /dev/null || return 2
    return 0
  done <<< "$5"
  return 1
}

# Uploads under a name of its own and renames that once it is verified. So an upload that breaks off never takes the
# checksum name. It is left there, and so is everything else: nothing here removes an asset.
store_asset() { # SCRATCH SIZE SHA256 EXTENSION FILE
  local name=$3.$4 list temporary code=0
  matches "$5" "$2" "$3" && check_lock && list=$(listed_assets) && name_free "$name" "$2" "$3" "$list" || return 1
  # An earlier run may have got as far as the upload.
  name_upload "$1" "$2" "$3" "$4" "$list" || code=$?
  if [ $code = 1 ]; then
    # Beside the copy in the scratch folder, and cleaned up with it.
    temporary=${5%/*}/upload-$3-$(uuidgen | tr A-F a-f).$4
    cp "$5" "$temporary" || return 1
    gh release upload zonu-files "$temporary" --repo github.com/weleo/zonu < /dev/null ||
      { echo "The upload of $name failed. Run this again." >&2; return 1; }
    list=$(listed_assets) && name_free "$name" "$2" "$3" "$list" || return 1
    code=0; name_upload "$1" "$2" "$3" "$4" "$list" || code=$?
  fi
  case $code in
    0) ;;
    1) echo "The upload of $name didn't arrive as it should. Run this again." >&2; return 1 ;;
    *) echo "$name is uploaded, but didn't get its name. Run this again." >&2; return 1 ;;
  esac
}

# Without a file to store it only downloads. Read back the public bytes before recording.
asset() { # OUTPUT SIZE SHA256 EXTENSION [FILE TO STORE]
  local code name=$3.$4 url
  [[ $3 =~ ^[0-9a-f]{64}$ && ( $4 = dmg || $4 = aar ) ]] || return 1
  url=https://github.com/weleo/zonu/releases/download/zonu-files/$name
  code=$(curl -q -sSL --proto '=https' --max-time 300 -o "$1" -w '%{http_code}' "$url") || return 1
  if [ "$code" = 200 ] && matches "$1" "$2" "$3"; then return 0; fi
  [ -n "${5:-}" ] || return 1
  case $code in 200|404) ;; *) echo "GitHub answers $code for $name." >&2; return 1 ;; esac
  store_asset "$1" "$2" "$3" "$4" "$5" || return 1
  curl -q -fsSL --proto '=https' --max-time 300 -o "$1" "$url" && matches "$1" "$2" "$3" ||
    { echo "$name is stored, but GitHub doesn't serve these bytes yet. Run this again later." >&2; return 1; }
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
