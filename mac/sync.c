// The Swift library of sync, see mac/sync.swift. No Swift code is loaded at launch, nor ever without sync.
// Only a complete table of its functions can be used.
#include <dlfcn.h>
#include <limits.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

typedef const uint8_t *T;

#define CALLS(X) \
    X(uint32_t, fill, (uint8_t *out, size_t n), (out, n)) \
    X(int32_t, keep, (T service, size_t n, T secret, size_t s), (service, n, secret, s)) \
    X(int32_t, read, (T service, size_t n, uint8_t *out, size_t room), (service, n, out, room)) \
    X(int32_t, forget, (T service, size_t n), (service, n)) \
    X(uint32_t, derive, (T secret, size_t s, T info, size_t i, uint8_t *out, size_t n), (secret, s, info, i, out, n)) \
    X(uint32_t, public, (T seed, size_t s, uint8_t *out, size_t m), (seed, s, out, m)) \
    X(uint32_t, hash, (T bytes, size_t n, uint8_t *out, size_t m), (bytes, n, out, m)) \
    X(uint32_t, seal, (T key, size_t k, T record, size_t r, T nonce, size_t o, T aad, size_t a, T plain, size_t n, uint8_t *out, size_t m), (key, k, record, r, nonce, o, aad, a, plain, n, out, m)) \
    X(uint32_t, open, (T key, size_t k, T record, size_t r, T nonce, size_t o, T aad, size_t a, T sealed, size_t n, uint8_t *out, size_t m), (key, k, record, r, nonce, o, aad, a, sealed, n, out, m)) \
    X(int64_t, send, (T method, size_t m, T url, size_t u, T signer, size_t s, T body, size_t n, uint8_t *out, size_t o, uint64_t *about, size_t two), (method, m, url, u, signer, s, body, n, out, o, about, two)) \
    X(uint32_t, listen, (T url, size_t u, T signer, size_t s, uint64_t since), (url, u, signer, s, since)) \
    X(int64_t, heard, (uint32_t ms), (ms))

// These two answer nothing.
#define QUIET(X) \
    X(void, halt, (uint32_t on), (on)) \
    X(void, hush, (void), ())

#define FIELD(R, NAME, TAKES, GIVES) R (*call_##NAME) TAKES;
static struct { CALLS(FIELD) QUIET(FIELD) } api;
static atomic_bool loaded;
// Without the library every call fails: 0, no Keychain (errSecNotAvailable) or a stream that has ended.
#define FAILS(R) _Generic((R *)0, uint32_t *: 0, int32_t *: -25291, int64_t *: -1)
#define FORWARD(R, NAME, TAKES, GIVES) R zonu_sync_##NAME TAKES { if (!loaded) return (R)FAILS(R); return api.call_##NAME GIVES; }
CALLS(FORWARD)
#define PASS(R, NAME, TAKES, GIVES) R zonu_sync_##NAME TAKES { if (loaded) api.call_##NAME GIVES; }
QUIET(PASS)

static pthread_mutex_t gate = PTHREAD_MUTEX_INITIALIZER;

static bool resolve(const char *path) {
    void *lib = dlopen(path, RTLD_NOW | RTLD_LOCAL | RTLD_FIRST);
    if (!lib) return false;
#define RESOLVE(R, NAME, TAKES, GIVES) if (!(api.call_##NAME = dlsym(lib, "sync_" #NAME))) { dlclose(lib); return false; }
    CALLS(RESOLVE)
    QUIET(RESOLVE)
    return true;
}

// Until this has said yes, everything else here fails. `path` has to be absolute, so that nobody can put
// another library in the way.
uint32_t zonu_sync_load(T path, size_t n) {
    char at[PATH_MAX];
    if (!n || n >= sizeof at || path[0] != '/' || memchr(path, 0, n)) return 0;
    memcpy(at, path, n);
    at[n] = 0;
    pthread_mutex_lock(&gate);
    if (!loaded) loaded = resolve(at);
    bool ok = loaded;
    pthread_mutex_unlock(&gate);
    return ok;
}
