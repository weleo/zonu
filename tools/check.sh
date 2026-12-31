#!/bin/bash
# The everyday checks in one go, side by side: ./tools/check.sh
# `./tools/check.sh COMMIT` tries what main would be with that commit or branch merged into it. Main is origin/main as it
# was last fetched. The copy for it is build/check, always the same one: Blood keeps what it knows for each folder, so
# a new one every time would start from nothing and leave hundreds of MB behind. Nothing else in this folder changes.
# Says one line for each part that is fine, and what Blood said about one that isn't. Ends with 1 if there is any.
set -uo pipefail
# With it, cd may go to a folder of the same name somewhere else.
unset CDPATH
cd "$(dirname "$0")/.." || exit 1
# An empty name is a mistake, and not a wish to check this folder.
[ $# = 0 ] || { [ $# = 1 ] && [[ $1 = [!-]* ]]; } || { echo "usage: ./tools/check.sh [COMMIT]" >&2; exit 2; }

box='' parts=''
# Every process of the parts, given their sessions. Each part has one of its own. What it starts stays in there, also in a
# group of its own, as Blood makes them, and after its parent has ended. ps can't tell the session here, so getsid (310) does.
# A part that was started just now is still in the session of this script, and known as its child.
ours() {
  ps -axo pid=,ppid= | /usr/bin/perl -e '
    my ($script, %seen) = (shift, map { $_ => 1 } @ARGV);
    my %parent = map { split } <STDIN>;
    my %found = map { $_ => 1 } grep { $seen{syscall(310, $_ + 0)} || $seen{$_} && $parent{$_} == $script } keys %parent;
    while (my @more = grep { !$found{$_} && $found{$parent{$_}} } keys %parent) { @found{@more} = (1) x @more }
    print "$_\n" for sort keys %found' $$ $1
}
# Whoever stops this also stops all it started, before its folder goes. Asking twice doesn't cut that short.
# All are held still until no new one turns up, and only then ended: one that runs on could start another meanwhile.
clean() {
  trap - EXIT; trap '' INT TERM HUP
  exec 2> /dev/null # bash reports each part it sees ended
  local now last='' seen="$parts $(jobs -p)"
  while now=$(ours "$seen"); [ "$now" != "$last" ]; do
    kill -STOP $now
    last=$now seen="$seen $now"
  done
  while [ -n "$now" ]; do kill -KILL $now; wait; now=$(ours "$seen"); done
  rm -rf "$box"
}
trap clean EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
box=$(mktemp -d) || exit 1
mkdir "$box/stable" "$box/nightly" || exit 1
# Never anybody's own to-dos.
export ZONU_HOME=$box/stable ZONU_NIGHTLY_HOME=$box/nightly

if [ -n "${1:-}" ]; then
  commit=$(git rev-parse --verify --quiet "$1^{commit}") || { echo "There is no commit $1 here. Fetch it first." >&2; exit 2; }
  main=$(git rev-parse --verify --quiet "origin/main^{commit}") || { echo "There is no origin/main here. Fetch it first." >&2; exit 2; }
  git merge-tree --write-tree --name-only "$main" "$commit" > "$box/merge" 2>&1 ||
    { echo "${commit:0:7} doesn't merge into main ${main:0:7}:"; sed -n '2,/^$/p' "$box/merge" | sed '/^$/d; s/^/  /'; exit 1; }
  # One at a time in there. The lock goes with this process, however it ends.
  [ ! -L build ] && [ ! -L build/check ] && [ ! -L build/check.lock ] ||
    { echo "build, build/check and build/check.lock can't be links." >&2; exit 2; }
  mkdir -p build && exec 9>> build/check.lock || exit 1
  /usr/bin/lockf -s -t 0 9 || { echo "Another check of a commit is at work in build/check." >&2; exit 2; }
  # Emptied and not made anew: Blood knows it by its number on the disk, not only by its name.
  # find ends well even if something stays, and then the wrong files would be checked.
  # Only package.blood is always there: without it Blood takes the rest for a part of this folder, and refuses both.
  tree=$(head -n 1 "$box/merge")
  git cat-file -e "$tree:package.blood" || exit 1
  # A link in its place goes first: cp would write to wherever that leads.
  kept=build/check/package.blood
  mkdir -p build/check && { [ -f $kept ] && [ ! -L $kept ] || { rm -rf $kept && cp package.blood $kept; }; } &&
    find build/check -mindepth 1 ! -path $kept -delete && [ "$(ls -A build/check)" = package.blood ] ||
    { echo "build/check can't be emptied." >&2; exit 1; }
  # A checkout with an index of its own, and not an archive: that leaves out what is marked export-ignore.
  GIT_INDEX_FILE=$box/index GIT_WORK_TREE=build/check \
    git read-tree --reset -u --no-sparse-checkout "$tree" || exit 1
  # Where Name and name are one file, git writes both and only the last one stays.
  (
    export LC_ALL=C
    git ls-tree -r -z --name-only "$tree" | tr '\0' '\n' | sort > "$box/files" &&
      find build/check ! -type d | sed 's|^build/check/||' | sort | comm -23 "$box/files" - > "$box/missing"
  ) || exit 1
  [ ! -s "$box/missing" ] ||
    { echo "Not all of the merge fits into build/check. Another name there differs only in upper and lower case, or the like:"
      sed 's/^/  /' "$box/missing"; exit 1; }
  echo "main ${main:0:7} with ${commit:0:7}"
  cd ./build/check || exit 1
fi

# A session for each part, by which clean finds it. INT and QUIT are as usual in there: bash ignores them for what it puts
# in the background. Leaves its exit code and how long it took beside what it said.
for part in check lint test; do
  /usr/bin/perl -MPOSIX=setsid -e '@SIG{"INT", "QUIT"} = ("DEFAULT") x 2; setsid or die "setsid: $!\n"; exec @ARGV' \
    /bin/bash -c 'blood "$1" > "$2/$1.log" 2>&1 < /dev/null; echo "$? $SECONDS" > "$2/$1.end"' run $part "$box" 9>&- &
  parts="$parts $!"
done
wait

bad=0
for part in check lint test; do
  read -r code seconds 2>/dev/null < "$box/$part.end" || { code=1 seconds='?'; }
  if [ "$code" = 0 ] && [ $part = lint ] && ! grep -q '^ok: 0 lint findings' "$box/lint.log"; then code=1; fi
  if [ "$code" = 0 ]; then echo "$part: $(tail -n 1 "$box/$part.log") ($seconds s)"; continue; fi
  echo "$part FAILED ($seconds s)"
  # What doesn't compile is refused by all three. Lines that check said already aren't repeated.
  if [ $part = check ]; then cat "$box/check.log"; else grep -vxFf "$box/check.log" "$box/$part.log"; fi | sed 's/^/  /'
  bad=1
done
[ $bad = 0 ]
