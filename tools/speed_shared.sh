# shellcheck shell=bash
# What tools/speed.sh and tools/speed_test.sh have in common. Only read by them, from the top of the repository.

# Builds what watches Zonu into the folder $1.
helpers() {
  local flags=(-std=c23 -O2 -Wall -mmacosx-version-min=15.0 -arch arm64) one two
  clang "${flags[@]}" -dynamiclib mac/speed_watch.m -o "$1/watch.dylib" -framework AppKit -framework Metal -framework QuartzCore & one=$!
  clang "${flags[@]}" -fobjc-arc mac/speed_open.m -o "$1/open" -framework AppKit -framework IOKit -framework QuartzCore \
    -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo & two=$!
  wait $one && wait $two
}

# Builds and packs the source in the folder $1, and nothing outside of it is written. A release sets variables that say what an app
# is and where it goes. If one is left over in this shell, it must not get here: the wrong app would be measured, or somebody's
# build written over. So only what is named here is handed on, and a variable that comes up later isn't either.
pack_in() {
  env -i HOME="$HOME" PATH="$PATH" USER="${USER:-}" TMPDIR="${TMPDIR:-/tmp}" LANG="${LANG:-en_US.UTF-8}" "$1/mac/bundle.sh"
}

# The list of releases as GitHub has it, in the file $1. From our own repository by its address, because what is called origin here may
# be anything.
fetch_list() {
  git fetch -q https://github.com/weleo/zonu.git main
  git show FETCH_HEAD:releases/releases.json > "$1"
}

# Which commit a released image is from, by a list as ./releases/release.sh keeps it, in the file $2. Sets $commit. A signature proves
# nothing here, and neither does what is written into the app. With an empty list no image is opened at all.
approve() { # image list
  local sum entry channel version
  sum=$(shasum -a 256 "$1" | cut -d ' ' -f 1)
  entry=$(jq -r --arg sum "$sum" '[.releases[] | select(.sha256 == $sum and (.yanked | not))] | if length == 1 then .[0] | "\(.channel) \(.version) \(.commit)" else empty end' "$2") || entry=
  [ -n "$entry" ] || { echo "No release in releases/releases.json on GitHub's main has the SHA-256 $sum. The image wasn't opened. For a version that isn't released use --commit." >&2; return 1; }
  read -r channel version commit <<< "$entry"
  # A nightly has a folder of its own, which ZONU_HOME doesn't move.
  [ "$channel" = stable ] || { echo "$version is a $channel. This test knows the made-up to-dos of the stable Zonu only." >&2; return 1; }
  [[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "The list doesn't say which commit $version is from." >&2; return 1; }
}

# Whether the app $1 has Apple's hardened runtime, under which macOS doesn't load the listener.
is_hardened() {
  local said
  # All of it before looking: in a pipe, one side that is done early would make the other one fail.
  said=$(codesign -dv "$1" 2>&1) || { echo "$1 isn't signed." >&2; exit 1; }
  [[ $said =~ flags=0x[0-9a-f]+\([^\)]*runtime ]]
}

# Says which app the launches with the listener open: $1 itself, if it lets the listener in. Otherwise a copy in the folder $2 that is
# signed again for this Mac only, without the hardened runtime. $1 stays as it was released, and so does what is measured from outside.
for_listener() { # app folder
  local copy
  if ! is_hardened "$1"; then echo "$1"; return; fi
  mkdir -p "$2"
  copy=$2/$(basename "$1")
  ditto "$1" "$copy" && codesign --force --sign - "$copy" 2> /dev/null && codesign --verify --strict "$copy" || return 1
  if is_hardened "$copy"; then echo "The copy for the listener wouldn't load it either." >&2; return 1; fi
  echo "$copy"
}
