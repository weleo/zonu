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
  local issued
  verifier "$1" verify "$3" "$4" || fail "Invalid $2 feed signature."
  issued=$(tail -n +2 "$4" | jq -er '.issued')
  ZONU_RELEASES_FILE=$5 keeper feed "$2" "$issued" | cmp -s - <(tail -n +2 "$4") || fail "The $2 feed disagrees with releases.json."
}

has_updates() { jq -e --arg c "$2" 'any(.releases[]; .channel == $c and .update)' "$1" >/dev/null; }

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
  # The finished app's pins and the preceding generation must both accept this signature.
  if [ -f "$trash/app.keys" ]; then keys=$trash/app.keys; fi
  check_feed "$trash" "$channel" "$keys" "$trash/feed" "$ZONU_RELEASES_FILE"
  cmp "$trash/payload" <(tail -n +2 "$trash/feed")
  if [ -f "$trash/previous.keys" ]; then
    verifier "$trash" verify "$trash/previous.keys" "$trash/feed" || fail "Existing copies cannot verify this signature. Use the common recovery key."
  fi
}
