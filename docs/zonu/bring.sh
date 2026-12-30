#!/bin/bash
# Brings commits that still say Ding into the renamed branch: ./docs/zonu/bring.sh REF...
#
# There are two lines of history. One keeps the old names: the pull requests, and what had to change before the rename.
# On top of it lies one commit, "Rename Ding to Zonu by script", made by rename.sh and by nothing else. This merges REF
# into the first line, runs rename.sh on the result, and merges that. So a fix written in a file that says Ding arrives in
# the one that says Zonu, and Git only asks where both really changed the same lines.
#
# If the first merge has a conflict, solve and commit it in build/old-names, then run this again without a REF.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
title="Rename Ding to Zonu by script"
trailer=${TRAILER:-}
[ -z "$(git status --porcelain)" ] || { echo "Commit first: this has to start from a clean tree." >&2; exit 1; }

last=$(git log -1 --format=%H --grep="^$title")
[ -n "$last" ] || { echo "There is no commit \"$title\" here." >&2; exit 1; }
old=$(git rev-parse -q --verify "$last^2" || git rev-parse "$last^1")

# Before anything is begun, because a branch goes away when its pull request is merged.
for ref in "$@"; do git rev-parse -q --verify "$ref^{commit}" > /dev/null || { echo "There is no $ref. Is it on main by now?" >&2; exit 1; }; done

side=build/old-names
if [ ! -e "$side" ]; then git worktree prune; git worktree add -q --detach "$side" "$old"; fi
[ -z "$(git -C "$side" status --porcelain)" ] || { echo "Finish the merge in $side first." >&2; exit 1; }
for ref in "$@"; do
  ref=$(git rev-parse "$ref^{commit}")
  git -C "$side" merge -q --no-ff --no-edit "$ref" || { echo "Solve and commit this in $side, then run $0 again, with the refs that are left." >&2; exit 1; }
done
now=$(git -C "$side" rev-parse HEAD)
if [ "$now" = "$old" ]; then git worktree remove "$side"; echo "Nothing new."; exit; fi

# The scripts of this branch, because the other line may have older ones.
cp docs/zonu/rename.sh docs/zonu/inventory.sh "$TMPDIR/"
(cd "$side" && bash "$TMPDIR/rename.sh")
tree=$(git -C "$side" write-tree)
renamed=$(git commit-tree "$tree" -p "$last" -p "$now" -m "$title: what is new under the old names" ${trailer:+-m "$trailer"})
git worktree remove --force "$side"
git merge --no-ff "$renamed" -m "Bring in what is new under the old names" ${trailer:+-m "$trailer"}
