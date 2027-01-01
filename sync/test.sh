#!/bin/bash
# The tests of sync that need Apple's cryptography and a server. `blood test` runs all the others.
#   sync/test.sh             the tests
#   sync/test.sh trial       how fast it is, as a table
#   sync/test.sh lib FILE    only build the library
#   sync/test.sh private     whether anybody can be quicker than the access list of a new file for the number
# Without Node, what needs a server is skipped.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
server=
trap 'if [[ -n "$server" ]]; then kill "$server"; wait "$server" 2>/dev/null || true; fi; rm -rf "$work"' EXIT

build() {
    xcrun swiftc -O -wmo -parse-as-library -emit-library -target arm64-apple-macos15.0 -module-name ZonuSync \
        -Xlinker -install_name -Xlinker @rpath/libzonu-sync.dylib -Xlinker -dead_strip mac/sync.swift mac/pair.swift -o "$1"
}
if [[ "${1:-}" == lib ]]; then build "$2"; exit; fi

# A folder hands an access list on to each new file. Others look for one as fast as they can while files for the number are made.
private() {
    cat > "$work/private.c" <<'END'
#include <sys/mount.h>
// A volume with "Ignore ownership" can report both our uid and mode 0600.
static int ignore_owners;
static int volume(int fd, struct statfs *disk) {
    int result = fstatfs(fd, disk);
    if (!result && ignore_owners) disk->f_flags |= MNT_IGNORE_OWNERSHIP;
    return result;
}
#define fstatfs volume
#include "mac/sync.c"
#include <stdio.h>
static char path[PATH_MAX];
static atomic_bool over;
static atomic_long seen, looks;
static void *look(void *unused) {
    (void)unused;
    while (!over) {
        acl_t list = acl_get_link_np(path, ACL_TYPE_EXTENDED);
        acl_entry_t entry;
        looks++;
        if (list && acl_get_entry(list, ACL_FIRST_ENTRY, &entry) == 0) seen++;
        if (list) acl_free(list);
    }
    return NULL;
}
int main(int argc, char **argv) {
    if (argc != 2 || snprintf(path, sizeof path, "%s/number", argv[1]) >= (int)sizeof path) return 2;
    pthread_t others[3];
    // The trial itself has to work: an ordinary file does get the list.
    int plain = open(path, O_WRONLY | O_CREAT | O_EXCL, 0600);
    if (plain < 0 || is_own(plain) || close(plain) || unlink(path)) return 2;
    ignore_owners = 1;
    if (zonu_sync_make((T)path, strlen(path), (T)argv[1], strlen(argv[1])) != -2 || access(path, F_OK) == 0) return 2;
    ignore_owners = 0;
    for (int i = 0; i < 3; i++) if (pthread_create(&others[i], NULL, look, NULL)) return 2;
    for (int i = 0; i < 5000; i++) {
        int fd = zonu_sync_make((T)path, strlen(path), (T)argv[1], strlen(argv[1]));
        if (fd < 0) return 2;
        close(fd);
        unlink(path);
    }
    over = true;
    for (int i = 0; i < 3; i++) pthread_join(others[i], NULL);
    printf("New files for the number: %ld looks, %ld saw an access list\n", (long)looks, (long)seen);
    return seen != 0;
}
END
    xcrun clang -std=c2x -include stdatomic.h -I. "$work/private.c" -o "$work/private"
    mkdir "$work/shared"
    chmod +a "everyone allow read,file_inherit,directory_inherit" "$work/shared"
    "$work/private" "$work/shared"
}
if [[ "${1:-}" != trial ]]; then private; fi
if [[ "${1:-}" == private ]]; then exit; fi

export ZONU_SYNC_LIB="$work/libzonu-sync.dylib"
build "$ZONU_SYNC_LIB"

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
console.log((await listen({ book: [1e9, 1e9], ip: [1e9, 1e9] })).url)
END
    node "$work/serve.mjs" "$PWD/sync/server/main.mjs" > "$work/url" &
    server=$!
    for _ in {1..100}; do [[ -s "$work/url" ]] && break; sleep 0.05; done
    ZONU_SYNC_SERVER=$(cat "$work/url")
    if [[ -z "$ZONU_SYNC_SERVER" ]]; then echo "The trial server didn't start." >&2; exit 1; fi
    export ZONU_SYNC_SERVER
fi

if [[ "${1:-}" == trial ]]; then blood run --release zonu.sync.main; else blood test --release sync/*_tests.blood; fi
