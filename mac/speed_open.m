// Opens Zonu once for the speed test, the way the Finder and the Dock do, through LaunchServices and in front, and watches it
// from outside. It isn't part of Zonu; ./tools/speed.sh builds it. What it prints is described in docs/speed.md.
//   speed_open state APP ..          what this Mac is doing right now, and whether one of these or any other Zonu is open
//   speed_open run NAME=VALUE ..     one launch
//     user=                          an empty folder that Zonu takes for the home folder of whoever uses this Mac. Required, too
//     id, app, home, kind, seed      required, as are display and refresh. The id is in the notes of the listener as well, so that the two can't be mixed up
//     at=X,Y,W,H                     where the window comes up, needed to watch it
//     listener=, log=                the library loaded beside Zonu, and where it writes its notes
//     display=, refresh=             what state said about the display when the run began. Anything else doesn't count
//     trial=1                        work beside it is noted and doesn't matter. People still do
//     ref=                           what the finished window looks like. It has to end up like that
//     model=                         where the kinds ref and ref-first leave what they ended up with, if nothing at all spoke against it
//     other=                         a finished window that this one has to look different from
//     scale=                         pixels of a picture per point, otherwise .5
//     pic=                           pictures of what was seen go to PIC-1.png and so on: always for film and ref, otherwise if something is wrong
// KIND: warm, ref, launch, film, ref-first, first, first-blind, clock, input, scroll, rest. Those that need the display watch it:
// ref, launch, film, ref-first, first and clock.
//   speed_open try                   tries out what it decides with, on made-up pictures and processes. Opens nothing
// Lines that begin with "private" name other programs of this Mac and never leave it (tools/speed_public.blood).
#import <AppKit/AppKit.h>
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <sys/proc.h>
#include <sys/sysctl.h>
#include <sys/time.h>

// Why there is no result. Something from outside came up (USED, BUSY, another Zonu RUNNING): the launch is done again. The test
// itself didn't work (WRONG): also done again, and too many end the run. Zonu FAILED: that is a result and never done again.
enum { LOCKED = 3, RUNNING = 4, CLOSED = 5, BLIND = 6, USED = 7, BUSY = 8, STRANGE = 9, WRONG = 10, FAILED = 11 };

static double now(void) { return CACurrentMediaTime() * 1000; }
static double in_ms(uint64_t ticks) {
    static mach_timebase_info_data_t base;
    if (!base.denom) mach_timebase_info(&base);
    return (double)ticks * base.numer / base.denom / 1e6;
}
static void wait_until(double ms) { if (now() < ms) usleep((useconds_t)((ms - now()) * 1000)); }

// MARK: this Mac

static bool can_see(void) {
    NSDictionary *session = CFBridgingRelease(CGSessionCopyCurrentDictionary());
    return session && ![session[@"CGSSessionScreenIsLocked"] boolValue] && [session[(id)kCGSessionOnConsoleKey] boolValue] && !CGDisplayIsAsleep(CGMainDisplayID());
}

// Seconds since somebody last touched the keyboard, mouse or trackpad.
static double idle(void) { return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGAnyInputEventType); }

// Any Zonu, whatever it is called: the installed one, a nightly, another test, or whatever name the measured one goes by.
static NSMutableSet *names;
static int running(void) {
    int found = 0;
    for (NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications) found += [app.bundleIdentifier hasPrefix:@"nu.zo.app"] || [names containsObject:app.bundleIdentifier ?: @""];
    return found;
}

static bool on_mains(void) {
    CFTypeRef power = IOPSCopyPowerSourcesInfo();
    bool mains = [(__bridge NSString *)IOPSGetProvidingPowerSourceType(power) isEqualToString:@kIOPMACPowerKey];
    CFRelease(power);
    return mains;
}

static NSString *display(void) {
    CGDisplayModeRef mode = CGDisplayCopyDisplayMode(CGMainDisplayID());
    NSString *text = [NSString stringWithFormat:@"%zu %zu %.0f", CGDisplayModeGetPixelWidth(mode), CGDisplayModeGetPixelHeight(mode), CGDisplayModeGetRefreshRate(mode)];
    CGDisplayModeRelease(mode);
    return text;
}

static NSString *refresh(void) {
    NSScreen *screen = NSScreen.mainScreen;
    return [NSString stringWithFormat:@"%.3f to %.3f ms", screen.minimumRefreshInterval * 1000, screen.maximumRefreshInterval * 1000];
}

// The Zonu that was opened, once it is certain which one that is. The guard reads both on its own queue, and they are set there.
static _Atomic pid_t opened;
static double requested;
static double spent(pid_t pid) {
    struct rusage_info_v6 u = { 0 };
    return proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&u) ? 0 : in_ms(u.ri_user_time + u.ri_system_time);
}

// A process number may be used again, so when it began belongs to it.
static NSString *key(pid_t pid, uint64_t born) { return [NSString stringWithFormat:@"%d %llu", pid, born]; }
static NSString *key_of(pid_t pid) {
    struct rusage_info_v6 u = { 0 };
    return proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&u) ? nil : key(pid, u.ri_proc_start_abstime);
}
// What all but `ours` are called, each name once. A Zonu that starts up looks like any other program at work until macOS says which
// process it is. So everything is noted, and ours is taken out afterwards. Otherwise just the slow launches would be done again.
static NSArray<NSString *> *others(NSDictionary<NSString *, NSString *> *found, NSString *ours) {
    NSMutableSet *all = [NSMutableSet new];
    for (NSString *who in found) if (![who isEqual:ours]) [all addObject:found[who]];
    return [all.allObjects sortedArrayUsingSelector:@selector(compare:)];
}

// Programs that build or test something: whoever they belong to, no time taken beside them counts. One that wasn't there the
// last time counts from its start, so that a short one between two looks doesn't escape. Notes each by its key.
static void look_for_work(NSMutableDictionary *found) {
    static const char *const names[] = { "blood", "clang", "ld", "swift-frontend", "swiftc", "xcodebuild", "cc1", "rustc", "cargo", "make", "ninja", "node", "zonu", "zonu-nightly", "probe", "bench" };
    static double before[100000], asked;
    pid_t all[8192];
    int count = proc_listallpids(all, sizeof all);
    double at = now();
    for (int i = 0; i < count; i++) {
        char name[64] = "";
        if (all[i] <= 0 || all[i] >= 100000 || !proc_name(all[i], name, sizeof name)) continue;
        for (size_t n = 0; n < sizeof names / sizeof *names; n++) {
            if (strcmp(name, names[n])) continue;
            struct rusage_info_v6 u = { 0 };
            if (proc_pid_rusage(all[i], RUSAGE_INFO_V6, (rusage_info_t *)&u)) continue;
            double spent = in_ms(u.ri_user_time + u.ri_system_time);
            bool fresh = in_ms(u.ri_proc_start_abstime) > asked;
            // Many of them only wait. More than a tenth of a processor is work.
            if (asked && spent - (fresh ? 0 : before[all[i]]) > (at - asked) * .1) found[key(all[i], u.ri_proc_start_abstime)] = @(name);
            before[all[i]] = spent;
        }
    }
    asked = at;
}

typedef struct { double busy, all; } Ticks;
static Ticks ticks(void) {
    host_cpu_load_info_data_t load;
    mach_msg_type_number_t size = HOST_CPU_LOAD_INFO_COUNT;
    if (host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, (host_info_t)&load, &size)) { fprintf(stderr, "macOS doesn't say how busy the processors are.\n"); exit(WRONG); }
    double rest = load.cpu_ticks[CPU_STATE_IDLE], used = (double)load.cpu_ticks[CPU_STATE_USER] + load.cpu_ticks[CPU_STATE_SYSTEM] + load.cpu_ticks[CPU_STATE_NICE];
    return (Ticks){ used, used + rest };
}
// How many processors were busy between two looks, `less` ms of processor time that are accounted for.
static double cores(Ticks a, Ticks b, double ms, double less) {
    if (b.all <= a.all || ms <= 0) return 0;
    return MAX(0, (b.busy - a.busy) / (b.all - a.all) * NSProcessInfo.processInfo.processorCount - less / ms);
}
// Work of other programs that a launch may have beside it: 15 % of all processors.
static double most_beside(void) { return .15 * NSProcessInfo.processInfo.processorCount; }

static double load_now(void) {
    double load[1] = { 0 };
    getloadavg(load, 1);
    return load[0];
}

static int state(void) {
    NSMutableDictionary *work = [NSMutableDictionary new];
    look_for_work(work);
    usleep(300000);
    look_for_work(work);
    NSProcessInfo *mac = NSProcessInfo.processInfo;
    // Asks whether capturing is allowed, and never for it.
    printf("busy %s\nidle %.0f\nseen %d\ncapture %d\nrunning %d\nmains %d\nsaving %d\nthermal %ld\nload %.2f\ndisplay %s\nrefresh %s\n",
        [others(work, nil) componentsJoinedByString:@","].UTF8String, idle(), can_see(), CGPreflightScreenCaptureAccess(), running(), on_mains(), mac.lowPowerModeEnabled,
        (long)mac.thermalState, load_now(), display().UTF8String, refresh().UTF8String);
    return 0;
}

// MARK: the guard

// Looks five times a second whether anything came up that makes this launch worthless. Every reason is noted once. Work and windows
// are noted by whose they are, because at first nobody knows which of them are Zonu's.
static NSMutableOrderedSet *reasons;
static NSMutableDictionary *work, *windows;
static dispatch_queue_t guards;
static dispatch_source_t guard;
static double busiest, most_spent;
static bool noted(NSString *reason) { @synchronized (reasons) { return [reasons containsObject:reason]; } }

// Where Zonu's window comes up, and the programs the eye leaves out because they were there before.
static CGRect place;
static NSMutableSet *known;
// Any other window there would be in the pictures.
static void look_for_windows(NSArray *all) {
    for (NSDictionary *window in all) {
        CGRect r;
        CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)window[(id)kCGWindowBounds], &r);
        pid_t owner = [window[(id)kCGWindowOwnerPID] intValue];
        if ([known containsObject:@(owner)] || owner == getpid() || !CGRectIntersectsRect(r, place)) continue;
        NSString *who = key_of(owner);
        if (who) @synchronized (reasons) { windows[who] = window[(id)kCGWindowOwnerName] ?: @"something"; }
    }
}
static NSArray *windows_now(void) { return CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID)); }

// `often` looks for other windows all along and not only at the end, which a launch that is timed is spared.
static void watch_out(NSString *shape, bool often) {
    double began = now();
    guards = dispatch_queue_create("guard", dispatch_queue_attr_make_with_qos_class(NULL, QOS_CLASS_UTILITY, 0));
    guard = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, guards);
    dispatch_source_set_timer(guard, DISPATCH_TIME_NOW, 200 * NSEC_PER_MSEC, 20 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(guard, ^{
        NSMutableDictionary *found = [NSMutableDictionary new];
        look_for_work(found);
        if (often) look_for_windows(windows_now());
        NSProcessInfo *mac = NSProcessInfo.processInfo;
        @synchronized (reasons) {
            [work addEntriesFromDictionary:found];
            if (mac.thermalState) [reasons addObject:@"hot"];
            if (mac.lowPowerModeEnabled) [reasons addObject:@"low-power"];
            if (!on_mains()) [reasons addObject:@"battery"];
            if (![display() isEqual:shape]) [reasons addObject:@"display-changed"];
            if (!can_see()) [reasons addObject:@"locked"];
            if (idle() * 1000 < now() - began) [reasons addObject:@"used"];
        }
        if (!opened) return;
        // Kept, because a Zonu that is gone at the end can't be asked any more, and its work would pass for somebody else's.
        double own = spent(opened);
        most_spent = MAX(most_spent, own);
        // A burst of work would drown in the average of half a minute, so once the launch is over, each second counts by itself.
        static Ticks last;
        static double last_at, last_spent;
        double at = now();
        if (at < requested + 2000 || at < last_at + 1000) return;
        Ticks a = ticks();
        if (last_at) {
            double beside = cores(last, a, at - last_at, MAX(0, own - last_spent));
            busiest = MAX(busiest, beside);
            if (beside > most_beside()) @synchronized (reasons) { [reasons addObject:@"processors"]; }
        }
        last = a;
        last_at = at;
        last_spent = own;
    });
    dispatch_resume(guard);
}
// After this the guard changes nothing any more: a look that had begun is over.
static void stop_watching(void) {
    dispatch_source_cancel(guard);
    dispatch_sync(guards, ^{});
}

// Everything that speaks against this launch. Who it was in detail is nobody else's business.
static NSArray<NSString *> *against(NSString *ours) {
    @synchronized (reasons) {
        NSMutableArray *all = [reasons.array mutableCopy];
        for (NSString *name in others(work, ours)) [all addObject:[@"work:" stringByAppendingString:name]];
        NSArray *there = others(windows, ours);
        if (there.count) [all addObject:@"window-of-another-program"];
        for (NSString *name in there) printf("private a window of %s\n", name.UTF8String);
        return all;
    }
}

// MARK: the eye

enum { KEPT = 256, CODES = 8192 };
// Pictures that differ in less than this share of their pixels count as the same: a caret may blink.
static const double SAME = .001;

// Notes every new picture on the display and when macOS says it was shown there.
@interface Eye : NSObject <SCStreamOutput>
@end

@implementation Eye {
    @public
    dispatch_queue_t queue;
    bool codes;
    double scale, last_change;
    double shown[KEPT], code_at[CODES];
    int changed[KEPT], code[CODES], count, lost, code_count;
    NSData *pictures[KEPT];
    // The size that was asked for. A picture of another one can't be looked at in fixed places.
    size_t across, down;
    bool odd;
    NSData *last;
}
// The listener numbers each picture of kind clock with 18 squares of 8 points at (24, 500): white, black, then 16 bits.
- (int)number_in:(const uint32_t *)px {
    int found = 0;
    for (int i = 0; i < 18; i++) {
        size_t x = (24 + i * 8 + 4) * scale, y = 504 * scale;
        uint32_t p = px[y * across + x];
        int light = ((p >> 16 & 255) + (p >> 8 & 255) + (p & 255)) / 3;
        if (light > 60 && light < 195) return -1;
        found = found << 1 | (light >= 195);
    }
    return found >> 16 == 2 ? found & 0xffff : -1;
}
- (void)stream:(SCStream *)stream didOutputSampleBuffer:(CMSampleBufferRef)sample ofType:(SCStreamOutputType)type {
    NSDictionary *about = [(__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(sample, false) firstObject];
    if ([about[SCStreamFrameInfoStatus] intValue] != SCFrameStatusComplete) return;
    CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
    CVPixelBufferLockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
    if (CVPixelBufferGetWidth(image) != across || CVPixelBufferGetHeight(image) != down) {
        odd = true;
        CVPixelBufferUnlockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
        return;
    }
    NSMutableData *px = [NSMutableData dataWithLength:across * down * 4];
    for (size_t y = 0; y < down; y++) memcpy((char *)px.mutableBytes + y * across * 4, (char *)CVPixelBufferGetBaseAddress(image) + y * CVPixelBufferGetBytesPerRow(image), across * 4);
    CVPixelBufferUnlockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
    double at = in_ms([about[SCStreamFrameInfoDisplayTime] unsignedLongLongValue]);
    const uint32_t *a = px.bytes, *b = last.bytes;
    int differ = b ? 0 : (int)(across * down);
    if (b) for (size_t i = 0; i < across * down; i++) differ += a[i] != b[i];
    if (!differ) return;
    if (codes) {
        // How much is new besides the number itself tells whether this picture answered something.
        int found = [self number_in:a];
        if (code_count < CODES) { code[code_count] = found; code_at[code_count] = at; }
        int own = 0;
        if (b) for (size_t y = 498 * scale; y < 510 * scale; y++) for (size_t x = 22 * scale; x < 170 * scale; x++) own += a[y * across + x] != b[y * across + x];
        if (code_count < CODES) printf("code %.4f %d %d\n", at, found, differ - own);
        code_count++;
    } else if (count < KEPT) {
        shown[count] = at;
        changed[count] = differ;
        pictures[count++] = px;
    } else lost++;
    if (differ > SAME * across * down) last_change = at;
    last = px;
}
@end

static SCContentFilter *only_new(void) {
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block SCShareableContent *all;
    [SCShareableContent getShareableContentWithCompletionHandler:^(SCShareableContent *content, NSError *error) {
        all = content;
        dispatch_semaphore_signal(done);
    }];
    dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
    for (SCDisplay *it in all.displays) {
        if (it.displayID != CGMainDisplayID()) continue;
        for (SCRunningApplication *app in all.applications) [known addObject:@(app.processID)];
        return [[SCContentFilter alloc] initWithDisplay:it excludingApplications:all.applications exceptingWindows:@[]];
    }
    return nil;
}

static SCStreamConfiguration *of(CGRect where, double scale) {
    SCStreamConfiguration *how = [SCStreamConfiguration new];
    how.sourceRect = where;
    how.width = where.size.width * scale;
    how.height = where.size.height * scale;
    how.pixelFormat = kCVPixelFormatType_32BGRA;
    how.showsCursor = NO;
    return how;
}

static SCStream *watch(Eye *eye, SCContentFilter *only, CGRect where) {
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    SCStreamConfiguration *how = of(where, eye->scale);
    eye->across = how.width;
    eye->down = how.height;
    how.minimumFrameInterval = CMTimeMake(1, 240);
    how.queueDepth = 8;
    eye->queue = dispatch_queue_create("eye", dispatch_queue_attr_make_with_qos_class(NULL, QOS_CLASS_USER_INTERACTIVE, 0));
    SCStream *stream = [[SCStream alloc] initWithFilter:only configuration:how delegate:nil];
    [stream addStreamOutput:eye type:SCStreamOutputTypeScreen sampleHandlerQueue:eye->queue error:nil];
    __block bool fine;
    [stream startCaptureWithCompletionHandler:^(NSError *error) {
        fine = !error;
        dispatch_semaphore_signal(done);
    }];
    dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
    return fine ? stream : nil;
}

// One picture of the window alone, for telling whether scrolling moved anything.
static NSData *still(pid_t pid) {
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block NSData *found;
    [SCShareableContent getShareableContentWithCompletionHandler:^(SCShareableContent *content, NSError *error) {
        SCWindow *ours;
        for (SCWindow *w in content.windows) if (w.owningApplication.processID == pid && w.onScreen && w.frame.size.width > 700) ours = w;
        if (!ours) { dispatch_semaphore_signal(done); return; }
        SCStreamConfiguration *how = [SCStreamConfiguration new];
        how.width = ours.frame.size.width / 2;
        how.height = ours.frame.size.height / 2;
        how.showsCursor = NO;
        [SCScreenshotManager captureImageWithFilter:[[SCContentFilter alloc] initWithDesktopIndependentWindow:ours] configuration:how completionHandler:^(CGImageRef image, NSError *e) {
            if (image) found = CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(image)));
            dispatch_semaphore_signal(done);
        }];
    }];
    dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));
    return found;
}

// The share of pixels that differ by more than 6 of 255 in any colour.
static double apart(const uint8_t *a, const uint8_t *b, size_t all) {
    size_t off = 0;
    for (size_t p = 0; p < all * 4; p += 4) off += MAX(MAX(abs(a[p] - b[p]), abs(a[p + 1] - b[p + 1])), abs(a[p + 2] - b[p + 2])) > 6;
    return (double)off / all;
}

static double lit(const uint8_t *px, size_t all) {
    size_t n = 0;
    for (size_t p = 0; p < all * 4; p += 4) n += px[p] + px[p + 1] + px[p + 2] > 0;
    return (double)n / all;
}

// How many colours there are at the right edge, where nothing but the wallpaper shows. Before it has arrived there is one.
static int wallpaper(const uint32_t *px, size_t across, size_t down, double scale) {
    static bool seen[4096];
    memset(seen, 0, sizeof seen);
    int n = 0;
    for (size_t y = 100 * scale; y < down - 40 * scale; y++) {
        uint32_t p = px[y * across + (size_t)(1173 * scale)];
        int colour = (p >> 20 & 15) << 8 | (p >> 12 & 15) << 4 | (p >> 4 & 15);
        n += !seen[colour];
        seen[colour] = true;
    }
    return n;
}

static bool save(NSData *px, size_t across, size_t down, NSString *to) {
    CGContextRef c = CGBitmapContextCreate((void *)px.bytes, across, down, 8, across * 4, NSColorSpace.sRGBColorSpace.CGColorSpace, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
    CGImageRef image = CGBitmapContextCreateImage(c);
    bool fine = [[[[NSBitmapImageRep alloc] initWithCGImage:image] representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:to atomically:YES];
    CGImageRelease(image);
    CGContextRelease(c);
    return fine;
}

// How long a launch may take, in ms. LIMIT in tools/speed_stats.blood is the same.
static const double PATIENCE = 8000, STILL = 600;
// Judged by when something was on the display, not by when this program got round to looking. With a listener that may be much later.
static bool late;
static bool in_time(double at, double from) { return at >= from && at <= from + PATIENCE; }

// What went wrong, the first of each. A fault of the test says nothing about Zonu. Whatever can't be explained counts against Zonu.
static NSString *wrong, *failed;
static void spoil(NSString *why) { wrong = wrong ?: why; }
static void fail(NSString *why) { failed = failed ?: why; }

// For each picture: when, the share that is new, the share that shows anything, and how far it is from the finished window and
// from the last picture. Then what is wrong with them, if anything is.
// A model for others, `finished`, is only kept in mind here: whether this launch counts at all is decided later.
static NSData *finished;
static void tell(Eye *eye, NSString *kind, NSString *ref, NSString *other, double from) {
    if (eye->odd) return spoil(@"a picture had another size than was asked for");
    if (eye->lost) return spoil(@"more pictures than can be kept");
    if (eye->count < 2) return spoil(@"nothing was seen");
    size_t all = eye->across * eye->down;
    NSData *end = eye->pictures[eye->count - 1];
    int colours = wallpaper(end.bytes, eye->across, eye->down, eye->scale);
    printf("wallpaper %d\n", colours);
    char size[16] = "";
    snprintf(size, sizeof size, "%zu %zu", eye->across, eye->down);
    NSData *head = [NSData dataWithBytes:size length:sizeof size];
    NSData *(^picture)(NSString *) = ^NSData *(NSString *path) {
        NSData *file = [NSData dataWithContentsOfFile:path];
        return file.length == head.length + all * 4 && !memcmp(file.bytes, head.bytes, head.length) ? [file subdataWithRange:NSMakeRange(head.length, all * 4)] : nil;
    };
    bool model = [kind hasPrefix:@"ref"];
    NSData *right = ref ? picture(ref) : end;
    if (!right) return spoil(@"no picture of the finished window in this size");
    if (other) {
        NSData *before = picture(other);
        double differ = before ? apart(end.bytes, before.bytes, all) : 0;
        printf("differs %.6f\n", differ);
        if (!before) return spoil(@"no picture of the window before the click");
        if (differ < .01) fail(@"the click changed nothing");
    }
    bool complete = false;
    for (int i = 0; i < eye->count; i++) {
        const uint8_t *px = eye->pictures[i].bytes;
        double some = lit(px, all), far = apart(px, right.bytes, all);
        if (!complete && eye->shown[i] > from && far <= SAME) {
            complete = true;
            if (!in_time(eye->shown[i], from)) { late = true; fail(@"the window was finished only after eight seconds"); }
        }
        if (eye->shown[i] <= from && some > SAME) spoil(@"something was there before Zonu was opened");
        printf("seen %.4f %.6f %.6f %.6f %.6f\n", eye->shown[i], (double)eye->changed[i] / all, some, far, apart(px, end.bytes, all));
    }
    // Without this, a window that never got its wallpaper would pass for finished once it is the model.
    if (colours < 8) fail(@"the wallpaper never came");
    if (apart(end.bytes, right.bytes, all) > SAME) {
        // Of two models that differ nobody knows which is right.
        if (model) spoil(@"two launches ended up looking different"); else fail(@"the window didn't end up looking as it should");
    }
    if (!model || wrong || failed) return;
    NSMutableData *file = [head mutableCopy];
    [file appendData:end];
    finished = file;
}

// Waits until nothing has changed for a while, and says whether it came to that in time.
static void settle(Eye *eye, double from) {
    __block double last;
    do { usleep(50000); dispatch_sync(eye->queue, ^{ last = eye->last_change; }); } while ((last < from || now() - last < STILL) && now() < from + PATIENCE + STILL && !noted(@"used"));
    printf("still %.4f\nsettled %.4f\n", now() - last, last);
    if (noted(@"used")) return;
    if (!in_time(last, from)) late = true;
    // Without any picture at all, what is said about windows below tells more.
    if (last >= from && (late || now() - last < STILL)) { late = true; fail(@"the window didn't come to rest within eight seconds"); }
}

// MARK: one launch

static bool usage(const char *what, pid_t pid) {
    struct rusage_info_v6 u = { 0 };
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&u)) return false;
    printf("%s %.4f %llu %llu %.4f\n", what, now(), u.ri_phys_footprint, u.ri_lifetime_max_phys_footprint, in_ms(u.ri_user_time + u.ri_system_time));
    return true;
}

// One that crashed may still have a number for a moment.
static bool alive(pid_t pid) {
    struct proc_bsdinfo it;
    return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &it, sizeof it) == sizeof it && it.pbi_status != SZOMB;
}

// Whoever stops the test doesn't want a Zonu left over. Only the one this program opened, and only once that is certain.
static void stop(int signal) {
    if (opened) kill(opened, SIGKILL);
    _exit(130);
}

static bool is_ours(pid_t pid, NSString *exe, double since) {
    char path[PROC_PIDPATHINFO_MAXSIZE] = "";
    struct proc_bsdinfo it;
    if (proc_pidpath(pid, path, sizeof path) <= 0 || proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &it, sizeof it) != sizeof it) return false;
    return [@(path).stringByResolvingSymlinksInPath isEqual:exe] && it.pbi_start_tvsec * 1000. + it.pbi_start_tvusec / 1000. >= since;
}

// What a process was told as `name` when it began, as macOS keeps it.
static NSString *told(pid_t pid, const char *name) {
    int what[] = { CTL_KERN, KERN_PROCARGS2, pid };
    NSMutableData *all = [NSMutableData dataWithLength:1 << 20];
    size_t n = all.length - 1, length = strlen(name);
    char *text = all.mutableBytes;
    if (sysctl(what, 3, text, &n, NULL, 0) || n <= sizeof(int)) return nil;
    for (size_t i = sizeof(int); i < n; i += strlen(text + i) + 1) if (!strncmp(text + i, name, length) && text[i + length] == '=') return @(text + i + length + 1);
    return nil;
}

static int refuse(int why, NSString *what) {
    printf("refused %s\n", what.UTF8String);
    fprintf(stderr, "%s\n", what.UTF8String);
    return why;
}

static int launch(NSDictionary<NSString *, NSString *> *ask) {
    NSString *kind = ask[@"kind"], *log = ask[@"log"], *listener = ask[@"listener"];
    bool trial = [ask[@"trial"] isEqual:@"1"];
    printf("attempt %s\nkind %s\nseed %s\ntrial %d\n", ask[@"id"].UTF8String, kind.UTF8String, ask[@"seed"].UTF8String, trial);
    if (!can_see()) return refuse(LOCKED, @"The screen is locked or asleep, so nothing opened now would be in front.");
    [names addObject:[NSBundle bundleWithPath:ask[@"app"]].bundleIdentifier ?: @""];
    if (running()) return refuse(RUNNING, @"Zonu is running.");
    if (idle() < 10) return refuse(USED, @"Somebody is using this Mac.");
    NSString *part = [log stringByAppendingString:@".part"];
    if (log && (!access(log.fileSystemRepresentation, F_OK) || !access(part.fileSystemRepresentation, F_OK))) return refuse(WRONG, @"There are notes from another launch under this name.");
    IOPMAssertionID awake;
    IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep, kIOPMAssertionLevelOn, CFSTR("Speed test of Zonu"), &awake);

    NSURL *app = [NSURL fileURLWithPath:ask[@"app"]].URLByResolvingSymlinksInPath;
    NSString *exe = [NSBundle bundleWithURL:app].executablePath.stringByResolvingSymlinksInPath;
    if (!exe) return 64;
    reasons = [NSMutableOrderedSet new];
    work = [NSMutableDictionary new];
    windows = [NSMutableDictionary new];
    known = [NSMutableSet new];
    NSMutableDictionary *env = [@{ @"HOME": ask[@"user"], @"ZONU_HOME": ask[@"home"] } mutableCopy];
    if (listener) [env addEntriesFromDictionary:@{ @"ZONU_SPEED": kind, @"ZONU_SPEED_ID": ask[@"id"], @"ZONU_SPEED_LOG": log, @"ZONU_SPEED_SEED": ask[@"seed"], @"DYLD_INSERT_LIBRARIES": listener }];

    Eye *eye;
    SCStream *stream;
    if ([@[@"ref", @"launch", @"film", @"ref-first", @"first", @"clock"] containsObject:kind]) {
        double x, y, w, h;
        if (sscanf(ask[@"at"].UTF8String ?: "", "%lf,%lf,%lf,%lf", &x, &y, &w, &h) != 4) return 64;
        // The wallpaper is looked at 1173 points from the left, and the listener's number stands 500 from the top.
        if (w < 1180 || h < 520) return refuse(BLIND, @"Zonu's window is smaller than the test knows it, so it would look in the wrong places.");
        place = CGRectMake(x, y, w, h);
        SCContentFilter *only = only_new();
        eye = [Eye new];
        eye->scale = ask[@"scale"].doubleValue ?: .5;
        eye->codes = [kind isEqual:@"clock"];
        stream = only ? watch(eye, only, place) : nil;
        if (!stream) return refuse(BLIND, @"The screen can't be captured. Allow it for your terminal in System Settings, Privacy & Security, Screen Recording.");
        printf("display %u %s\nscale %.2f\n", CGMainDisplayID(), display().UTF8String, eye->scale);
    }
    // Whatever the launch before set in motion comes to rest, and shows whether anything else is going on.
    if (![ask[@"display"] isEqual:display()] || ![ask[@"refresh"] isEqual:refresh()]) [reasons addObject:@"display-changed"];
    watch_out(ask[@"display"], [kind isEqual:@"film"]);
    Ticks a = ticks();
    double at = now();
    usleep(500000);
    double beside = cores(a, ticks(), now() - at, 0);
    NSArray *so_far = against(nil);
    bool busy = [so_far containsObject:@"display-changed"] || (!trial && (so_far.count || beside > most_beside()));
    printf("before %.3f %.2f %s\n", beside, load_now(), [so_far componentsJoinedByString:@","].UTF8String);
    if (noted(@"used")) return refuse(USED, @"somebody used this Mac");
    if (busy) return refuse(BUSY, [NSString stringWithFormat:@"Something else keeps this Mac busy: %.1f processors %@", beside, [so_far componentsJoinedByString:@","]]);

    NSWorkspaceOpenConfiguration *how = [NSWorkspaceOpenConfiguration configuration];
    how.activates = YES;
    how.addsToRecentItems = NO;
    // Never one that is already there, which might be somebody's own.
    how.createsNewApplicationInstance = YES;
    how.environment = env;
    __block NSRunningApplication *zonu;
    __block NSError *trouble;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    struct timeval clock;
    gettimeofday(&clock, NULL);
    double since = clock.tv_sec * 1000. + clock.tv_usec / 1000., from = now();
    a = ticks();
    [NSWorkspace.sharedWorkspace openApplicationAtURL:app configuration:how completionHandler:^(NSRunningApplication *it, NSError *error) {
        zonu = it;
        trouble = error;
        dispatch_semaphore_signal(done);
    }];
    dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC));
    if (!zonu) {
        printf("private %s\n", trouble.localizedDescription.UTF8String ?: "no word from macOS");
        return refuse(CLOSED, @"macOS didn't open Zonu.");
    }
    pid_t pid = zonu.processIdentifier;
    // Not ours means hands off, whatever it is.
    if (!is_ours(pid, exe, since)) return refuse(STRANGE, [NSString stringWithFormat:@"macOS gave us process %d, which isn't the Zonu we asked for. It was left alone.", pid]);
    // The to-dos and the updater go by these two. Without them Zonu would reach for somebody's own, so it is stopped at once, without
    // the chance to do anything while it quits. It asks for updates half a minute after the start at the earliest.
    if (!([told(pid, "HOME") isEqual:ask[@"user"]] && [told(pid, "ZONU_HOME") isEqual:ask[@"home"]]) && is_ours(pid, exe, since)) {
        kill(pid, SIGKILL);
        return refuse(STRANGE, @"Zonu wasn't told about its scratch folders. It was stopped.");
    }
    NSString *ours = key_of(pid);
    dispatch_sync(guards, ^{ requested = from; opened = pid; });
    printf("request %.4f\npid %d\nexe %s\n", from, pid, exe.UTF8String);

    // As soon as somebody is back, the window gets out of the way.
    bool alone = true;
    // The listener makes this file the moment Zonu opens any other to-dos than the made-up ones.
    NSString *alarm = [log stringByAppendingString:@".strange"];
    bool (^foreign)(void) = ^bool { return alarm && !access(alarm.fileSystemRepresentation, F_OK); };
    if ([kind isEqual:@"rest"]) {
        for (int i = 0; i <= 120 && (alone = !noted(@"used")); i++) {
            wait_until(from + i * 250);
            if (usage("rest", pid)) continue;
            // Half a trace is none. If Zonu is gone, that is told below.
            if (alive(pid)) spoil(@"macOS stopped saying how much memory Zonu uses");
            break;
        }
    } else if (listener) {
        NSData *before;
        NSString *still_file = [log stringByAppendingString:@".still"];
        while (access(log.fileSystemRepresentation, F_OK) && alive(pid) && now() < from + 70000 && !foreign() && (alone = !noted(@"used"))) {
            if (!before && !access(still_file.fileSystemRepresentation, F_OK)) before = still(pid);
            usleep(20000);
        }
        if (foreign()) {
        } else if (access(log.fileSystemRepresentation, F_OK)) {
            late = now() >= from + 70000;
            // The listener makes its file as soon as it is loaded. Without one it never was, which isn't Zonu's fault.
            if (access(part.fileSystemRepresentation, F_OK)) spoil(@"the listener wasn't loaded"); else if (late) fail(@"Zonu didn't get through within 70 seconds");
        } else if ([kind isEqual:@"scroll"]) {
            NSData *after = still(pid);
            size_t n = MIN(before.length, after.length), differ = 0;
            for (size_t i = 0; i + 3 < n; i += 4) differ += abs(((uint8_t *)before.bytes)[i + 1] - ((uint8_t *)after.bytes)[i + 1]) > 6;
            double moved = n ? (double)differ * 4 / n : 0;
            printf("moved %.6f\n", moved);
            if (!n) spoil(@"no picture of the list from before and after scrolling"); else if (moved < .01) fail(@"scrolling moved nothing");
        }
    }
    if (alone && !foreign()) wait_until(from + 1200);
    if (stream && !eye->codes && !foreign()) settle(eye, from);
    if (!usage("end", pid)) { if (alive(pid)) spoil(@"macOS doesn't say how much memory Zonu uses"); else fail(@"Zonu was gone at the end"); }
    double lasted = now() - from;
    Ticks z = ticks();
    double own = spent(pid);
    stop_watching();
    beside = cores(a, z, lasted, MAX(own, most_spent));
    // Work beside it only shows in full at the end.
    if (beside > most_beside()) [reasons addObject:@"processors"];
    if (idle() * 1000 < lasted) [reasons addObject:@"used"];

    // Is it in front, and where? The windows come from front to back; layer 0 leaves out what is always on top.
    bool seen = false;
    NSString *front;
    NSArray *all = windows_now();
    if (stream) look_for_windows(all);
    for (NSDictionary *window in all) {
        CGRect r;
        CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)window[(id)kCGWindowBounds], &r);
        pid_t owner = [window[(id)kCGWindowOwnerPID] intValue];
        if ([window[(id)kCGWindowLayer] intValue]) continue;
        if (owner == pid && !seen) {
            seen = true;
            printf("front %d %.0f,%.0f,%.0f,%.0f\n", !front, r.origin.x, r.origin.y, r.size.width, r.size.height);
            if (front) {
                printf("private %s was in front\n", front.UTF8String);
                fail(@"another window was in front of Zonu");
            }
            if (stream && !CGRectEqualToRect(r, place)) fail(@"the window came up somewhere else");
        }
        front = front ?: window[(id)kCGWindowOwnerName] ?: @"something";
    }
    if (!seen) fail(@"Zonu had no window");
    if (stream) {
        [stream stopCaptureWithCompletionHandler:^(NSError *error) { dispatch_semaphore_signal(done); }];
        dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));
        if (!eye->codes) {
            tell(eye, kind, ask[@"ref"], ask[@"other"], from);
            // Only now is it known whether anything is wrong, and then the pictures are what shows it.
            if (ask[@"pic"] && ([kind isEqual:@"film"] || [kind hasPrefix:@"ref"] || wrong || failed)) for (int i = 0; i < eye->count; i++)
                if (lit(eye->pictures[i].bytes, eye->across * eye->down) > .5 && !save(eye->pictures[i], eye->across, eye->down, [NSString stringWithFormat:@"%@-%d.png", ask[@"pic"], i])) spoil(@"a picture can't be written");
        } else if (eye->odd) spoil(@"a picture had another size than was asked for");
        else if (eye->code_count > CODES) spoil(@"more pictures than can be noted");
    }
    NSArray *spoilt = against(ours);
    printf("beside %.3f %.2f %.3f\ndisturbed %s\n", beside, load_now(), busiest, [spoilt componentsJoinedByString:@","].UTF8String);

    // Asked to quit as from the Dock. Only this one process, never another Zonu.
    [zonu terminate];
    for (int i = 0; i < 250 && alive(pid); i++) usleep(20000);
    if (is_ours(pid, exe, since)) { printf("killed 1\n"); kill(pid, SIGKILL); usleep(300000); }
    opened = 0;
    for (int i = 0; i < 100 && running(); i++) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]];
    IOPMAssertionRelease(awake);
    // Told in any case, so that a failure doesn't vanish behind something from outside.
    if (failed && !noted(@"used")) printf("failed %s\ntimeout %d\n", failed.UTF8String, late);
    // Before anything else, because no other launch may follow.
    if (foreign()) return refuse(STRANGE, @"Zonu opened other to-dos than the made-up ones");
    if (noted(@"used")) return refuse(USED, @"somebody used this Mac");
    if (noted(@"locked") || noted(@"display-changed") || (spoilt.count && !trial)) return refuse(BUSY, [spoilt componentsJoinedByString:@","]);
    if (failed) return refuse(FAILED, failed);
    if (wrong) return refuse(WRONG, wrong);
    // Only now does nothing speak against it.
    if (ask[@"model"] && (!finished || ![finished writeToFile:ask[@"model"] atomically:YES])) return refuse(WRONG, @"the finished window can't be written");
    return 0;
}

// MARK: trying it out

static Eye *made_up(uint32_t first, uint32_t last) {
    Eye *eye = [Eye new];
    eye->queue = dispatch_queue_create("made up", NULL);
    eye->scale = .5;
    eye->across = 590;
    eye->down = 380;
    for (int n = 0; n < 2; n++) {
        NSMutableData *px = [NSMutableData dataWithLength:590 * 380 * 4];
        // Many colours from top to bottom, as the wallpaper has them.
        for (size_t i = 0; i < 590 * 380; i++) ((uint32_t *)px.mutableBytes)[i] = (n ? last : first) + (uint32_t)(i / 590 / 16 * 16) * 0x100;
        eye->shown[n] = 100 + n * 100;
        eye->changed[n] = 590 * 380;
        eye->pictures[n] = px;
    }
    eye->count = 2;
    return eye;
}
#define SURE(what) do { if (!(what)) { fprintf(stderr, "speed_open.m:%d: %s isn't so.\n", __LINE__, #what); return 1; } } while (0)
static int try_out(void) {
    // A busy start of the Zonu that is measured is no reason to do it again. Another Zonu is, and so is one that had its number before.
    NSDictionary *seen = @{ key(7, 100): @"zonu", key(8, 100): @"clang", key(9, 100): @"clang" };
    SURE([others(seen, key(7, 100)) isEqual:@[@"clang"]]);
    SURE(([others(seen, key(7, 99)) isEqual:@[@"clang", @"zonu"]]));
    SURE(([others(seen, nil) isEqual:@[@"clang", @"zonu"]]));
    SURE(!others(@{ key(7, 100): @"zonu" }, key(7, 100)).count);
    SURE(key_of(getpid()) && [key_of(getpid()) isEqual:key_of(getpid())] && alive(getpid()));

    // What a process was told, and not what it is called.
    SURE([told(getpid(), "HOME") isEqual:@(getenv("HOME"))] && !told(getpid(), "HOM") && !told(getpid(), "ZONU_NOBODY_SAID_THIS") && !told(-1, "HOME"));

    // The guard says nothing more once it was stopped.
    reasons = [NSMutableOrderedSet new];
    work = [NSMutableDictionary new];
    windows = [NSMutableDictionary new];
    known = [NSMutableSet new];
    watch_out(@"another display", false);
    usleep(300000);
    stop_watching();
    SURE(noted(@"display-changed"));
    [reasons removeAllObjects];
    usleep(500000);
    SURE(!reasons.count);

    // What a model looks like is only kept in mind. Nothing is written until the whole launch counts.
    NSString *file = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    tell(made_up(0xff202020, 0xff400040), @"ref", nil, nil, 0);
    SURE(finished && !wrong && !failed && access(file.fileSystemRepresentation, F_OK));
    SURE([finished writeToFile:file atomically:YES]);
    finished = nil;
    tell(made_up(0xff202020, 0xff400040), @"ref", file, nil, 0);
    SURE(finished && !wrong && !failed);
    // One that looks different spoils the pair and is no model.
    finished = nil;
    tell(made_up(0xff202020, 0xff900090), @"ref", file, nil, 0);
    SURE(!finished && wrong && !failed);
    wrong = nil;
    // For any other launch it is a failure of Zonu.
    tell(made_up(0xff202020, 0xff900090), @"launch", file, nil, 0);
    SURE(!finished && !wrong && failed);
    failed = nil;
    Eye *small = made_up(0xff202020, 0xff400040);
    small->odd = true;
    tell(small, @"launch", file, nil, 0);
    SURE(wrong);
    SURE(!save(small->pictures[0], 590, 380, @"/nowhere/at/all.png"));
    wrong = failed = nil;

    // The first finished picture comes 8.2 seconds after the request, and the listener is done at 9.5. By then the window is still.
    double from = now() - 9500;
    Eye *slow = made_up(0xff202020, 0xff400040);
    slow->shown[0] = from + 300;
    slow->shown[1] = slow->last_change = from + 8200;
    settle(slow, from);
    SURE(late && failed && !wrong);
    // The pictures alone show it as well.
    late = false;
    failed = nil;
    tell(slow, @"launch", file, nil, from);
    SURE(late && failed && !wrong);
    // Finished at 7.9, and the listener takes just as long. That was in time.
    late = false;
    failed = nil;
    slow->shown[1] = slow->last_change = from + 7900;
    settle(slow, from);
    tell(slow, @"launch", file, nil, from);
    SURE(!late && !failed && !wrong);
    // It never stops moving.
    from = now() - 8500;
    slow->last_change = now() + 1000;
    settle(slow, from);
    SURE(late && failed);
    unlink(file.fileSystemRepresentation);
    puts("ok");
    return 0;
}

int main(int count, char **args) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        names = [NSMutableSet new];
        if (count >= 2 && !strcmp(args[1], "state")) {
            for (int i = 2; i < count; i++) [names addObject:[NSBundle bundleWithPath:@(args[i])].bundleIdentifier ?: @""];
            return state();
        }
        if (count == 2 && !strcmp(args[1], "try")) return try_out();
        if (count < 3 || strcmp(args[1], "run")) return 64;
        NSMutableDictionary *ask = [NSMutableDictionary new];
        for (int i = 2; i < count; i++) {
            NSString *pair = @(args[i]);
            NSUInteger cut = [pair rangeOfString:@"="].location;
            if (cut == NSNotFound) return 64;
            if (cut + 1 < pair.length) ask[[pair substringToIndex:cut]] = [pair substringFromIndex:cut + 1];
        }
        for (NSString *name in @[@"id", @"app", @"home", @"user", @"kind", @"seed", @"display", @"refresh"]) if (!ask[name]) return 64;
        signal(SIGINT, stop);
        signal(SIGTERM, stop);
        return launch(ask);
    }
}
