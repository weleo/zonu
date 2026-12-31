# One published GitHub pre-release, set up by hand. All checkouts of the release
# account share the switch, even when the build cache is somewhere else.
assets_enabled() { [ -e "$HOME/.zonu-releases/github" ]; }

matches() {
  [ -f "$1" ] && [ "$(stat -f %z "$1")" = "$2" ] && [ "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$3" ]
}

github() { gh api --hostname github.com "$@" < /dev/null; }

# Makes room for an upload if an earlier one of ours broke off and left its name taken. A complete asset must never go,
# so everything has to hold: GitHub says we uploaded it, it is shorter than our file, and what is there is how our file
# begins, or nothing at all. If its state is "starter", an upload that never finished, it also hasn't changed for ten
# minutes: GitHub may still be finishing one after gh has given up, and our lock says nothing about that.
# GitHub can't delete on a condition. So it is read again by its number right before, and has to be exactly the same.
# Anything else stays, and this fails.
clear_broken() { # SCRATCH SIZE SHA256 FILE
  local name=$3.${4##*.} release found id state size digest owner changed me now
  local facts='[.id, .state, .size, .digest // "none", .uploader.login // "nobody", .updated_at, .name] | map(tostring) | @tsv'
  left() { echo "$name on GitHub: $1 Nothing was removed." >&2; return 1; }
  matches "$4" "$2" "$3" && check_lock || return 1
  release=$(github repos/weleo/zonu/releases/tags/zonu-files --jq .id) && [[ $release =~ ^[0-9]+$ ]] &&
    found=$(github --paginate "repos/weleo/zonu/releases/$release/assets?per_page=100" --jq ".[] | select(.name == \"$name\") | $facts") ||
    { left "Can't see whether an earlier upload left something there. Run this again later."; return 1; }
  [ -n "$found" ] || return 0
  IFS=$'\t' read -r id state size digest owner changed now <<< "$found"
  [[ $found != *$'\n'* && $id =~ ^[0-9]+$ && $size =~ ^[0-9]+$ ]] || { left "Its answer makes no sense."; return 1; }
  [ "$digest" != "sha256:$3" ] || { left "It is complete there, but doesn't download correctly yet. Run this again later."; return 1; }
  me=$(github user --jq .login) && [ -n "$me" ] || { left "Can't see who is signed in."; return 1; }
  [ "$owner" = "$me" ] || { left "It is incomplete or has other bytes, and $owner uploaded it, not $me. Look at it first."; return 1; }
  [ "$size" -lt "$2" ] || { left "It isn't shorter than our file, so it may be complete. Look at it first."; return 1; }
  case $state in
    starter)
      changed=$(date -j -u -f %Y-%m-%dT%H:%M:%SZ "$changed" +%s 2>/dev/null) && [ "$(($(date +%s) - changed))" -ge 600 ] ||
        { left "Its upload may still be finishing. Run this again in ten minutes."; return 1; } ;;
    uploaded) ;;
    *) left "Its state is \"$state\", which isn't known here. Look at it first."; return 1 ;;
  esac
  # An empty unfinished one has nothing to download. An empty finished one has to arrive empty.
  if [ "$state $size" != "starter 0" ]; then
    github -H "Accept: application/octet-stream" "repos/weleo/zonu/releases/assets/$id" > "$1" && [ "$(stat -f %z "$1")" = "$size" ] ||
      { left "It is too short, but can't be read whole to compare it. Run this again later."; return 1; }
    # head -c 0 is an error on macOS.
    [ "$size" = 0 ] || head -c "$size" "$4" | cmp -s - "$1" ||
      { left "It is too short, but isn't the beginning of our file. Look at it first."; return 1; }
  fi
  now=$(github "repos/weleo/zonu/releases/assets/$id" --jq "$facts") && [ "$now" = "$found" ] ||
    { left "It changed just now, or can't be read again. Run this again later."; return 1; }
  github --method DELETE "repos/weleo/zonu/releases/assets/$id" > /dev/null || { echo "GitHub didn't remove $name. Run this again." >&2; return 1; }
  echo "Removed our incomplete upload of $name from GitHub ($state, $size of $2 bytes)." >&2
}

# Never replaces a complete asset. Without a file to store it only downloads. Read back the public bytes before recording.
asset() { # OUTPUT SIZE SHA256 EXTENSION [FILE TO STORE]
  local code name=$3.$4 url
  [[ $3 =~ ^[0-9a-f]{64}$ && ( $4 = dmg || $4 = aar ) ]] || return 1
  url=https://github.com/weleo/zonu/releases/download/zonu-files/$name
  code=$(curl -q -sSL --proto '=https' --max-time 300 -o "$1" -w '%{http_code}' "$url") || return 1
  if [ "$code" = 200 ] && matches "$1" "$2" "$3"; then return 0; fi
  [ -n "${5:-}" ] || return 1
  case $code in 200|404) ;; *) echo "GitHub answers $code for $name." >&2; return 1 ;; esac
  clear_broken "$1" "$2" "$3" "$5" || return 1
  gh release upload zonu-files "$5" --repo github.com/weleo/zonu </dev/null ||
    { echo "The upload of $name failed. Run this again: it removes what is certainly left of our upload." >&2; return 1; }
  curl -q -fsSL --proto '=https' --max-time 300 -o "$1" "$url" && matches "$1" "$2" "$3" ||
    { echo "$name was uploaded, but GitHub doesn't serve these bytes yet. Run this again later." >&2; return 1; }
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
