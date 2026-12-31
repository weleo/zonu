#!/bin/bash
# The tests of sync that need Apple's cryptography and a server. `blood test` runs all the others.
#   sync/test.sh             the tests
#   sync/test.sh trial       how fast it is, as a table
#   sync/test.sh lib FILE    only build the library
# Without Node, or without the branch or folder with the trial server, what needs a server is skipped.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
server=
trap 'if [[ -n "$server" ]]; then kill "$server"; wait "$server" 2>/dev/null || true; fi; rm -rf "$work"' EXIT

build() {
    xcrun swiftc -O -wmo -parse-as-library -emit-library -target arm64-apple-macos15.0 -module-name ZonuSync \
        -Xlinker -install_name -Xlinker @rpath/libzonu-sync.dylib -Xlinker -dead_strip mac/sync.swift -o "$1"
}
if [[ "${1:-}" == lib ]]; then build "$2"; exit; fi

export ZONU_SYNC_LIB="$work/libzonu-sync.dylib"
build "$ZONU_SYNC_LIB"

# The server of this checkout, or else the one that is being made on its own branch.
if ! command -v node >/dev/null; then
    echo "No Node, so nothing with a server runs." >&2
else
    mkdir "$work/js"
    if [[ -d sync/server ]]; then cp -R sync/server sync/js "$work/js/"
    elif git rev-parse -q --verify origin/sync/server >/dev/null; then
        git archive origin/sync/server sync/server sync/js | tar -xf - -C "$work/js" --strip-components 1
    fi
    if [[ -f "$work/js/server/main.mjs" ]]; then
        cat > "$work/serve.mjs" <<'END'
const { listen } = await import(process.argv[2])
// No limits per second, or the tests would measure those.
console.log((await listen({ book: [1e9, 1e9], ip: [1e9, 1e9] })).url)
END
        node "$work/serve.mjs" "$work/js/server/main.mjs" > "$work/url" &
        server=$!
        for _ in {1..100}; do [[ -s "$work/url" ]] && break; sleep 0.05; done
        ZONU_SYNC_SERVER=$(cat "$work/url")
        export ZONU_SYNC_SERVER
    fi
    if [[ -z "${ZONU_SYNC_SERVER:-}" ]]; then echo "No trial server found, so nothing with a server runs." >&2; fi
fi

if [[ "${1:-}" == trial ]]; then blood run --release zonu.sync.trial; else blood test --release sync/*_tests.blood; fi
