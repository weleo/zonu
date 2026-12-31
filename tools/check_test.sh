#!/bin/bash
# Tries ./tools/check.sh on a made-up project with a stand-in for Blood, in a few seconds: ./tools/check_test.sh
# A merge with a failing test has to fail, whatever is set around it, and a stop has to leave nothing running.
set -uo pipefail
unset CDPATH
cd "$(dirname "$0")" || exit 1
box=$(cd "$(mktemp -d)" && pwd -P) || exit 1
trap 'pkill -KILL -f "$box/bin/"; rm -rf "$box"' EXIT
mkdir -p "$box/bin" "$box/zonu/tools" "$box/elsewhere/build/check" "$box/tmp" || exit 1
cp check.sh "$box/zonu/tools/" || exit 1
export TMPDIR=$box/tmp PATH=$box/bin:$PATH GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

# Fails if the failing test is there. Always leaves one behind in a group of its own, whose parent is gone then. With `slow`
# it starts others as Blood does, each in a group of its own, and stays.
cat > "$box/bin/blood" <<'END'
#!/bin/bash
set -m
"${0%/*}/helper" &
if [ -e "$SLOW" ]; then
  ("${0%/*}/helper" &)
  "${0%/*}/helper" deeper & "${0%/*}/helper" &
  wait
fi
[ "$1" != test ] || [ ! -e broken_tests.blood ] || { echo "1 failed"; exit 1; }
echo "ok: 0 lint findings"
END
cat > "$box/bin/helper" <<'END'
#!/bin/bash
trap '' TERM
[ $# = 0 ] || "$0" &
while :; do sleep 1; done
END
chmod +x "$box/bin/"*
export SLOW=$box/slow

cd "$box/zonu" || exit 1
save() { git add -A && git -c user.name=Test -c user.email=test@example.com commit -qm "$1"; }
git init -q -b main && echo /build/ > .gitignore && echo main > package.blood && save "Main" && git update-ref refs/remotes/origin/main HEAD &&
  git checkout -qb broken && echo > broken_tests.blood && echo broken > package.blood && save "A failing test" &&
  git checkout -qb hidden && echo 'broken_tests.blood export-ignore' > .gitattributes && save "Left out of archives" &&
  git checkout -qb bare && git rm -q package.blood && save "No package" && git checkout -q hidden || exit 1
# Two names that are one file on a Mac's disk. Only git's own tools can make that here.
blob=$(git rev-parse main:package.blood) &&
  tree=$({ git ls-tree main; printf "100644 blob $blob\t%s\n" Case_tests.blood case_tests.blood; } | git mktree) &&
  git branch twice "$(git -c user.name=Test -c user.email=test@example.com commit-tree -p main -m "Two names" "$tree")" || exit 1

bad=0
says() { # WHAT EXPECTED GOT
  if [ "$2" = "$3" ]; then echo "ok: $1"; else echo "FAILED: $1 (expected $2, got $3)"; bad=1; fi
}
./tools/check.sh main > "$box/log" 2>&1; says "a merge that is fine passes" 0 $?
says "a check that ends leaves nothing running" 0 $(pgrep -f "$box/bin/" | wc -l)
./tools/check.sh twice > "$box/log" 2>&1; says "a merge that loses a file on this disk fails" "1, 1 named" "$?, $(grep -ci '^  case_tests.blood$' "$box/log") named"
./tools/check.sh broken > "$box/log" 2>&1; says "a failing test fails" 1 $?
CDPATH=$box/elsewhere ./tools/check.sh broken > "$box/log" 2>&1; says "a failing test fails with CDPATH set" 1 $?
[ "$(cat build/check/package.blood)" = broken ]; says "package.blood is the one of the merge" 0 $?
# Links to files that aren't there: writing through one would make that file, outside of build/check.
mkdir "$box/outside" && ln -sf "$box/outside/package" build/check/package.blood && ./tools/check.sh broken > "$box/log" 2>&1
kept=$([ ! -L build/check/package.blood ] && cat build/check/package.blood)
ln -sf "$box/outside/lock" build/check.lock; ./tools/check.sh broken > "$box/log" 2>&1; rm build/check.lock
says "links lead to nothing written outside" "broken, outside:" "$kept, outside:$(ls -A "$box/outside" | tr '\n' ' ')"
./tools/check.sh bare > "$box/log" 2>&1; says "a merge without package.blood is refused" 1 $?
./tools/check.sh hidden > "$box/log" 2>&1; says "a failing test fails when archives leave it out" 1 $?
git config core.sparseCheckout true && printf '/*\n!/broken_tests.blood\n' > .git/info/sparse-checkout
./tools/check.sh broken > "$box/log" 2>&1; says "a failing test fails when this checkout leaves it out" 1 $?

# Stopped at different moments, from before it has started anything to when all of it runs.
touch "$SLOW"
left=0 late=0
for moment in 0 0.01 0.02 0.03 0.04 0.05 0.06 0.08 0.1 0.6; do
  ./tools/check.sh > "$box/log" 2>&1 & script=$!
  sleep $moment
  kill -TERM $script
  for _ in $(seq 30); do kill -0 $script 2>/dev/null || break; sleep 0.1; done
  if kill -0 $script 2>/dev/null; then late=$((late + 1)); kill -KILL $script; fi
  wait $script 2>/dev/null
  sleep 0.1
  left=$((left + $(pgrep -f "$box/bin/" | wc -l)))
  pkill -KILL -f "$box/bin/"
done
says "a stop ends within 3 s" 0 $late
says "a stop leaves nothing running" 0 $left
says "a stop leaves no folder" "" "$(ls -A "$TMPDIR")"
[ $bad = 0 ]
