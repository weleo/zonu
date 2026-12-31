// The Swift library of sync, see mac/sync.swift and mac/pair.swift. No Swift code is loaded at launch, nor ever without sync.
// Only a complete table of its functions can be used.
#include <dlfcn.h>
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include <sys/acl.h>
#include <sys/stat.h>
#include <unistd.h>

typedef const uint8_t *T;

#define CALLS(X) \
    X(uint32_t, fill, (uint8_t *out, size_t n), (out, n)) \
    X(int32_t, keep, (T service, size_t n, T secret, size_t s), (service, n, secret, s)) \
    X(int32_t, read, (T service, size_t n, uint8_t *out, size_t room), (service, n, out, room)) \
    X(int32_t, forget, (T service, size_t n), (service, n)) \
    X(uint32_t, derive, (T secret, size_t s, T info, size_t i, uint8_t *out, size_t n), (secret, s, info, i, out, n)) \
    X(uint32_t, hash, (T bytes, size_t n, uint8_t *out, size_t m), (bytes, n, out, m)) \
    X(uint32_t, seal, (T key, size_t k, T nonce, size_t o, T aad, size_t a, T plain, size_t n, uint8_t *out, size_t m), (key, k, nonce, o, aad, a, plain, n, out, m)) \
    X(uint32_t, open, (T key, size_t k, T nonce, size_t o, T aad, size_t a, T sealed, size_t n, uint8_t *out, size_t m), (key, k, nonce, o, aad, a, sealed, n, out, m)) \
    X(int64_t, send, (T method, size_t m, T url, size_t u, T bearer, size_t b, T body, size_t n, uint8_t *out, size_t o, uint64_t *about, size_t two), (method, m, url, u, bearer, b, body, n, out, o, about, two)) \
    X(uint32_t, listen, (T url, size_t u, T bearer, size_t b), (url, u, bearer, b)) \
    X(int64_t, heard, (uint32_t ms), (ms)) \
    X(void, hush, (void), ()) \
    X(uint32_t, code, (T text, size_t n, uint8_t *out, size_t m), (text, n, out, m)) \
    X(int64_t, look, (T path, size_t n, uint8_t *out, size_t m), (path, n, out, m)) \
    X(uint32_t, copy, (T text, size_t n, T board, size_t b), (text, n, board, b)) \
    X(void, uncopy, (void), ()) \
    X(uint32_t, print, (T words, size_t n, T file, size_t f), (words, n, file, f)) \
    X(void, scan, (uint32_t on), (on)) \
    X(int64_t, scanned, (uint8_t *out, size_t m), (out, m)) \
    X(uint32_t, frame, (uint8_t *out, size_t m), (out, m)) \
    X(uint32_t, seen, (void), ()) \
    X(uint32_t, twice, (void), ())

#define FIELD(R, NAME, TAKES, GIVES) R (*call_##NAME) TAKES;
static struct { CALLS(FIELD) } api;
#define FORWARD(R, NAME, TAKES, GIVES) R zonu_sync_##NAME TAKES { return api.call_##NAME GIVES; }
CALLS(FORWARD)

static pthread_mutex_t gate = PTHREAD_MUTEX_INITIALIZER;
static bool loaded;

static bool resolve(const char *path) {
    void *lib = dlopen(path, RTLD_NOW | RTLD_LOCAL | RTLD_FIRST);
    if (!lib) return false;
#define RESOLVE(R, NAME, TAKES, GIVES) if (!(api.call_##NAME = dlsym(lib, "sync_" #NAME))) return false;
    CALLS(RESOLVE)
    return true;
}

// Before this has said yes, nothing else here may be called. `path` has to be absolute, so that nobody can put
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

// Makes a new file readable for this user alone, also if its folder gives everything in it other readers, and gives 1 only if
// it really is. Not every drive knows such lists, and then there is none.
uint32_t zonu_sync_own(int32_t fd) {
    acl_t none = acl_init(1);
    if (none) acl_set_fd_np(fd, none, ACL_TYPE_EXTENDED);
    acl_free(none);
    fchmod(fd, S_IRUSR | S_IWUSR);
    errno = 0;
    acl_t left = acl_get_fd_np(fd, ACL_TYPE_EXTENDED);
    if (left) {
        acl_entry_t entry;
        bool empty = acl_get_entry(left, ACL_FIRST_ENTRY, &entry) != 0;
        acl_free(left);
        if (!empty) return 0;
    } else if (errno != ENOENT && errno != ENOTSUP && errno != EOPNOTSUPP) return 0;
    struct stat now;
    return fstat(fd, &now) == 0 && S_ISREG(now.st_mode) && now.st_uid == geteuid() && now.st_nlink == 1 && !(now.st_mode & (S_IRWXG | S_IRWXO));
}
