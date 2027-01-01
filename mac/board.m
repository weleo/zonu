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

void zonu_wake(void);
NSData *zonu_drag_pack(NSPasteboard *board);

static const char FLAG[] = "--zonu-read-board";
// The usual read takes about 15 ms, so waiting this long keeps it in order with what is typed next.
static const int64_t AT_ONCE = 50 * NSEC_PER_MSEC;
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
        if (!limit() || board.changeCount != expected) _exit(3);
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
    uint64_t number, deadline;
    pid_t child;
    NSPasteboard *clipboard;
    NSInteger generation;
    dispatch_semaphore_t ended;
    // Belongs to the thread that reads until `done`.
    NSData *data;
    _Atomic BOOL done;
}
@end
@implementation ZonuRead
@end

static NSMutableArray<ZonuRead *> *reads;
static dispatch_group_t workers;

// Even an updater restart must leave no process behind. Only the collecting thread reaps it.
void zonu_board_stop(void) {
    for (ZonuRead *read in reads) @synchronized (read) {
        if (read->child) kill(read->child, SIGKILL);
    }
    if (workers) dispatch_group_wait(workers, DISPATCH_TIME_FOREVER);
    [reads removeAllObjects];
}

// All it says before the deadline, or nil. Afterwards the process is gone in any case.
static NSData *collect(int from, ZonuRead *job) {
    uint64_t end = job->deadline;
    NSMutableData *all = [NSMutableData new];
    char part[65536];
    BOOL whole = NO;
    while (!whole) {
        uint64_t now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
        if (now >= end) break;
        struct pollfd wait = {.fd = from, .events = POLLIN};
        int ready = poll(&wait, 1, (int)((end - now) / NSEC_PER_MSEC) + 1);
        if (ready < 0 && errno != EINTR) break;
        if (ready <= 0) continue;
        ssize_t n = read(from, part, sizeof part);
        if (n < 0 && errno != EINTR) break;
        if (n > 0 && (size_t)n > MOST_BYTES - all.length) break;
        if (n > 0 && job->clipboard && memchr(part, 0, n)) break;
        if (n > 0) [all appendBytes:part length:n];
        whole = !n;
    }
    // EOF is not an exit. Keep the deadline until the child has actually been reaped.
    for (;;) {
        @synchronized (job) {
            if (clock_gettime_nsec_np(CLOCK_UPTIME_RAW) >= end) whole = NO;
            if (!whole) kill(job->child, SIGKILL);
            int status = 0;
            pid_t pid;
            do { pid = waitpid(job->child, &status, whole ? WNOHANG : 0); } while (pid < 0 && errno == EINTR);
            if (pid != 0) {
                job->child = 0;
                return pid > 0 && whole && WIFEXITED(status) && !WEXITSTATUS(status) ? all : nil;
            }
        }
        usleep(250);
    }
}

static pid_t start(NSPasteboard *board, NSInteger generation, const char *kind, int *from) {
    char path[4096], count[24];
    uint32_t size = sizeof path;
    int ends[2];
    if (_NSGetExecutablePath(path, &size) || path[0] != '/' || pipe(ends)) return 0;
    snprintf(count, sizeof count, "%ld", (long)generation);
    pid_t child = 0;
    posix_spawn_file_actions_t files;
    posix_spawnattr_t how;
    if (posix_spawn_file_actions_init(&files)) goto close_pipe;
    if (posix_spawnattr_init(&how)) goto free_files;
    // No book directory, credentials, open files or inherited signal mask.
    char *words[] = {path, (char *)FLAG, (char *)board.name.UTF8String, count, (char *)kind, NULL};
    char *environment[] = {NULL};
    sigset_t mask = 0, defaults = 0;
    sigaddset(&defaults, SIGALRM);
    if (posix_spawn_file_actions_adddup2(&files, ends[1], STDOUT_FILENO) ||
        posix_spawn_file_actions_addopen(&files, STDIN_FILENO, "/dev/null", O_RDONLY, 0) ||
        posix_spawn_file_actions_addopen(&files, STDERR_FILENO, "/dev/null", O_WRONLY, 0) ||
        posix_spawnattr_setsigmask(&how, &mask) || posix_spawnattr_setsigdefault(&how, &defaults) ||
        posix_spawnattr_setflags(&how, POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETSIGDEF) ||
        posix_spawn(&child, path, &files, &how, words, environment)) child = 0;
    posix_spawnattr_destroy(&how);
free_files:
    posix_spawn_file_actions_destroy(&files);
close_pipe:
    close(ends[1]);
    if (!child) close(ends[0]);
    *from = ends[0];
    return child;
}

// The number to ask with, or 0. Main thread only, like everything below.
static uint64_t begin(NSPasteboard *board, const char *kind) {
    static uint64_t last;
    dispatch_time_t until = dispatch_time(DISPATCH_TIME_NOW, AT_ONCE);
    if (!reads) {
        reads = [NSMutableArray new];
        workers = dispatch_group_create();
    }
    if (reads.count >= AT_A_TIME) return 0;
    int from;
    ZonuRead *read = [ZonuRead new];
    read->generation = board.changeCount;
    if (*kind == 't') read->clipboard = board;
    read->deadline = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) + DEADLINE;
    read->child = start(board, read->generation, kind, &from);
    if (!read->child) return 0;
    read->number = ++last;
    read->ended = dispatch_semaphore_create(0);
    [reads addObject:read];
    dispatch_group_async(workers, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ @autoreleasepool {
        read->data = collect(from, read);
        close(from);
        atomic_store(&read->done, YES);
        dispatch_semaphore_signal(read->ended);
        zonu_wake();
    }});
    dispatch_semaphore_wait(read->ended, until);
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
    if (!read) return FAILED;
    if (!atomic_load(&read->done)) return READING;
    // A completed paste can sit behind a menu until the clipboard has a different owner.
    if (read->clipboard && read->clipboard.changeCount != read->generation) read->data = nil;
    return read->data ? WHOLE : FAILED;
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
