// Run with ./mac/drag_test.sh. Another process offers something on a pasteboard of its own and is slow, or gives far too much.
#import "drop.m"
#import "board.m"
#include <assert.h>
#include <mach/mach.h>
#include <mach-o/dyld.h>

void zonu_wake(void) {}
void zonu_board_serve(void);
static int failures;
#define check(ok) do { if (!(ok)) { fprintf(stderr, "failed: %s\n", #ok); failures++; } } while (0)

@interface Hostile : NSObject <NSPasteboardItemDataProvider>
@end
@implementation Hostile
- (void)pasteboard:(NSPasteboard *)board item:(NSPasteboardItem *)item provideDataForType:(NSString *)type {
    NSString *mode = NSProcessInfo.processInfo.arguments[2];
    if ([mode isEqual:@"huge"]) {
        NSMutableData *all = [NSMutableData dataWithLength:200 << 20];
        memset(all.mutableBytes, 'a', all.length);
        [item setData:all forType:type];
        return;
    }
    [NSThread sleepForTimeInterval:[mode isEqual:@"slow"] ? 2 : 30];
    [item setString:@"Tea" forType:type];
}
@end

// Only what a drop reads of it.
@interface Drag : NSObject {
@public
    NSPasteboard *board;
    id source;
}
@end
@implementation Drag
- (id)draggingSource { return source; }
- (NSPasteboard *)draggingPasteboard { assert(!source); return board; }
- (NSPoint)draggingLocation { return NSMakePoint(3, 4); }
@end

static double now(void) { return NSProcessInfo.processInfo.systemUptime; }

static int offer(const char *name) {
    alarm(40);
    NSPasteboardItem *item = [NSPasteboardItem new];
    [item setDataProvider:[Hostile new] forTypes:@[NSPasteboardTypeString]];
    NSPasteboard *board = [NSPasteboard pasteboardWithName:@(name)];
    [board clearContents];
    [board writeObjects:@[item]];
    puts("ready");
    fflush(stdout);
    [NSRunLoop.currentRunLoop addPort:[NSPort port] forMode:NSDefaultRunLoopMode];
    while (YES) [NSRunLoop.currentRunLoop runUntilDate:NSDate.distantFuture];
}

static ZonuZone *zone;

static NSTask *hostile(NSString *mode, NSPasteboard *board) {
    NSTask *app = [NSTask new];
    app.executableURL = NSBundle.mainBundle.executableURL;
    app.arguments = @[@"offer", mode, board.name];
    NSPipe *said = [NSPipe pipe];
    app.standardOutput = said;
    assert([app launchAndReturnError:nil]);
    assert([said.fileHandleForReading readDataOfLength:6].length == 6);
    return app;
}

// Drops it and returns how long that held up the window.
static double let_go(NSPasteboard *board, BOOL *took) {
    Drag *drag = [Drag new];
    drag->board = board;
    double start = now();
    *took = [zone performDragOperation:(id<NSDraggingInfo>)drag];
    return now() - start;
}

static uint32_t wait_for(uint64_t read, double most) {
    for (double end = now() + most; !zonu_board_state(read) && now() < end;) usleep(5000);
    return zonu_board_state(read);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        // Run the actual spawn and pipe path, including failures after a partial response.
        if (argc == 5 && !strcmp(argv[1], FLAG)) {
            if (!strcmp(argv[4], "closed")) { close(1); sleep(8); _exit(0); }
            if (!strcmp(argv[4], "killed")) { kill(getpid(), SIGKILL); _exit(1); }
            if (!strcmp(argv[4], "partial")) { write(1, "Tea", 3); _exit(1); }
            if (!strcmp(argv[4], "large")) {
                char bytes[65536] = {};
                for (int i = 0; i < 62; i++) if (write(1, bytes, sizeof bytes) < 0) break;
                _exit(0);
            }
            if (!strcmp(argv[4], "inherited")) {
                if (getenv("ZONU_TEST_SECRET") || fcntl(77, F_GETFD) != -1) _exit(1);
                _exit(0);
            }
        }
        zonu_board_serve();
        if (argc == 4 && !strcmp(argv[1], "offer")) return offer(argv[3]);
        zone = [[ZonuZone alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
        NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
        BOOL took;
        uint8_t out[16];

        // A local drag must never reach the reader, even if its text could have made a to-do.
        Drag *local = [Drag new];
        local->source = [NSObject new];
        check([zone draggingEntered:(id<NSDraggingInfo>)local] == NSDragOperationNone);
        check(![zone performDragOperation:(id<NSDraggingInfo>)local] && !zonu_drop_take());

        // The usual one is there at once.
        [board clearContents];
        assert([board setString:@"Tea" forType:NSPasteboardTypeString]);
        let_go(board, &took);
        // The pointer can leave before the app has taken the pending drop.
        [zone draggingExited:nil];
        check(state == DROPPED);
        uint64_t read = zonu_drop_take();
        check(took && wait_for(read, 5) == 1 && zonu_board_take(read, out, sizeof out) == 6 && !memcmp(out, "tTea\0", 6));
        check(!zonu_board_take(read, out, sizeof out) && !zonu_drop_take());

        // An already completed clipboard read can wait behind a dialog.
        read = begin(board, "t");
        check(wait_for(read, 5) == 1);
        [board clearContents];
        assert([board setString:@"Tea" forType:NSPasteboardTypeString]);
        check(zonu_board_state(read) == FAILED);
        zonu_board_take(read, out, sizeof out);

        // Clipboard text has no framing. Joining the two sides of a zero could repair a link.
        [board clearContents];
        assert([board setData:[NSData dataWithBytes:"A\0B" length:3] forType:NSPasteboardTypeString]);
        read = begin(board, "t");
        check(wait_for(read, 5) == FAILED && !zonu_board_take(read, out, sizeof out));

        assert(setenv("ZONU_TEST_SECRET", "test", 1) == 0 && dup2(0, 77) == 77);
        read = begin(board, "inherited");
        check(wait_for(read, 5) == WHOLE);
        zonu_board_take(read, out, sizeof out);
        close(77);
        for (NSString *kind in @[@"partial", @"large", @"killed", @"closed"]) {
            read = begin(board, kind.UTF8String);
            check(read && wait_for(read, 6) == FAILED);
            check(!zonu_board_take(read, out, sizeof out));
        }

        // A slow one keeps nothing waiting and still arrives.
        NSTask *app = hostile(@"slow", board);
        check(let_go(board, &took) < 1 && took);
        read = zonu_drop_take();
        check(!zonu_board_state(read));
        check(wait_for(read, 5) == 1 && zonu_board_take(read, out, sizeof out) == 6 && !memcmp(out, "tTea\0", 6));
        [app terminate];

        // What takes the place of a slow one is not mistaken for it.
        app = hostile(@"slow", board);
        let_go(board, &took);
        [board clearContents];
        assert([board setString:@"Other" forType:NSPasteboardTypeString]);
        read = zonu_drop_take();
        check(wait_for(read, 6) == 2 && !zonu_board_take(read, out, sizeof out));
        [app terminate];

        // One that never answers is given up.
        app = hostile(@"never", board);
        double start = now();
        check(let_go(board, &took) < 1 && took);
        read = zonu_drop_take();
        check(wait_for(read, 8) == 2 && now() - start < 7 && !zonu_board_take(read, out, sizeof out));
        [app terminate];

        // Far too much never gets into this process.
        app = hostile(@"huge", board);
        task_vm_info_data_t info;
        mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
        task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
        uint64_t before = info.ledger_phys_footprint_peak;
        let_go(board, &took);
        read = zonu_drop_take();
        check(!read || (wait_for(read, 8) && !zonu_board_take(read, out, sizeof out)));
        count = TASK_VM_INFO_COUNT;
        task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
        check(info.ledger_phys_footprint_peak - before < 8 << 20);
        [app terminate];
        // Quitting while the promise is still pending must reap the child.
        app = hostile(@"never", board);
        read = begin(board, "t");
        check(read && !zonu_board_state(read));
        zonu_board_stop();
        check(!reads.count);
        [app terminate];
        [board releaseGlobally];
    }
    return failures != 0;
}
