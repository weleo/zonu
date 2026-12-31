#!/bin/bash
# Tries mac/remind.m on a made-up Notification Center: what waits, what is replaced, what isn't shown twice. Asks and rings nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
clang -fobjc-arc -Wall -framework AppKit -framework UserNotifications mac/remind_test.m -o "$box/try"
"$box/try"
