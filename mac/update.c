// The running executable and its bundle stay identified even if somebody moves or replaces them.
// No Swift code is loaded at launch. Only a complete table of this build's functions can be used.
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>

typedef const uint8_t *T;
static char bundle[PATH_MAX], executable[PATH_MAX];
static struct stat started;
static int running = -1;

static bool same(const char *path, const struct stat *was) {
    struct stat now;
    return !lstat(path, &now) && now.st_dev == was->st_dev && now.st_ino == was->st_ino;
}

// The shared lock also covers a second copy started directly, before it has joined Launch Services.
// A new instance can't open the book while an exclusive swap of this executable is under way.
int32_t zonu_up_begin(void) {
    char path[PATH_MAX];
    uint32_t n = sizeof path;
    if (_NSGetExecutablePath(path, &n) || !realpath(path, executable)) return 0;
    strlcpy(bundle, executable, sizeof bundle);
    for (int i = 0; i < 3; i++) {
        char *cut = strrchr(bundle, '/');
        if (!cut) return 0;
        *cut = 0;
    }
    if (lstat(bundle, &started)) return 0;
    running = open(executable, O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (running < 0) return 0;
    if (!flock(running, LOCK_SH | LOCK_NB)) return 1;
    int busy = errno == EWOULDBLOCK;
    close(running);
    running = -1;
    return busy ? -1 : 0;
}

uint32_t zonu_up_original(T path, size_t n, uint32_t exclusive) {
    struct stat file;
    return running >= 0 && n == strlen(bundle) && !memcmp(path, bundle, n) &&
        !fstat(running, &file) && same(executable, &file) && same(bundle, &started) &&
        (!exclusive || !flock(running, LOCK_EX | LOCK_NB));
}

// The updater must never clean its own running bundle, even if somebody starts a retained copy.
// The final directory belongs to this user. Never open a redirected staging area.
uint32_t zonu_up_directory(T path, size_t n) {
    char dir[PATH_MAX];
    if (running < 0 || !n || n >= sizeof dir || memchr(path, 0, n)) return 0;
    memcpy(dir, path, n);
    dir[n] = 0;
    if (strncasecmp(dir, bundle, n) == 0 && (bundle[n] == 0 || bundle[n] == '/')) return 0;
    if (mkdir(dir, 0700) && errno != EEXIST) return 0;
    int fd = open(dir, O_RDONLY | O_DIRECTORY | O_NOFOLLOW_ANY | O_CLOEXEC);
    if (fd < 0) return 0;
    struct stat st;
    int ok = !fstat(fd, &st) && st.st_uid == geteuid() && !(st.st_mode & 0022);
    close(fd);
    return ok;
}

#define CALLS(X) \
    X(int32_t, me, (uint32_t w, uint8_t *o, size_t n), (w,o,n)) \
    X(int32_t, place, (T a, size_t n, T f, size_t m, int64_t r), (a,n,f,m,r)) \
    X(int64_t, get, (T u, size_t n, uint8_t *p, size_t m, uint32_t manual), (u,n,p,m,manual)) \
    X(uint32_t, signed, (T k, size_t a, T s, size_t b, T t, size_t c), (k,a,s,b,t,c)) \
    X(int32_t, unpack, (T p, size_t n, int64_t z, T s, size_t k, T i, size_t m, int64_t bytes, int64_t count), (p,n,z,s,k,i,m,bytes,count)) \
    X(int32_t, sound, (T p, size_t n, T i, size_t il, T t, size_t tl, T c, size_t cl, int64_t b, T v, size_t vl), (p,n,i,il,t,tl,c,cl,b,v,vl)) \
    X(int32_t, launch, (T p, size_t n), (p,n)) \
    X(uint32_t, alone, (T p, size_t n, T i, size_t m), (p,n,i,m))

#define FIELD(R, NAME, TAKES, GIVES) R (*call_##NAME) TAKES;
static struct {
    CALLS(FIELD)
    void (*call_stop)(void);
    void (*call_reset)(void);
} api;
#define FORWARD(R, NAME, TAKES, GIVES) R zonu_up_##NAME TAKES { return api.call_##NAME GIVES; }
CALLS(FORWARD)

static pthread_mutex_t gate = PTHREAD_MUTEX_INITIALIZER;
static bool loaded;
static uint64_t generation;

uint32_t zonu_up_load(uint64_t build) {
    if (loaded) return 1;
    char path[PATH_MAX];
    if (!zonu_up_original((T)bundle, strlen(bundle), 0) ||
        snprintf(path, sizeof path, "%s/Contents/Frameworks/libzonu-update-%llu.dylib", bundle, build) >= (int)sizeof path) return 0;
    void *lib = dlopen(path, RTLD_NOW | RTLD_LOCAL | RTLD_FIRST);
    if (!lib) return 0;
#define RESOLVE(R, NAME, TAKES, GIVES) if (!(api.call_##NAME = dlsym(lib, "up_" #NAME))) return 0;
    CALLS(RESOLVE)
    RESOLVE(void, stop, (), ())
    RESOLVE(void, reset, (), ())
    pthread_mutex_lock(&gate);
    loaded = true;
    pthread_mutex_unlock(&gate);
    return 1;
}

// A late worker cannot undo a more recent cancellation from Settings or Quit.
void zonu_up_cancel(uint64_t next) {
    pthread_mutex_lock(&gate);
    generation = next;
    if (loaded) api.call_stop();
    pthread_mutex_unlock(&gate);
}
uint32_t zonu_up_resume(uint64_t ticket) {
    pthread_mutex_lock(&gate);
    bool ok = generation == ticket;
    if (ok && loaded) api.call_reset();
    pthread_mutex_unlock(&gate);
    return ok;
}

// Blood scopes join their children even when cancelled. Only after the book is saved and unlocked,
// a wedged system call must not keep the app alive. No swap can have started at this point.
void zonu_up_end(uint32_t code) { _exit((int)code); }

// Only for reopening the unchanged app after an unsuccessful explicit restart.
void zonu_up_release(void) {
    if (running >= 0) flock(running, LOCK_UN);
}
