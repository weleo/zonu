#!/bin/bash
# Exercise NSAccessibility on a real window, with only the starter to-dos.
set -euo pipefail
cd "$(dirname "$0")/.."
if pgrep -f 'tools/[s]peed[.]sh( |$)' >/dev/null; then echo "Speed test in progress" >&2; exit 1; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export ZONU_HOME="$work/home" ZONU_NIGHTLY_HOME="$work/nightly"
mkdir "$work/source"
cp -R ./*.blood package.lock art core mac view "$work/source/"
cd "$work/source"
printf '\n#include "access_test.m"\n' >> mac/access.m
blood build --release -o "$work/probe"
"$work/probe"
