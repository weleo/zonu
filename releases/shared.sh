# What release.sh, site/deploy.sh and nightly/run.sh have in common. They source it in Zonu's folder.
list=releases/releases.json
store=${ZONU_RELEASES:-$HOME/.zonu-releases}
export ZONU_LOCK=${ZONU_LOCK:-$store/lock}

# One release or deployment at a time, the website alone included. The lock goes away with the process that has it,
# however that ends. Whoever is called by its owner gets it along with file 9.
lock() {
  mkdir -p "$(dirname "$ZONU_LOCK")"
  touch "$ZONU_LOCK"
  if [ "$({ stat -f %d:%i <&9; } 2>/dev/null)" != "$(stat -f %d:%i "$ZONU_LOCK")" ]; then exec 9>> "$ZONU_LOCK"; fi
  /usr/bin/lockf -s -t 0 9 || { echo "Another release or deployment is at work." >&2; exit 1; }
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

# Reads and changes the list in ZONU_RELEASES_FILE. 9>&- so that nothing Blood leaves running can keep the lock.
keeper() { ZONU_RELEASES_FILE=$ZONU_RELEASES_FILE blood run zonu.release.main -- "$@" 9>&-; }
sum_of() { shasum -a 256 "$1" | cut -d ' ' -f 1; }
