# Shared by release and deployment. This build cannot access a signing key.
verifier() {
  local tool=$1/update-key; shift
  if [ ! -x "$tool" ]; then swiftc -target arm64-apple-macosx15.0 tools/update_key.swift -o "$tool" 9>&- || return 1; fi
  "$tool" "$@"
}

# Keys in the source of the most recent update-capable app, including a withdrawn one.
# A key change on main alone must never redirect existing installations.
release_keys() { # LEDGER CHANNEL OUTPUT
  local source
  source=$(jq -er --arg c "$2" '[.releases[] | select(.channel == $c and .update)][0].commit // empty' "$1")
  [[ $source =~ ^[0-9a-f]{40}$ ]] || fail "Invalid source commit."
  git show "$source:releases/updates/$2.keys" > "$3"
}

# Only inspect a payload after verifying its signature. Compare all its bytes, down to
# the last newline, to the one the keeper would make from this ledger.
check_feed() { # SCRATCH CHANNEL KEYS FEED LEDGER
  verifier "$1" verify "$3" "$4" || fail "Invalid $2 feed signature."
  check_body "$2" "$4" "$5"
}

check_body() { # CHANNEL VERIFIED-FEED LEDGER
  local issued
  issued=$(tail -n +2 "$2" | jq -er '.issued')
  ZONU_RELEASES_FILE=$3 keeper feed "$1" "$issued" | cmp -s - <(tail -n +2 "$2") || fail "The $1 feed disagrees with releases.json."
}

has_updates() { jq -e --arg c "$2" 'any(.releases[]; .channel == $c and .update)' "$1" >/dev/null; }

# Check even withdrawn builds. A Mac may have missed every feed since installation.
# Before rehearsal compare the intended key. After signing verify the actual bytes.
check_installations() { # SCRATCH CHANNEL LEDGER EXCEPTIONS [SIGNED-FEED]
  local dir=$1 c=$2 pins=$1/installed.keys version source
  jq -r --arg c "$c" '.releases[] | select(.channel == $c and .update) | [.version,.commit] | @tsv' "$3" > "$dir/installed"
  : > "$dir/incompatible"
  while read -r version source; do
    [[ $source =~ ^[0-9a-f]{40}$ ]] || fail "Invalid source commit."
    git show "$source:releases/updates/$c.keys" > "$pins"
    verifier "$dir" keys "$pins"
    if [ -n "${5:-}" ]; then
      verifier "$dir" verify "$pins" "$5" 2>/dev/null && continue
    else
      grep -Fqx -f "$dir/selected.key" "$pins" && continue
    fi
    echo "Warning: $c $version cannot verify this feed." >&2
    printf '%s\n' "$version" >> "$dir/incompatible"
  done < "$dir/installed"
  LC_ALL=C sort "$dir/incompatible" > "$dir/needed"
  LC_ALL=C sort "$4" | cmp -s - "$dir/needed" ||
    fail "Use a common recovery key or name each incompatible $c version exactly once with --abandon=VERSION."
}

# A rehearsal signs the exact proposed payload with a throwaway pair. Only after
# the website rehearsal passes does the separate, reviewed signer get to see it.
plan_feed() {
  local now old
  [ "${ZONU_SIGN:--}" != - ] || fail "Use ZONU_SIGN to update the signed $channel feed."
  now=$(date +%s)
  release_keys "$ZONU_RELEASES_FILE" "$channel" "$trash/release.keys"
  verifier "$trash" keys "$trash/release.keys"
  if [ -f "$trash/app.keys" ]; then
    cmp -s "$trash/app.keys" <(printf '%s\n' "$(cat "$trash/release.keys")") || fail "The public keys changed."
  fi
  if [ -n "$recovery" ]; then tail -1 "$trash/release.keys"; else head -1 "$trash/release.keys"; fi > "$trash/selected.key"
  check_installations "$trash" "$channel" "$ZONU_RELEASES_FILE" "$trash/abandon"
  git show "$main:$list" > "$trash/before"
  if has_updates "$trash/before" "$channel"; then
    git show "$main:releases/updates/$channel.txt" > "$trash/previous"
    release_keys "$trash/before" "$channel" "$trash/previous.keys"
    check_feed "$trash" "$channel" "$trash/previous.keys" "$trash/previous" "$trash/before"
    old=$(tail -n +2 "$trash/previous" | jq -r .issued)
    [ "$now" -gt "$old" ] || fail "The feed's issue time must increase. Check the clock."
  fi
  keeper feed "$channel" "$now" > "$trash/payload"
  if [ -f "$trash/previous" ]; then
    jq -es '((.[0].withdrawn - .[1].withdrawn) == [])' <(tail -n +2 "$trash/previous") "$trash/payload" >/dev/null ||
      fail "Cannot drop a withdrawal from the recorded feed."
  fi
  verifier "$trash" summary "$channel" "$trash/payload"
  verifier "$trash" trial "$trash/payload" "$trash/trial.keys" "$trash/trial.txt"
  check_feed "$trash" "$channel" "$trash/trial.keys" "$trash/trial.txt" "$ZONU_RELEASES_FILE"
}

sign_feed() {
  local signer="$HOME/Applications/Zonu Update Key.app" rule keys=$trash/release.keys
  local team
  team=$(identity_team)
  rule=$(developer "$team")
  codesign --verify --strict -R="identifier \"nu.zo.update-key\" and $rule" "$signer" || fail "Check the signed Zonu Update Key app."
  if [ -n "$recovery" ]; then
    "$signer/Contents/MacOS/update-key" sign-recovery "$channel" "$keys" "$trash/payload" "$trash/feed" "$recovery"
  else
    "$signer/Contents/MacOS/update-key" sign "$channel" "$keys" "$trash/payload" "$trash/feed"
  fi
  # The finished app's pins must accept this signature.
  if [ -f "$trash/app.keys" ]; then keys=$trash/app.keys; fi
  check_feed "$trash" "$channel" "$keys" "$trash/feed" "$ZONU_RELEASES_FILE"
  cmp "$trash/payload" <(tail -n +2 "$trash/feed")
  check_installations "$trash" "$channel" "$ZONU_RELEASES_FILE" "$trash/abandon" "$trash/feed"
}
