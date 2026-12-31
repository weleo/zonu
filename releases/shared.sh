# What release.sh, site/deploy.sh and nightly/run.sh have in common. They source it in Zonu's folder.
list=releases/releases.json
store=${ZONU_RELEASES:-$HOME/.zonu-releases}

# One publishing account on one Mac. Cache overrides must never split the lock.
# Keep the file in place. The kernel releases it when the last owner closes fd 9.
lock() {
  local dir=$HOME/.zonu-releases
  if [ -z "${ZONU_PUBLISH_LOCK:-}" ]; then
    [[ $HOME = /* ]] && mkdir -p "$dir" && [ ! -L "$dir/lock" ] &&
      { [ ! -e "$dir/lock" ] || [ -f "$dir/lock" ]; } &&
      exec 9>> "$dir/lock" || { echo "Cannot open the publishing lock." >&2; exit 1; }
    ZONU_PUBLISH_LOCK=$(stat -f %d:%i <&9) || exit 1
    export ZONU_PUBLISH_LOCK
  fi
  check_lock
}

# A nested publisher must still have that same open file, not just a variable.
# lockf on an inherited descriptor confirms ownership without unlocking it.
check_lock() {
  local held current
  held=$(stat -f %d:%i <&9) && current=$(stat -f %d:%i "$HOME/.zonu-releases/lock") &&
    [ -n "$held" ] && [ "$held" = "$ZONU_PUBLISH_LOCK" ] && [ "$held" = "$current" ] ||
    { echo "Lost the publishing lock." >&2; exit 1; }
  /usr/bin/lockf -s -t 0 9 || { echo "Cannot lock. Another release or deployment may be at work." >&2; exit 1; }
}

# Read one full commit ID, with or without a final newline. Check the whole input
# before the shell strips line endings, and the object itself before checking ancestry.
main_commit() {
  local id
  id=$(jq -Rser 'select(test("\\A[0-9a-f]{40}\\n?\\z"))') || return 1
  [ "$(git cat-file -t "$id" 2>/dev/null)" = commit ] || return 1
  git merge-base --is-ancestor "$id" origin/main || return 1
  echo "$id"
}

# Says why this folder isn't main as GitHub has it, if it isn't. Being behind by nothing but recorded releases is fine:
# the list is always taken from GitHub's main, never from this folder.
not_main() {
  git merge-base --is-ancestor HEAD origin/main || { echo "There are commits here that aren't on GitHub's main."; return; }
  git diff --quiet HEAD origin/main -- . ":!$list" ":!releases/updates/*.txt" || { echo "This isn't the newest main. Pull first."; return; }
  [ -z "$(git status --porcelain)" ] || echo "There are changes that aren't committed."
}

# Puts the files of a commit into an empty folder. Not through a pipe: tar stops reading at the end mark, and if git is
# still writing the padding after it, git dies of SIGPIPE. With pipefail that ended everything without a word.
unpack() { # COMMIT FOLDER
  git archive --format=tar -o "$2.tar" "$1" || { echo "Git can't pack the files of ${1:0:7}, see above." >&2; return 1; }
  tar -xf "$2.tar" -C "$2" || { echo "The files of ${1:0:7} can't be unpacked into $2, see above." >&2; return 1; }
  rm "$2.tar"
}

# Reads and changes the list in ZONU_RELEASES_FILE. 9>&- so that nothing Blood leaves running can keep the lock.
keeper() { ZONU_RELEASES_FILE=$ZONU_RELEASES_FILE blood run zonu.release.main -- "$@" 9>&-; }
sum_of() { shasum -a 256 "$1" | cut -d ' ' -f 1; }
