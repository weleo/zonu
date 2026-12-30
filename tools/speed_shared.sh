# What tools/speed.sh and tools/speed_test.sh have in common. Only read by them, from the top of the repository.

# Builds what watches Ding into the folder $1.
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

# Which commit a released image is from, by a list as ./releases/release.sh keeps it, in the file $2. Sets $commit. A signature proves
# nothing here, and neither does what is written into the app. With an empty list no image is opened at all.
approve() { # image list
  local sum entry channel version
  sum=$(shasum -a 256 "$1" | cut -d ' ' -f 1)
  entry=$(jq -r --arg sum "$sum" '[.releases[] | select(.sha256 == $sum and (.yanked | not))] | if length == 1 then .[0] | "\(.channel) \(.version) \(.commit)" else empty end' "$2") || entry=
  [ -n "$entry" ] || { echo "No release in releases/releases.json on GitHub's main has the SHA-256 $sum. The image wasn't opened. For a version that isn't released use --commit." >&2; return 1; }
  read -r channel version commit <<< "$entry"
  # A nightly has a folder of its own, which DING_HOME doesn't move.
  [ "$channel" = stable ] || { echo "$version is a $channel. This test knows the made-up to-dos of the stable Ding only." >&2; return 1; }
  [[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "The list doesn't say which commit $version is from." >&2; return 1; }
}
