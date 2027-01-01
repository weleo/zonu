#!/bin/bash
# Tries mac/events.m on made-up calendars and Reminders: what is read, and that only what is unchanged is deleted. Asks nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
clang -fobjc-arc -Wall -framework AppKit -framework EventKit mac/events_test.m -o "$box/try"
"$box/try"
