#!/bin/bash
# The tests of sync that need Apple's cryptography and a server. `blood test` runs all the others.
#   sync/test.sh             the tests
#   sync/test.sh trial       how fast it is, as a table
#   sync/test.sh lib FILE    only build the library
# Without Node, what needs a server is skipped.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
server=
trap 'if [[ -n "$server" ]]; then kill "$server"; wait "$server" 2>/dev/null || true; fi; rm -rf "$work"' EXIT

# The library that is shipped speaks only TLS. The one for the tests also reaches the trial server on this Mac.
build() {
    local out=$1
    shift
    xcrun swiftc "$@" -O -wmo -parse-as-library -emit-library -target arm64-apple-macos15.0 -module-name ZonuSync \
        -Xlinker -install_name -Xlinker @rpath/libzonu-sync.dylib -Xlinker -dead_strip mac/sync.swift -o "$out"
}
if [[ "${1:-}" == lib ]]; then build "$2"; exit; fi

export ZONU_SYNC_LIB="$work/libzonu-sync.dylib"
shipped="$work/shipped.dylib"
build "$shipped" &
build "$ZONU_SYNC_LIB" -D ZONU_LOOPBACK
wait $!

# Run the same ad-hoc signed executable afresh for each step. Its number is only test data.
relaunch() (
    cat > "$work/keyring.c" <<'END'
#include "mac/sync.c"
#include <stdio.h>
int main(int argc, char **argv) {
    if (argc != 4 || !zonu_sync_load((T)argv[1], strlen(argv[1]))) return 2;
    char service[80];
    int n = snprintf(service, sizeof service, "nu.zo.app.sync.test.%s", argv[2]);
    if (n <= 0 || n >= sizeof service) return 2;
    uint8_t number[16] = {1, 2, 3, 4, 5}, out[16];
    int status;
    switch (argv[3][0]) {
        case 'w': status = zonu_sync_keep((T)service, n, number, 16); break;
        case 'd': status = zonu_sync_forget((T)service, n); break;
        default: status = zonu_sync_read((T)service, n, out, 16);
    }
    printf("Keychain %s: %d\n", argv[3], status);
    if (argv[3][0] == 'a') return status != -25300;
    return status != 0 || (argv[3][0] == 'r' && memcmp(number, out, 16));
}
END
    xcrun clang -std=c2x -I. "$work/keyring.c" -o "$work/keyring"
    suffix=$(uuidgen)
    step() { "$work/keyring" "$ZONU_SYNC_LIB" "$suffix" "$1"; }
    step absent
    trap 'step delete' EXIT
    step write
    step read
    step delete
    trap - EXIT
    step absent
)
if [[ "${1:-}" != trial ]]; then relaunch; fi

if ! command -v node >/dev/null; then
    echo "No Node, so nothing with a server runs." >&2
else
    cat > "$work/serve.mjs" <<'END'
const { listen } = await import(process.argv[2])
// No limits per second, or the tests would measure those.
const limits = { book: [1e9, 1e9], ip: [1e9, 1e9] }
console.log((await listen(limits)).url)
// Its clock is a day ahead.
console.log((await listen({ ...limits, now: () => Date.now() + 864e5 })).url)
END
    node "$work/serve.mjs" "$PWD/sync/server/main.mjs" > "$work/url" &
    server=$!
    for _ in {1..100}; do [[ $(wc -l < "$work/url") -ge 2 ]] && break; sleep 0.05; done
    { read -r ZONU_SYNC_SERVER; read -r ahead; } < "$work/url" || true
    if [[ -z "$ahead" ]]; then echo "The trial server didn't start." >&2; exit 1; fi
    export ZONU_SYNC_SERVER

    # What is shipped doesn't even speak to this Mac without TLS.
    cat > "$work/plain.c" <<'END'
#include "mac/sync.c"
#include <stdio.h>
int main(int argc, char **argv) {
    static uint8_t out[1024];
    uint8_t seed[32] = {1};
    uint64_t about[2] = {0};
    uint8_t nothing[2] = {0};
    // Before the library is there, every call fails and none crashes.
    if (argc != 3 || zonu_sync_fill(out, 1) || zonu_sync_heard(0) != -1 || zonu_sync_forget(seed, 1) != -25291) return 2;
    if (!zonu_sync_load((T)argv[1], strlen(argv[1]))) return 2;
    // A key of another length is refused before it is read.
    zonu_sync_send((T)"POST", 4, (T)argv[2], strlen(argv[2]), seed, 31, nothing, 2, out, sizeof out, about, 2);
    if (about[0]) return 2;
    zonu_sync_send((T)"POST", 4, (T)argv[2], strlen(argv[2]), seed, 32, nothing, 2, out, sizeof out, about, 2);
    printf("%llu\n", about[0]);
}
END
    xcrun clang -std=c2x -I. "$work/plain.c" -o "$work/plain"
    # The last one learns the time from the server and signs again.
    said=$("$work/plain" "$shipped" "$ZONU_SYNC_SERVER/v1/sync"
        "$work/plain" "$ZONU_SYNC_LIB" "$ZONU_SYNC_SERVER/v1/sync"
        "$work/plain" "$ZONU_SYNC_LIB" "$ahead/v1/sync")
    if [[ "$said" != $'0\n200\n200' ]]; then
        echo "Expected no answer without TLS, then 200 from both servers, but got:" $said >&2
        exit 1
    fi
fi

if [[ "${1:-}" == trial ]]; then blood run --release zonu.sync.main; else blood test --release sync/*_tests.blood; fi
