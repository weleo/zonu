#!/bin/bash
# Package the source files only. Nothing is installed or run.
set -euo pipefail
cd "$(dirname "$0")"
plutil -lint info.plist
mkdir -p ../../build
zip -X -q - info.plist add.applescript > ../../build/Zonu.alfredworkflow
