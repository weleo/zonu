#!/bin/bash
# How often Zonu wakes up while nothing happens, with one window and with several. docs/speed.md says how to read it.
#   ./tools/idle.sh [APP PLAIN]           counts for 30 s at rest
#   ./tools/idle.sh --answers [APP PLAIN] how soon the loop answers, and whether Quick Add grows without a stop
# APP is a build of Zonu and PLAIN one of zonu.idle.main. Without them both are built from here.
set -euo pipefail
cd "$(dirname "$0")/.."
if pgrep -f 'tools/[s]peed[.]sh( |$)' > /dev/null; then echo "Speed test in progress" >&2; exit 1; fi
answers=
if [ "${1:-}" = --answers ]; then answers=1; shift; fi
work=$(mktemp -d)
pids=()
# shellcheck disable=SC2317
clean() { for p in ${pids[@]+"${pids[@]}"}; do kill "$p" 2> /dev/null || true; done; rm -rf "$work"; }
trap clean EXIT
app=${1:-} plain=${2:-}
clang -std=c23 -O2 -Wall -dynamiclib mac/idle_watch.m -o "$work/watch.dylib" -framework AppKit -framework QuartzCore
if [ -z "$app" ]; then
  app=$work/zonu plain=$work/plain
  blood build --release -o "$app" & one=$!
  blood build --release zonu.idle.main -o "$plain" & two=$!
  wait $one && wait $two
fi

# A name, how many windows, the menu items to choose first, and then the program. Each has a folder of its own for to-dos.
start() {
  local name=$1 windows=$2 open=$3
  shift 3
  mkdir "$work/$name"
  env ZONU_HOME="$work/$name" ZONU_NIGHTLY_HOME="$work/$name" DYLD_INSERT_LIBRARIES="$work/watch.dylib" ZONU_IDLE_LOG="$work/$name.log" \
    ZONU_IDLE_WINDOWS="$windows" ZONU_IDLE_OPEN="$open" ZONU_IDLE_POKE="$answers" ZONU_IDLE_GROW="${grow:-}" "$@" > "$work/$name.out" 2>&1 &
  pids+=($!)
}

en=(-AppleLanguages "(en)")
if [ -n "$answers" ]; then
  for n in 1 2 5; do start "plain-$n" "$n" "" "$plain" "$n"; done
  wait
  echo "ms until the loop has answered: median, largest, how many"
  for n in 1 2 5; do
    for what in clicked woken later timer moved "another thread"; do
      grep "^$what " "$work/plain-$n.log" | awk '{ print $NF }' | sort -n |
        awk -v n="$n" -v what="$what" '{ v[NR] = $1 } END { printf "%d windows  %-15s %7.1f %7.1f %4d\n", n, what, v[int((NR + 1) / 2)], v[NR], NR }'
    done
  done
  # By itself, because Quick Add closes when another app takes the keyboard.
  grow="When…" start quick 2 "Quick Add" "$app" "${en[@]}"
  wait
  awk '$1 == "round" { rounds++ } $1 == "step" { n++; if ($2 > last) last = $2 } !/^(round|step)/ { print }
    END { printf "Quick Add opens or closes its calendar in %.0f steps, the last after %.0f ms (%d times)\n", rounds ? n / rounds : 0, last, rounds; exit rounds != 10 || n < 50 }' "$work/quick.log"
  exit
fi

start main 1 "" "$app" "${en[@]}"
start settings 2 "Settings…" "$app" "${en[@]}"
start tags 3 "Settings…|Tags" "$app" "${en[@]}"
for n in 1 2 5; do start "plain-$n" "$n" "" "$plain" "$n"; start "still-$n" "$n" "" "$plain" "$n" still; done
# Last, because Quick Add closes when another app takes the keyboard.
sleep 8
start quick 2 "Quick Add" "$app" "${en[@]}"
wait
printf '%-26s %8s %10s %8s %8s\n' "30 s at rest" windows wake-ups turns "CPU ms"
bad=
row() {
  local before after wakes turns cpu
  if ! read -r before after wakes turns cpu < "$work/$2.log" || [ "$before" != "$3" ] || [ "$after" != "$3" ]; then
    echo "$1: doesn't count, $(cat "$work/$2.log") instead of $3 windows"; bad=1; return
  fi
  printf '%-26s %8s %10s %8s %8s\n' "$1" "$after" "$wakes" "$turns" "$cpu"
}
row "Main" main 1
row "Main, Settings" settings 2
row "Main, Settings, Tags" tags 3
row "Main, Quick Add" quick 2
for n in 1 2 5; do row "$n plain" "plain-$n" "$n"; done
for n in 1 2 5; do row "$n plain, no tick" "still-$n" "$n"; done
[ -z "$bad" ]
