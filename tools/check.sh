#!/bin/bash
# The everyday checks in one go, side by side: ./tools/check.sh
# `./tools/check.sh COMMIT` tries what main would be with that commit or branch merged into it. Main is origin/main as it
# was last fetched. The copy for it is build/check, always the same one: Blood keeps what it knows for each folder, so
# a new one every time would start from nothing and leave hundreds of MB behind. Nothing else in this folder changes.
# Says one line for each part that is fine, and everything Blood said about one that isn't. Ends with 1 if there is any.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
[ $# -le 1 ] && [[ ${1:-} != -* ]] || { echo "usage: ./tools/check.sh [COMMIT]" >&2; exit 2; }

box=$(mktemp -d) || exit 1
jobs=()
# Whoever stops this also stops what it started, before its folder goes.
clean() { trap - EXIT; [ ${#jobs[@]} = 0 ] || kill "${jobs[@]}" 2>/dev/null; wait 2>/dev/null; rm -rf "$box"; }
trap clean EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
mkdir "$box/stable" "$box/nightly" || exit 1
# Never anybody's own to-dos.
export ZONU_HOME=$box/stable ZONU_NIGHTLY_HOME=$box/nightly

if [ -n "${1:-}" ]; then
  commit=$(git rev-parse --verify --quiet "$1^{commit}") || { echo "There is no commit $1 here. Fetch it first." >&2; exit 2; }
  main=$(git rev-parse --verify --quiet "origin/main^{commit}") || { echo "There is no origin/main here. Fetch it first." >&2; exit 2; }
  git merge-tree --write-tree --name-only "$main" "$commit" > "$box/merge" 2>&1 ||
    { echo "${commit:0:7} doesn't merge into main ${main:0:7}:"; sed -n '2,/^$/p' "$box/merge" | sed '/^$/d; s/^/  /'; exit 1; }
  # One at a time in there. The lock goes with this process, however it ends.
  mkdir -p build && exec 9>> build/check.lock || exit 1
  /usr/bin/lockf -s -t 0 9 || { echo "Another check of a commit is at work in build/check." >&2; exit 2; }
  # Emptied and not made anew: Blood knows it by its number on the disk, not only by its name.
  mkdir -p build/check && find build/check -mindepth 1 -delete || exit 1
  git archive --format=tar -o "$box/tar" "$(head -n 1 "$box/merge")" && tar -xf "$box/tar" -C build/check || exit 1
  echo "main ${main:0:7} with ${commit:0:7}"
  cd build/check || exit 1
fi

run() { # WHAT: its exit code and how long it took, beside what it said
  local code=0 began=$SECONDS
  blood "$1" > "$box/$1.log" 2>&1 9>&- & local blood=$!
  trap 'kill $blood 2>/dev/null; wait $blood 2>/dev/null; exit 143' TERM
  wait $blood || code=$?
  echo "$code $((SECONDS - began))" > "$box/$1.end"
}
for part in check lint test; do run $part & jobs+=($!); done
wait
jobs=()

bad=0
for part in check lint test; do
  read -r code seconds 2>/dev/null < "$box/$part.end" || { code=1 seconds='?'; }
  if [ "$code" = 0 ] && [ $part = lint ] && ! grep -q '^ok: 0 lint findings' "$box/lint.log"; then code=1; fi
  if [ "$code" = 0 ]; then echo "$part: $(tail -n 1 "$box/$part.log") ($seconds s)"; continue; fi
  echo "$part FAILED ($seconds s)"
  # What doesn't compile is refused by all three, in the same words.
  if [ $part != check ] && [ $bad = check ]; then echo "  Not shown: check failed already, see above. Fix that first."; continue; fi
  sed 's/^/  /' "$box/$part.log"
  [ $bad != 0 ] || bad=$part
done
[ "$bad" = 0 ]
