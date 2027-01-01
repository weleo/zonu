// The Swift library of sync, see mac/sync.swift and mac/pair.swift. No Swift code is loaded at launch, nor ever without sync.
// Only a complete table of its functions can be used.
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/acl.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <unistd.h>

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
    X(int64_t, heard, (uint32_t ms), (ms)) \
    X(uint32_t, code, (T text, size_t n, uint8_t *out, size_t m), (text, n, out, m)) \
    X(int64_t, look, (T path, size_t n, uint8_t *out, size_t m), (path, n, out, m)) \
    X(uint32_t, copy, (T text, size_t n, T board, size_t b), (text, n, board, b)) \
    X(uint32_t, print, (T words, size_t n, T file, size_t f), (words, n, file, f)) \
    X(int64_t, scanned, (uint8_t *out, size_t m), (out, m)) \
    X(uint32_t, frame, (uint8_t *out, size_t m), (out, m)) \
    X(uint32_t, seen, (void), ()) \
    X(uint32_t, twice, (void), ())

// These answer nothing.
#define QUIET(X) \
    X(void, halt, (uint32_t on), (on)) \
    X(void, hush, (void), ()) \
    X(void, uncopy, (void), ()) \
    X(void, scan, (uint32_t on), (on))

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

// Until this has said yes, everything above fails. `path` has to be absolute, so that nobody can put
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

// Contents/MacOS/zonu and Contents/Frameworks/libzonu-sync-BUILD.dylib. The build is in the name, so an old process never loads a
// newer library after an update.
uint32_t zonu_sync_load_own(uint64_t build) {
    char here[PATH_MAX], real[PATH_MAX], path[PATH_MAX];
    uint32_t room = sizeof here;
    if (_NSGetExecutablePath(here, &room) || !realpath(here, real)) return 0;
    for (int i = 0; i < 2; i++) {
        char *cut = strrchr(real, '/');
        if (!cut) return 0;
        *cut = 0;
    }
    int n = snprintf(path, sizeof path, "%s/Frameworks/libzonu-sync-%llu.dylib", real, build);
    return n > 0 && n < (int)sizeof path ? zonu_sync_load((T)path, (size_t)n) : 0;
}

// With "Ignore ownership" every user looks like the owner, even for a file with mode 0600.
static bool private_mode(int fd) {
    struct statfs disk;
    struct stat now;
    return fstatfs(fd, &disk) == 0 && !(disk.f_flags & MNT_IGNORE_OWNERSHIP)
        && fstat(fd, &now) == 0 && S_ISREG(now.st_mode) && now.st_uid == geteuid() && now.st_nlink == 1
        && (now.st_mode & (S_IRUSR | S_IRWXG | S_IRWXO)) == S_IRUSR;
}

// On a volume with access lists the mode alone isn't enough.
static bool is_own(int fd) {
    errno = 0;
    acl_t list = acl_get_fd_np(fd, ACL_TYPE_EXTENDED);
    if (!list && errno != ENOENT) return false;
    acl_entry_t entry;
    bool open_to_others = list && acl_get_entry(list, ACL_FIRST_ENTRY, &entry) == 0;
    if (list) acl_free(list);
    return !open_to_others && private_mode(fd);
}

// Makes a new file in a folder and gives it open for writing, or -1. Some folders hand on an access list, which lets others read
// a new file whatever its mode. Taking it off afterwards is too late for whoever has opened the file by then, so macOS is told
// not to hand it on. -2 if others could read it all the same. On a drive that knows no such lists any new file will do, but
// whether it is such a drive is asked of the file itself: the folder may be another one by the time the file is made.
int32_t zonu_sync_make(T name, size_t n, T dir, size_t d) {
    char path[PATH_MAX], folder[PATH_MAX];
    if (!n || n >= sizeof path || !d || d >= sizeof folder || memchr(name, 0, n) || memchr(dir, 0, d)) return -1;
    memcpy(path, name, n); path[n] = 0;
    memcpy(folder, dir, d); folder[d] = 0;
    if (pathconf(folder, _PC_EXTENDED_SECURITY_NP) == 0) {
        int plain = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, S_IRUSR | S_IWUSR);
        if (plain < 0) return -1;
        if (fpathconf(plain, _PC_EXTENDED_SECURITY_NP) == 0 && private_mode(plain)) return plain;
        close(plain);
        unlink(path);
        return -2;
    }
    int fd = -1;
    mode_t mode = S_IRUSR | S_IWUSR;
    filesec_t with = filesec_init();
    acl_t none = acl_init(1);
    acl_flagset_t flags;
    if (with && none && acl_get_flagset_np(none, &flags) == 0 && acl_add_flag_np(flags, ACL_FLAG_NO_INHERIT) == 0
        && filesec_set_property(with, FILESEC_MODE, &mode) == 0 && filesec_set_property(with, FILESEC_ACL, &none) == 0)
        fd = openx_np(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, with);
    if (none) acl_free(none);
    if (with) filesec_free(with);
    if (fd < 0 || is_own(fd)) return fd;
    close(fd);
    unlink(path);
    return -2;
}
