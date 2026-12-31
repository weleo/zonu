// Reads what other apps put on a pasteboard. The app that offers it may hand it over only when asked, as slowly and as
// much of it as it likes, and macOS has neither a time limit nor a size to ask for first. So Zonu starts itself a second
// time for each read, only for that. That process has little memory, and it is ended when it takes too long.
#import <AppKit/AppKit.h>
#include <crt_externs.h>
#include <fcntl.h>
#include <mach-o/dyld.h>
#include <mach/mach.h>
#include <poll.h>
#include <signal.h>
#include <spawn.h>
#include <stdatomic.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;
void zonu_wake(void);
NSData *zonu_drag_pack(NSPasteboard *board);

static const char FLAG[] = "--zonu-read-board";
// The usual read takes about 15 ms, so waiting this long keeps it in order with what is typed next.
static const int64_t AT_ONCE = 100 * NSEC_PER_MSEC;
static const uint64_t DEADLINE = 5 * NSEC_PER_SEC;
static const size_t MOST_BYTES = 4000000;
static const rlim_t MEMORY = 64 << 20;
static const NSUInteger AT_A_TIME = 4;

// ---- In the second process ----

static void quit(int number) { _exit(4); }

// What it has already is not counted. Only once the pasteboard is open, because the system sets much aside until then.
static BOOL limit(void) {
    task_vm_info_data_t now;
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&now, &count) != KERN_SUCCESS) return NO;
    rlim_t most = now.virtual_size + MEMORY;
    return !setrlimit(RLIMIT_AS, &(struct rlimit){most, most});
}

// The first thing in main. Started for this, it never gets any further: no window, no to-dos.
void zonu_board_serve(void) {
    int argc = *_NSGetArgc();
    char **argv = *_NSGetArgv();
    if (argc < 2 || strcmp(argv[1], FLAG)) return;
    if (argc != 5) _exit(2);
    // Also when Zonu is gone. And running out of memory is no crash to tell anyone about.
    alarm(DEADLINE / NSEC_PER_SEC + 1);
    for (int i = 0; i < 6; i++) signal((int[]){SIGABRT, SIGBUS, SIGILL, SIGSEGV, SIGSYS, SIGTRAP}[i], quit);
    @autoreleasepool {
        NSPasteboard *board = [NSPasteboard pasteboardWithName:@(argv[2])];
        // Something else may be on it by now, or while it is read.
        NSInteger expected = strtoll(argv[3], NULL, 10);
        if (board.changeCount != expected || !board.types || !limit()) _exit(3);
        BOOL text = *argv[4] == 't';
        BOOL offered = text && [board availableTypeFromArray:@[NSPasteboardTypeString]];
        NSString *words = offered ? [board stringForType:NSPasteboardTypeString] : nil;
        // There is some, but it didn't fit.
        if (offered && !words) _exit(3);
        NSData *all = text ? [words dataUsingEncoding:NSUTF8StringEncoding] : zonu_drag_pack(board);
        if (all.length > MOST_BYTES || board.changeCount != expected) _exit(3);
        const char *at = all.bytes;
        for (size_t left = all.length; left;) {
            ssize_t n = write(STDOUT_FILENO, at, left);
            if (n <= 0) _exit(3);
            at += n;
            left -= n;
        }
    }
    _exit(0);
}

// ---- In Zonu ----

@interface ZonuRead : NSObject {
@public
    uint64_t number;
    dispatch_semaphore_t ended;
    // Belongs to the thread that reads until `done`.
    NSData *data;
    _Atomic BOOL done;
}
@end
@implementation ZonuRead
@end

static NSMutableArray<ZonuRead *> *reads;

// All it says before the deadline, or nil. Afterwards the process is gone in any case.
static NSData *collect(int from, pid_t child) {
    uint64_t end = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) + DEADLINE;
    NSMutableData *all = [NSMutableData new];
    char part[65536];
    BOOL whole = NO;
    while (!whole && all.length <= MOST_BYTES) {
        uint64_t now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
        if (now >= end) break;
        struct pollfd wait = {.fd = from, .events = POLLIN};
        int ready = poll(&wait, 1, (int)((end - now) / NSEC_PER_MSEC) + 1);
        if (ready < 0 && errno != EINTR) break;
        if (ready <= 0) continue;
        ssize_t n = read(from, part, sizeof part);
        if (n < 0 && errno != EINTR) break;
        if (n > 0) [all appendBytes:part length:n];
        whole = !n;
    }
    // It ends by itself right after the last byte.
    if (!whole) kill(child, SIGKILL);
    int status = 0;
    while (waitpid(child, &status, 0) < 0 && errno == EINTR) {}
    return whole && WIFEXITED(status) && !WEXITSTATUS(status) && all.length <= MOST_BYTES ? all : nil;
}

static pid_t start(NSPasteboard *board, const char *kind, int *from) {
    char path[4096], count[24];
    uint32_t size = sizeof path;
    int ends[2];
    if (_NSGetExecutablePath(path, &size) || pipe(ends)) return 0;
    fcntl(ends[0], F_SETFD, FD_CLOEXEC);
    snprintf(count, sizeof count, "%ld", (long)board.changeCount);
    posix_spawn_file_actions_t files;
    posix_spawn_file_actions_init(&files);
    posix_spawn_file_actions_addopen(&files, STDIN_FILENO, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_adddup2(&files, ends[1], STDOUT_FILENO);
    posix_spawn_file_actions_addopen(&files, STDERR_FILENO, "/dev/null", O_WRONLY, 0);
    posix_spawnattr_t how;
    posix_spawnattr_init(&how);
    posix_spawnattr_setflags(&how, POSIX_SPAWN_CLOEXEC_DEFAULT);
    pid_t child = 0;
    char *words[] = {path, (char *)FLAG, (char *)board.name.UTF8String, count, (char *)kind, NULL};
    if (posix_spawn(&child, path, &files, &how, words, environ)) child = 0;
    posix_spawnattr_destroy(&how);
    posix_spawn_file_actions_destroy(&files);
    close(ends[1]);
    if (!child) close(ends[0]);
    *from = ends[0];
    return child;
}

// The number to ask with, or 0. Main thread only, like everything below.
static uint64_t begin(NSPasteboard *board, const char *kind) {
    static uint64_t last;
    if (!reads) reads = [NSMutableArray new];
    int from;
    pid_t child = reads.count < AT_A_TIME ? start(board, kind, &from) : 0;
    if (!child) return 0;
    ZonuRead *read = [ZonuRead new];
    read->number = ++last;
    read->ended = dispatch_semaphore_create(0);
    [reads addObject:read];
    [NSThread detachNewThreadWithBlock:^{
        read->data = collect(from, child);
        close(from);
        atomic_store(&read->done, YES);
        dispatch_semaphore_signal(read->ended);
        zonu_wake();
    }];
    dispatch_semaphore_wait(read->ended, dispatch_time(DISPATCH_TIME_NOW, AT_ONCE));
    return read->number;
}

uint64_t zonu_board_text(void) { return begin(NSPasteboard.generalPasteboard, "t"); }
uint64_t zonu_board_things(NSPasteboard *board) { return begin(board, "d"); }

enum { READING, WHOLE, FAILED };

static ZonuRead *find(uint64_t number) {
    for (ZonuRead *read in reads) if (read->number == number) return read;
    return nil;
}

uint32_t zonu_board_state(uint64_t number) {
    ZonuRead *read = find(number);
    return !read ? FAILED : !atomic_load(&read->done) ? READING : read->data ? WHOLE : FAILED;
}

// Copies what was read and forgets it. Without enough room it only says how much it needs.
uint64_t zonu_board_take(uint64_t number, uint8_t *out, size_t room) {
    ZonuRead *read = find(number);
    if (!read || !atomic_load(&read->done)) return 0;
    uint64_t need = read->data.length;
    if (room < need) return need;
    [read->data getBytes:out length:need];
    [reads removeObject:read];
    return need;
}
