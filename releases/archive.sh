# Sourced by release.sh. The archive always has exactly one top-level directory, app.
# -D includes that directory. -d would also write an entry whose path is empty.
tree_size() {
  find "$1" -exec stat -f '%HT %z %l' {} + | awk '
    /^Directory / { next }
    /^Regular File / && $4 == 1 { bytes += $3; next }
    { bad = 1 }
    END {
      if (bad || NR > 4096 || bytes < 1 || bytes > 134217728) exit 1
      print bytes, NR
    }' || fail "The app contains links, special files or too much data."
}

# Validate the actual archive headers as well as the source and extracted trees.
archive_size() {
  [ "$(stat -f %z "$1")" -le 33554432 ] || fail "The archive exceeds 32 MiB."
  aa list -i "$1" -list-format json | jq -er '
    select(length > 0 and length <= 4096 and (map(.PAT) | unique | length) == length)
    | select(any(.[]; .TYP == "D" and .PAT == "app"))
    | select(all(.[];
        (.TYP == "D" or (.TYP == "F" and .DAT >= 0)) and
        (.PAT == "app" or (.PAT | startswith("app/"))) and
        (.PAT | split("/") | all(. != "" and . != "." and . != "..")) and
        (.MOD >= 0 and .MOD <= 511) and
        ((keys - ["TYP","PAT","MOD","CTM","MTM","BTM","DAT"]) | length == 0)))
    | (map(.DAT // 0) | add) as $bytes | select($bytes > 0 and $bytes <= 134217728)
    | "\($bytes) \(length)"' || fail "Invalid Apple Archive."
}

pack_update() { # APP ARCHIVE
  local size
  size=$(tree_size "$1")
  cp -R "$1" "$trash/app"
  aa archive -D "$trash/app" -o "$2" -a lzfse -exclude-field uid,gid,acl,xat,flg
  [ "$(archive_size "$2")" = "$size" ] || fail "The archive doesn't contain the whole app."
  jq -n --arg url "$site/downloads/${2##*/}" --arg sha "$(sum_of "$2")" --argjson size "$(stat -f %z "$2")" \
    --argjson bytes "${size% *}" --argjson entries "${size#* }" --argjson time "$(plutil -extract ZonuBuildTime raw -expect string "$1/Contents/Info.plist")" \
    '{url:$url, sizeBytes:$size, sha256:$sha, unpacked:$bytes, entries:$entries, buildTime:$time}' > "$trash/update.json"
}

# Only an Apple Developer ID Application certificate for this team.
developer() {
  [[ $1 =~ ^[A-Z0-9]{10}$ ]] || fail "Expected a ten-character Developer ID team."
  echo "anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = \"$1\""
}

identity_team() {
  [[ ${ZONU_SIGN:-} =~ \(([A-Z0-9]{10})\)$ ]] || fail "Use the full Developer ID Application name ending in (TEAMID)."
  echo "${BASH_REMATCH[1]}"
}

check_code() { # APP or LIBRARY TEAM
  local info rule
  rule=$(developer "$2")
  codesign --verify --strict --deep -R="$rule" "$1" || fail "Wrong Developer ID signature."
  info=$(codesign -dvv "$1" 2>&1)
  grep -q "^TeamIdentifier=$2$" <<< "$info" || fail "Wrong update team."
  grep -qE 'flags=0x[0-9a-f]+\(([a-z-]+,)*runtime[,)]' <<< "$info" || fail "Missing hardened runtime."
  grep -q '^Timestamp=' <<< "$info" || fail "Missing Apple timestamp."
  codesign -d --entitlements - "$1" > "$trash/rights" 2>"$trash/code.log" || fail "Cannot inspect entitlements."
  [ ! -s "$trash/rights" ] || fail "The updater and app must have no entitlements."
}

check_archive() {
  local archive=${1%.dmg}.aar expected dest="$trash/unpacked/$name.app" lib team root
  is "Archive size" "$(stat -f %z "$archive")" "$(fact .update.sizeBytes)"
  is "Archive SHA-256" "$(sum_of "$archive")" "$(fact .update.sha256)"
  expected="$(fact .update.unpacked) $(fact .update.entries)"
  is "Archive bytes and entries" "$(archive_size "$archive")" "$expected"
  mkdir "$trash/unpacked"
  aa extract -i "$archive" -d "$trash/unpacked" -exclude-field uid,gid,acl,xat,flg
  mv "$trash/unpacked/app" "$dest"
  is "Unpacked bytes and entries" "$(tree_size "$dest")" "$expected"
  is "Disk image bytes and entries" "$(tree_size "$app")" "$expected"
  diff -qr "$app" "$dest" || fail "The archive and disk image differ."
  # Compare file modes too. diff ignores a lost executable bit.
  for root in "$app" "$dest"; do
    (cd "$root" && find . -exec stat -f '%Sp %N' {} + | LC_ALL=C sort) > "$trash/modes"
    if [ "$root" = "$app" ]; then mv "$trash/modes" "$trash/original"; else cmp "$trash/original" "$trash/modes"; fi
  done
  team=$(plist ZonuUpdateTeam)
  if [ -n "${ZONU_SIGN:-}" ]; then is Team "$team" "$(identity_team)"; fi
  is "Minimum macOS" "$(plist LSMinimumSystemVersion)" 15.0
  is "Build time" "$(plutil -extract ZonuBuildTime raw -expect string "$dest/Contents/Info.plist")" "$(fact .update.buildTime)"
  [[ $(fact .update.buildTime) =~ ^[1-9][0-9]{0,9}$ ]] && [ "$(fact .update.buildTime)" -le "$(date +%s)" ] || fail "Invalid build clock."
  printf '%s\n%s\n' "$(plist ZonuUpdateKey)" "$(plist ZonuRecoveryKey)" > "$trash/app.keys"
  verifier "$trash" keys "$trash/app.keys"
  [ "$(git show "$commit:releases/updates/$channel.keys")" = "$(cat "$trash/app.keys")" ] || fail "The app has different public keys."
  lib="$dest/Contents/Frameworks/libzonu-update-$(fact .build).dylib"
  check_code "$dest" "$team"
  check_code "$lib" "$team"
  is "Library processor" "$(lipo -archs "$lib")" arm64
  is "Library deployment target" "$(vtool -show-build "$lib" | awk '$1 == "minos" { print $2 }')" 15.0
  nm -gU "$lib" > "$trash/symbols"
  # Inspect literals, excluding the certificate chain (it contains HTTP URLs).
  otool -v -s __TEXT __cstring "$lib" > "$trash/strings"
  if grep -Eq '_up_die$|_zonu_up_die$' "$trash/symbols" || grep -Ei '127[.]0[.]0[.]1|localhost|http://' "$trash/strings" >/dev/null ||
     plutil -extract NSAppTransportSecurity xml1 -o - "$dest/Contents/Info.plist" >/dev/null 2>&1; then fail "Trial update code or network exceptions."; fi
  # Releases from before sync have no library for it.
  lib="$dest/Contents/Frameworks/libzonu-sync-$(fact .build).dylib"
  if [ -e "$lib" ]; then
    check_code "$lib" "$team"
    is "Processor of the sync library" "$(lipo -archs "$lib")" arm64
    # The one for trials also speaks to this Mac without TLS.
    otool -v -s __TEXT __cstring "$lib" > "$trash/strings"
    if grep -E '127[.]0[.]0[.]1|localhost' "$trash/strings" >/dev/null; then fail "The sync library is the one for trials."; fi
  fi
  if [ -z "$unsent" ]; then
    xcrun stapler validate "$dest" || fail "The archived app has no ticket."
    spctl --assess --type execute -vv "$dest" > "$trash/assessment" 2>&1 &&
      grep -q '^source=Notarized Developer ID$' "$trash/assessment" || fail "macOS rejected the archived app."
  fi
}
