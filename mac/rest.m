// Lets the loop sleep with several windows open. The toolkit then asks AppKit for the next event for 16 ms at most, for hosts
// that have one queue for each window. On a Mac one queue serves them all, so that wait may be as long as with one window.
// turn.blood says how long. Only the toolkit knows whether it must not wait at all, and that is never changed here.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

static double rest;
static NSEvent *(*next)(id, SEL, NSEventMask, NSDate *, NSRunLoopMode, BOOL);

static NSEvent *patient(id app, SEL name, NSEventMask mask, NSDate *until, NSRunLoopMode mode, BOOL take) {
    // The first question of a poll is the only one that may wait. What a menu or a dialog asks meanwhile isn't meant.
    double ms = NSThread.isMainThread ? rest : 0;
    if (ms > 0) {
        rest = 0;
        // Blood 0.0.26 asks for whole milliseconds. Leave shorter deadlines, peeks and other modes alone.
        // If we were descheduled long enough to miss the 16 ms signature, just take the short turn.
        if (ms > 16 && take && mask == NSEventMaskAny && mode == NSDefaultRunLoopMode) {
            double left = until.timeIntervalSinceNow * 1000;
            if (left > 15 && left <= 16.01) until = [NSDate dateWithTimeIntervalSinceNow:ms / 1000];
        }
    }
    return next(app, name, mask, until, mode, take);
}

// How many ms the next poll may wait instead, or 0 to leave it alone. Main thread only.
void zonu_ax_rest(uint64_t ms) {
    if (!ms) { rest = 0; return; }
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Method method = class_getInstanceMethod(NSApplication.class, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:));
        if (!method) return;
        next = (void *)method_getImplementation(method);
        method_setImplementation(method, (IMP)patient);
    });
    rest = (double)ms;
}
