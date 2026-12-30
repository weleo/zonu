# Sourced by site/deploy.sh. Never asks for a private key. Even when old pages are
# retained, both feeds and every archive come from the proposed record.

# The operator confirms the exact parent of the withdrawal, both in rehearsal
# and after recording it. Reproduce that one change from the last deployment.
confirm_withdrawal() { # COMMIT CHANNEL VERSION
  local base c cache=$store/online
  base=$(main_commit <<< "$1") && [ "$base" = "$(git rev-parse "$at^")" ] &&
    { [ "$base" = "$(git rev-parse origin/main)" ] || [ "$at" = "$(git rev-parse origin/main)" ]; } ||
    fail "Confirm the main commit immediately before this withdrawal."
  git show "$base:$list" > "$work/before.json"
  cmp -s "$work/before.json" "$cache/releases.json" || fail "Cached release list differs from the confirmed commit."
  for c in stable nightly; do
    if has_updates "$work/before.json" "$c"; then
      git show "$base:releases/updates/$c.txt" | cmp -s - "$cache/updates/$c.txt" ||
        fail "Cached $c feed differs from the confirmed commit."
    fi
  done
  ZONU_RELEASES_FILE=$work/before.json keeper yank "$2" "$3" | grep '^from=' >/dev/null &&
    cmp -s "$work/before.json" "$work/releases.json" || fail "Expected only the confirmed withdrawal."
  echo "Warning: using the confirmed cached release list for this withdrawal." >&2
}

compare_feed() { # CHANNEL CURRENT OLD OLD-LIST [live]
  local oldkeys=$work/old.keys recorded=$work/main-$1.txt issued ledger=$4
  [ -f "$3" ] || return 0
  if [ "${5:-}" = live ]; then
    if [ ! -f "$2" ]; then
      echo "Warning: omitting unexpected live $1 feed. This channel has no recorded feed." >&2
      unexpected_feed=1
      return 0
    fi
    # Main has already passed signature, ledger and withdrawal checks.
    cmp -s "$3" "$recorded" && return 0
    if [ -f "$recorded" ] && ! has_updates "$4" "$1"; then ledger=$work/main.json; fi
  fi
  [ -f "$2" ] && [ -f "$4" ] || fail "Cannot remove the $1 update feed."
  release_keys "$ledger" "$1" "$oldkeys"
  verifier "$work" keys "$oldkeys"
  if ! verifier "$work" verify "$oldkeys" "$3"; then
    [ "${5:-}" = live ] || fail "Invalid recorded $1 feed signature."
    echo "Warning: invalid live $1 feed signature. Checking the last deployment and GitHub's main for repair." >&2
    return 0
  fi
  # A replay can predate the live ledger. Compare it with verified main, never
  # with a later candidate being rehearsed for a withdrawal.
  if [ "${5:-}" = live ] && [ -f "$recorded" ]; then
    issued=$(tail -n +2 "$3" | jq -er .issued)
    [[ $issued =~ ^[0-9]+$ ]] && [ "$issued" -lt "$(tail -n +2 "$recorded" | jq -er .issued)" ] ||
      fail "Stale $1 feed: live is newer than main or differs at the same issue time."
    jq -es '((.[0].withdrawn - .[1].withdrawn) == [])' \
      <(tail -n +2 "$3") <(tail -n +2 "$recorded") >/dev/null || fail "Missing $1 withdrawals on main."
    if ! cmp -s "$3" "$store/online/updates/$1.txt"; then
      echo "Warning: live $1 feed is older than main. Repairing from the verified record." >&2
    fi
    return 0
  fi
  check_body "$1" "$3" "$4"
  cmp -s "$2" "$3" && return 0
  jq -es '.[1].issued > .[0].issued and ((.[0].withdrawn - .[1].withdrawn) == [])' \
    <(tail -n +2 "$3") <(tail -n +2 "$2") >/dev/null || fail "Stale $1 feed or missing withdrawals."
}

deploy_updates() {
  local c path keys feed expires now file size sum
  unexpected_feed=
  now=$(date +%s)
  git show "origin/main:$list" > "$work/main.json"
  # Check the assembled site as well, including when stamp.sh came from older pages.
  jq -r '.releases[] | select(.update) | .update | [(.url | split("/") | last), .sizeBytes, .sha256] | @tsv' "$work/releases.json" > "$work/archives"
  while read -r file size sum; do
    path=$built/downloads/$file
    [ -f "$path" ] && [ ! -L "$path" ] && [ "$(stat -f %z "$path")" = "$size" ] && [ "$(sum_of "$path")" = "$sum" ] ||
      fail "Missing or changed update archive $file."
  done < "$work/archives"
  rm -rf "$built/updates"
  mkdir -p "$work/live/updates"
  for c in stable nightly; do
    path=updates/$c.txt
    feed=$built/$path
    online "$path" "$work/live/$path"
    if has_updates "$work/releases.json" "$c"; then
      mkdir -p "$built/updates"
      keys=$work/$c.keys
      release_keys "$work/releases.json" "$c" "$keys"
      verifier "$work" keys "$keys"
      if [ "$trial_channel" = "$c" ]; then
        keys=$trial_dir/trial.keys
        cp "$trial_dir/trial.txt" "$feed"
      else
        git show "$at:releases/$path" > "$feed" || fail "Missing $c update feed."
      fi
      check_feed "$work" "$c" "$keys" "$feed" "$work/releases.json"
      if [ "$trial_channel" != "$c" ]; then
        git log -1 --format=%B "$at" -- "releases/$path" | sed -n "s/^Zonu-Abandon-$c: //p" > "$work/abandon"
        check_installations "$work" "$c" "$work/releases.json" "$work/abandon" "$feed"
      fi
      expires=$(tail -n +2 "$feed" | jq -r .expires)
      [ "$(tail -n +2 "$feed" | jq -r .issued)" -le "$now" ] || fail "The $c feed is from the future."
      if [ "$expires" -le "$((now + 14 * 86400))" ]; then
        echo "Warning: renew the $c feed. It expires within 14 days or has expired." >&2
        if [ "$expires" -le "$now" ] && ! cmp -s "$feed" "$work/live/$path"; then fail "Expired $c feed."; fi
      fi
    elif git cat-file -e "$at:releases/$path" 2>/dev/null; then
      fail "Unexpected $c feed without signed releases."
    fi
    # Only the network copy can be repaired. Both local records must still verify,
    # even on a new machine with no cached deployment or a rehearsal of an older commit.
    if has_updates "$work/main.json" "$c"; then
      git show "origin/main:releases/$path" > "$work/main-$c.txt"
      compare_feed "$c" "$feed" "$work/main-$c.txt" "$work/main.json"
    fi
    compare_feed "$c" "$feed" "$store/online/$path" "$store/online/releases.json"
    compare_feed "$c" "$feed" "$work/live/$path" "$prior" live
  done
  if [ -f "$work/stable.keys" ] && [ -f "$work/nightly.keys" ]; then
    [ "$(awk '1' "$work"/{stable,nightly}.keys | sort -u | wc -l)" -eq 4 ] || fail "The channels must use different keys."
  fi
}
