// The listener of ./tools/idle.sh. It isn't part of Zonu: DYLD_INSERT_LIBRARIES loads it beside a build of it. It opens the
// windows the run asks for, lets them come to rest, and counts how often the process was woken and how often the loop asked
// AppKit for events. Other programs may keep this Mac busy meanwhile: that moves times, but not these counts. Compiled without ARC.
// ZONU_IDLE_OPEN names the menu items to choose first, with | between them. ZONU_IDLE_WINDOWS says how many windows there
// are then. With ZONU_IDLE_POKE it disturbs the rest instead and writes down how soon the loop answers, and with
// ZONU_IDLE_GROW, which names a menu item, how Quick Add changes its size.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <libproc.h>
#include <stdatomic.h>

static _Atomic long polls;
static int windows;
static double seconds;
static FILE *out;
static id busy;

// In ms.
static double now(void) { return CACurrentMediaTime() * 1000; }

static void after(double ms, dispatch_queue_t queue, dispatch_block_t what) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(ms * NSEC_PER_MSEC)), queue, what);
}

static void swap(Class class, SEL name, IMP ours, void *theirs) {
    Method method = class_getInstanceMethod(class, name);
    *(IMP *)theirs = method_getImplementation(method);
    method_setImplementation(method, ours);
}

// The toolkit ends each of its polls with this, one poll for each window and turn.
static void (*update)(id, SEL);
static _Atomic double called;
static void see_update(id app, SEL name) {
    atomic_fetch_add(&polls, 1);
    double at = atomic_exchange(&called, 0);
    if (at) fprintf(out, "another thread %.2f\n", now() - at);
    update(app, name);
}

// The windows that can be seen now. Quick Add closes when another app takes the keyboard, and then the run doesn't count.
static int shown(void) {
    int n = 0;
    for (NSWindow *w in NSApp.windows) if (w.visible && w.canBecomeKeyWindow) n++;
    return n;
}

static struct rusage_info_v4 usage(void) {
    struct rusage_info_v4 u = {0};
    proc_pid_rusage(getpid(), RUSAGE_INFO_V4, (rusage_info_t *)&u);
    return u;
}

static void done(void) {
    fclose(out);
    _exit(0);
}

static void rest(void) {
    int before = shown();
    struct rusage_info_v4 a = usage();
    long p = polls;
    // This one timer is in the count, too.
    after(seconds * 1000, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        struct rusage_info_v4 b = usage();
        long q = polls;
        dispatch_async(dispatch_get_main_queue(), ^{
            fprintf(out, "%d %d %llu %.1f %.1f\n", before, shown(), b.ri_interrupt_wkups - a.ri_interrupt_wkups,
                    (double)(q - p) / windows, ((b.ri_user_time + b.ri_system_time) - (a.ri_user_time + a.ri_system_time)) / 1e6);
            done();
        });
    });
}

// MARK: whether the loop still answers at once

static double posted;
static void (*title)(id, SEL, id);
static void see_title(id window, SEL name, NSString *to) {
    // tools/idle.blood says in a title what it has done.
    NSRange word = [to rangeOfString:@" " options:NSBackwardsSearch];
    if (posted && word.length) fprintf(out, "%s %.2f\n", [to substringFromIndex:word.location + 1].UTF8String, now() - posted);
    title(window, name, to);
}

static bool asked(const char *name) { const char *v = getenv(name); return v && *v; }

static void poke(int round) {
    NSMutableArray<NSWindow *> *all = [NSMutableArray array];
    for (NSWindow *w in NSApp.windows) if (w.visible && [w.title hasPrefix:@"idle"]) [all addObject:w];
    if (round == 20 || !all.count) { done(); return; }
    NSWindow *w = all[round % all.count];
    NSPoint at = NSMakePoint(w.contentView.bounds.size.width / 2, w.contentView.bounds.size.height / 2);
    double t = NSProcessInfo.processInfo.systemUptime;
    posted = now();
    for (int up = 0; up < 2; up++)
        [NSApp postEvent:[NSEvent mouseEventWithType:up ? NSEventTypeLeftMouseUp : NSEventTypeLeftMouseDown location:at modifierFlags:0 timestamp:t
            windowNumber:w.windowNumber context:nil eventNumber:round clickCount:1 pressure:up ? 0 : 1] atStart:NO];
    // As zonu_wake does for a worker that has finished.
    after(700, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        called = now();
        [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0
            windowNumber:0 context:nil subtype:0 data1:0 data2:0] atStart:NO];
    });
    after(1000, dispatch_get_main_queue(), ^{ poke(round + 1); });
}

// Opens and closes a drawer of Quick Add from the menu, and writes down each step in which the panel grows or shrinks.
static void (*resize)(id, SEL, NSRect, BOOL);
static void see_size(NSWindow *window, SEL name, NSRect to, BOOL draw) {
    if (posted && [window isKindOfClass:NSPanel.class] && NSHeight(to) != NSHeight(window.frame)) fprintf(out, "step %.2f\n", now() - posted);
    resize(window, name, to, draw);
}

static bool choose(NSString *wanted) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        for (NSMenuItem *item in top.submenu.itemArray)
            if ([item.title isEqualToString:wanted] && [NSStringFromSelector(item.action) isEqualToString:@"choose:"])
                return [NSApp sendAction:item.action to:item.target from:item];
    fprintf(out, "no menu item %s\n", wanted.UTF8String);
    return false;
}

static void grow(int round) {
    if (round == 10 || shown() < 2) { done(); return; }
    fprintf(out, "round %d\n", round);
    posted = now();
    choose(@(getenv("ZONU_IDLE_GROW")));
    after(700, dispatch_get_main_queue(), ^{ grow(round + 1); });
}

// MARK: the start

static void open_up(void) {
    const char *what = getenv("ZONU_IDLE_OPEN");
    double at = 0;
    for (NSString *name in [@(what ?: "") componentsSeparatedByString:@"|"]) {
        if (!name.length) continue;
        NSString *wanted = [name copy];
        after(at, dispatch_get_main_queue(), ^{
            if (!choose(wanted)) done();
        });
        at += 700;
    }
    after(at + 7000, dispatch_get_main_queue(), ^{ if (asked("ZONU_IDLE_GROW")) grow(0); else if (asked("ZONU_IDLE_POKE")) poke(0); else rest(); });
}

__attribute__((constructor)) static void listen_in(void) {
    const char *log = getenv("ZONU_IDLE_LOG"), *n = getenv("ZONU_IDLE_WINDOWS"), *s = getenv("ZONU_IDLE_SECONDS");
    // What Zonu starts must not listen as well.
    unsetenv("DYLD_INSERT_LIBRARIES");
    if (!log || !(out = fopen(log, "w"))) return;
    windows = MAX(1, n ? atoi(n) : 1);
    seconds = s ? atof(s) : 30;
    // All runs under the same conditions, whether in front or not: macOS would put off the timers of an app nobody sees.
    busy = [[NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep reason:@"Counting wake-ups"] retain];
    swap(NSApplication.class, @selector(updateWindows), (IMP)see_update, &update);
    if (asked("ZONU_IDLE_POKE")) swap(NSWindow.class, @selector(setTitle:), (IMP)see_title, &title);
    if (asked("ZONU_IDLE_GROW")) swap(NSWindow.class, @selector(setFrame:display:), (IMP)see_size, &resize);
    after(3000, dispatch_get_main_queue(), ^{ open_up(); });
}
