// Opens Ding once for the speed test, the way the Finder and the Dock do, through LaunchServices and in front, and watches it
// from outside. It isn't part of Ding; ./tools/speed.sh builds it. What it prints is described in docs/speed.md.
//   speed_open state APP ..          what this Mac is doing right now, and whether one of these or any other Ding is open
//   speed_open run NAME=VALUE ..     one launch
//     id, app, home, kind, seed      required, as are display and refresh. The id is in the notes of the listener as well, so that the two can't be mixed up
//     at=X,Y,W,H                     where the window comes up, needed to watch it
//     listener=, log=                the library loaded beside Ding, and where it writes its notes
//     display=, refresh=             what state said about the display when the run began. Anything else doesn't count
//     trial=1                        work beside it is noted and doesn't matter. People still do
//     ref=                           what the finished window looks like. The kinds ref and ref-first write it, and if it's there, have to agree
//     other=                         a finished window that this one has to look different from
//     scale=                         pixels of a picture per point, otherwise .5
//     pic=                           pictures of what was seen go to PIC-1.png and so on: always for film and ref, otherwise if something is wrong
// KIND: warm, ref, launch, film, ref-first, first, first-blind, clock, input, scroll, rest. Those that need the display watch it:
// ref, launch, film, ref-first, first and clock.
#import <AppKit/AppKit.h>
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <sys/time.h>

// Why there is no result. Something from outside came up (USED, BUSY, another Ding RUNNING): the launch is done again. The test
// itself didn't work (WRONG): also done again, and too many end the run. Ding FAILED: that is a result and never done again.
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

// Any Ding, whatever it is called: the installed one, a nightly, another test, or whatever name the measured one goes by.
static NSMutableSet *names;
static int dings(void) {
    int found = 0;
    for (NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications) found += [app.bundleIdentifier hasPrefix:@"local.ding"] || [names containsObject:app.bundleIdentifier ?: @""];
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

static pid_t opened;
static double requested;
static double spent(pid_t pid) {
    struct rusage_info_v6 u = { 0 };
    return proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&u) ? 0 : in_ms(u.ri_user_time + u.ri_system_time);
}

// Programs that build or test something: whoever they belong to, no time taken beside them counts. One that wasn't there the
// last time counts from its start, so that a short one between two looks doesn't escape.
static void look_for_work(NSMutableSet *found) {
    static const char *const names[] = { "blood", "clang", "ld", "swift-frontend", "swiftc", "xcodebuild", "cc1", "rustc", "cargo", "make", "ninja", "node", "ding", "probe", "bench" };
    static double before[100000], asked;
    pid_t all[8192];
    int count = proc_listallpids(all, sizeof all);
    double at = now();
    for (int i = 0; i < count; i++) {
        char name[64] = "";
        if (all[i] == opened || all[i] <= 0 || all[i] >= 100000 || !proc_name(all[i], name, sizeof name)) continue;
        for (size_t n = 0; n < sizeof names / sizeof *names; n++) {
            if (strcmp(name, names[n])) continue;
            struct rusage_info_v6 u = { 0 };
            if (proc_pid_rusage(all[i], RUSAGE_INFO_V6, (rusage_info_t *)&u)) continue;
            double spent = in_ms(u.ri_user_time + u.ri_system_time);
            bool fresh = in_ms(u.ri_proc_start_abstime) > asked;
            // Many of them only wait. More than a tenth of a processor is work.
            if (asked && spent - (fresh ? 0 : before[all[i]]) > (at - asked) * .1) [found addObject:@(name)];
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
    NSMutableSet *work = [NSMutableSet new];
    look_for_work(work);
    usleep(300000);
    look_for_work(work);
    NSProcessInfo *mac = NSProcessInfo.processInfo;
    // Asks whether capturing is allowed, and never for it.
    printf("busy %s\nidle %.0f\nseen %d\ncapture %d\nrunning %d\nmains %d\nsaving %d\nthermal %ld\nload %.2f\ndisplay %s\nrefresh %s\n",
        [work.allObjects componentsJoinedByString:@","].UTF8String, idle(), can_see(), CGPreflightScreenCaptureAccess(), dings(), on_mains(), mac.lowPowerModeEnabled,
        (long)mac.thermalState, load_now(), display().UTF8String, refresh().UTF8String);
    return 0;
}

// MARK: the guard

// Looks five times a second whether anything came up that makes this launch worthless. Every reason is noted once.
static NSMutableOrderedSet *reasons;
static dispatch_source_t guard;
static double busiest;
static bool noted(NSString *reason) { @synchronized (reasons) { return [reasons containsObject:reason]; } }
static void watch_out(NSString *shape) {
    double began = now();
    guard = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_queue_create("guard", dispatch_queue_attr_make_with_qos_class(NULL, QOS_CLASS_UTILITY, 0)));
    dispatch_source_set_timer(guard, DISPATCH_TIME_NOW, 200 * NSEC_PER_MSEC, 20 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(guard, ^{
        NSMutableSet *work = [NSMutableSet new];
        look_for_work(work);
        NSProcessInfo *mac = NSProcessInfo.processInfo;
        @synchronized (reasons) {
            for (NSString *name in work) [reasons addObject:[@"work:" stringByAppendingString:name]];
            if (mac.thermalState) [reasons addObject:@"hot"];
            if (mac.lowPowerModeEnabled) [reasons addObject:@"low-power"];
            if (!on_mains()) [reasons addObject:@"battery"];
            if (![display() isEqual:shape]) [reasons addObject:@"display-changed"];
            if (!can_see()) [reasons addObject:@"locked"];
            if (idle() * 1000 < now() - began) [reasons addObject:@"used"];
        }
        // A burst of work would drown in the average of half a minute, so once the launch is over, each second counts by itself.
        static Ticks last;
        static double last_at, last_spent;
        double at = now();
        if (!opened || at < requested + 2000 || at < last_at + 1000) return;
        Ticks a = ticks();
        double own = spent(opened);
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
    size_t across, down;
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
    across = CVPixelBufferGetWidth(image);
    down = CVPixelBufferGetHeight(image);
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

static SCContentFilter *only_new(NSMutableSet *known) {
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

static void save(NSData *px, size_t across, size_t down, NSString *to) {
    CGContextRef c = CGBitmapContextCreate((void *)px.bytes, across, down, 8, across * 4, NSColorSpace.sRGBColorSpace.CGColorSpace, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
    CGImageRef image = CGBitmapContextCreateImage(c);
    [[[[NSBitmapImageRep alloc] initWithCGImage:image] representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:to atomically:YES];
    CGImageRelease(image);
    CGContextRelease(c);
}

// What went wrong, the first of each. A fault of the test says nothing about Ding. Whatever can't be explained counts against Ding.
static NSString *wrong, *failed;
static void spoil(NSString *why) { wrong = wrong ?: why; }
static void fail(NSString *why) { failed = failed ?: why; }

// For each picture: when, the share that is new, the share that shows anything, and how far it is from the finished window and
// from the last picture. Then what is wrong with them, if anything is.
static void tell(Eye *eye, NSString *kind, NSString *ref, NSString *other, double from) {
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
    bool model = [kind hasPrefix:@"ref"], again = model && !access(ref.fileSystemRepresentation, F_OK);
    NSData *known = ref && (!model || again) ? picture(ref) : end;
    if (!known) return spoil(@"no picture of the finished window in this size");
    if (other) {
        NSData *before = picture(other);
        double differ = before ? apart(end.bytes, before.bytes, all) : 0;
        printf("differs %.6f\n", differ);
        if (!before) return spoil(@"no picture of the window before the click");
        if (differ < .01) fail(@"the click changed nothing");
    }
    for (int i = 0; i < eye->count; i++) {
        const uint8_t *px = eye->pictures[i].bytes;
        double some = lit(px, all);
        if (eye->shown[i] <= from && some > SAME) spoil(@"something was there before Ding was opened");
        printf("seen %.4f %.6f %.6f %.6f %.6f\n", eye->shown[i], (double)eye->changed[i] / all, some, apart(px, known.bytes, all), apart(px, end.bytes, all));
    }
    // Without this, a window that never got its wallpaper would pass for finished once it is the model.
    if (colours < 8) fail(@"the wallpaper never came");
    if (apart(end.bytes, known.bytes, all) > SAME) {
        // Of two models that differ nobody knows which is right.
        if (model) spoil(@"two launches ended up looking different"); else fail(@"the window didn't end up looking as it should");
    }
    if (!model || again || wrong || failed) return;
    NSMutableData *file = [head mutableCopy];
    [file appendData:end];
    if (![file writeToFile:ref atomically:YES]) spoil(@"the finished window can't be written");
}

// MARK: one launch

static bool usage(const char *what, pid_t pid) {
    struct rusage_info_v6 u = { 0 };
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&u)) return false;
    printf("%s %.4f %llu %llu %.4f\n", what, now(), u.ri_phys_footprint, u.ri_lifetime_max_phys_footprint, in_ms(u.ri_user_time + u.ri_system_time));
    return true;
}

// Whoever stops the test doesn't want a Ding left over. Only the one this program opened, and only once that is certain.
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
    if (dings()) return refuse(RUNNING, @"Ding is running.");
    if (idle() < 10) return refuse(USED, @"Somebody is using this Mac.");
    NSString *part = [log stringByAppendingString:@".part"];
    if (log && (!access(log.fileSystemRepresentation, F_OK) || !access(part.fileSystemRepresentation, F_OK))) return refuse(WRONG, @"There are notes from another launch under this name.");
    IOPMAssertionID awake;
    IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep, kIOPMAssertionLevelOn, CFSTR("Speed test of Ding"), &awake);

    NSURL *app = [NSURL fileURLWithPath:ask[@"app"]].URLByResolvingSymlinksInPath;
    NSString *exe = [NSBundle bundleWithURL:app].executablePath.stringByResolvingSymlinksInPath;
    if (!exe) return 64;
    double x = 0, y = 0, w = 0, h = 0;
    NSMutableDictionary *env = [@{ @"DING_HOME": ask[@"home"] } mutableCopy];
    if (listener) [env addEntriesFromDictionary:@{ @"DING_SPEED": kind, @"DING_SPEED_ID": ask[@"id"], @"DING_SPEED_LOG": log, @"DING_SPEED_SEED": ask[@"seed"], @"DYLD_INSERT_LIBRARIES": listener }];

    Eye *eye;
    SCStream *stream;
    NSMutableSet *known = [NSMutableSet new];
    if ([@[@"ref", @"launch", @"film", @"ref-first", @"first", @"clock"] containsObject:kind]) {
        if (sscanf(ask[@"at"].UTF8String ?: "", "%lf,%lf,%lf,%lf", &x, &y, &w, &h) != 4) return 64;
        SCContentFilter *only = only_new(known);
        eye = [Eye new];
        eye->scale = ask[@"scale"].doubleValue ?: .5;
        eye->codes = [kind isEqual:@"clock"];
        stream = only ? watch(eye, only, CGRectMake(x, y, w, h)) : nil;
        if (!stream) return refuse(BLIND, @"The screen can't be captured. Allow it for your terminal in System Settings, Privacy & Security, Screen Recording.");
        printf("display %u %s\nscale %.2f\n", CGMainDisplayID(), display().UTF8String, eye->scale);
    }
    // Whatever the launch before set in motion comes to rest, and shows whether anything else is going on.
    reasons = [NSMutableOrderedSet new];
    if (![ask[@"display"] isEqual:display()] || ![ask[@"refresh"] isEqual:refresh()]) [reasons addObject:@"display-changed"];
    watch_out(ask[@"display"]);
    Ticks a = ticks();
    double at = now();
    usleep(500000);
    double beside = cores(a, ticks(), now() - at, 0);
    bool busy;
    @synchronized (reasons) { busy = [reasons containsObject:@"display-changed"] || (!trial && (reasons.count || beside > most_beside())); }
    printf("before %.3f %.2f %s\n", beside, load_now(), [reasons.array componentsJoinedByString:@","].UTF8String);
    if (noted(@"used")) return refuse(USED, @"somebody used this Mac");
    if (busy) return refuse(BUSY, [NSString stringWithFormat:@"Something else keeps this Mac busy: %.1f processors %@", beside, [reasons.array componentsJoinedByString:@","]]);

    NSWorkspaceOpenConfiguration *how = [NSWorkspaceOpenConfiguration configuration];
    how.activates = YES;
    how.addsToRecentItems = NO;
    // Never one that is already there, which might be somebody's own.
    how.createsNewApplicationInstance = YES;
    how.environment = env;
    __block NSRunningApplication *ding;
    __block NSError *trouble;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    struct timeval clock;
    gettimeofday(&clock, NULL);
    double since = clock.tv_sec * 1000. + clock.tv_usec / 1000., from = requested = now();
    a = ticks();
    [NSWorkspace.sharedWorkspace openApplicationAtURL:app configuration:how completionHandler:^(NSRunningApplication *it, NSError *error) {
        ding = it;
        trouble = error;
        dispatch_semaphore_signal(done);
    }];
    dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC));
    if (!ding) return refuse(CLOSED, [NSString stringWithFormat:@"Ding didn't open: %@", trouble.localizedDescription]);
    pid_t pid = ding.processIdentifier;
    // Not ours means hands off, whatever it is.
    if (!is_ours(pid, exe, since)) return refuse(STRANGE, [NSString stringWithFormat:@"macOS gave us process %d, which isn't the Ding we asked for. It was left alone.", pid]);
    opened = pid;
    printf("request %.4f\npid %d\nexe %s\n", from, pid, exe.UTF8String);

    // As soon as somebody is back, the window gets out of the way.
    bool late = false, alone = true;
    if ([kind isEqual:@"rest"]) {
        for (int i = 0; i <= 120 && (alone = !noted(@"used")); i++) {
            wait_until(from + i * 250);
            if (!usage("rest", pid)) break;
        }
    } else if (listener) {
        NSData *before;
        NSString *still_file = [log stringByAppendingString:@".still"];
        while (access(log.fileSystemRepresentation, F_OK) && !kill(pid, 0) && now() < from + 70000 && (alone = !noted(@"used"))) {
            if (!before && !access(still_file.fileSystemRepresentation, F_OK)) before = still(pid);
            usleep(20000);
        }
        if (access(log.fileSystemRepresentation, F_OK)) {
            late = now() >= from + 70000;
            // The listener makes its file as soon as it is loaded. Without one it never was, which isn't Ding's fault.
            if (access(part.fileSystemRepresentation, F_OK)) spoil(@"the listener wasn't loaded"); else if (late) fail(@"Ding didn't get through within 70 seconds");
        } else if ([kind isEqual:@"scroll"]) {
            NSData *after = still(pid);
            size_t n = MIN(before.length, after.length), differ = 0;
            for (size_t i = 0; i + 3 < n; i += 4) differ += abs(((uint8_t *)before.bytes)[i + 1] - ((uint8_t *)after.bytes)[i + 1]) > 6;
            double moved = n ? (double)differ * 4 / n : 0;
            printf("moved %.6f\n", moved);
            if (!n) spoil(@"no picture of the list from before and after scrolling"); else if (moved < .01) fail(@"scrolling moved nothing");
        }
    }
    if (alone) wait_until(from + 1200);
    if (stream && !eye->codes) {
        // Until nothing has changed for a while, however long it takes to get there.
        __block double last;
        do { usleep(50000); dispatch_sync(eye->queue, ^{ last = eye->last_change; }); } while ((last < from || now() - last < 600) && now() < from + 8000 && !noted(@"used"));
        late = now() >= from + 8000;
        if (last >= from && now() - last < 600) fail(@"the window didn't come to rest within eight seconds");
        printf("still %.4f\n", now() - last);
    }
    if (!usage("end", pid)) { if (kill(pid, 0)) fail(@"Ding was gone at the end"); else spoil(@"macOS doesn't say how much memory Ding uses"); }
    double lasted = now() - from;
    beside = cores(a, ticks(), lasted, spent(pid));
    if (idle() * 1000 < lasted) @synchronized (reasons) { [reasons addObject:@"used"]; }

    // Is it in front, and where? The windows come from front to back; layer 0 leaves out what is always on top.
    bool seen = false;
    NSString *front;
    for (NSDictionary *window in CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID))) {
        CGRect r;
        CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)window[(id)kCGWindowBounds], &r);
        pid_t owner = [window[(id)kCGWindowOwnerPID] intValue];
        // The eye leaves out every program that was there before, so only a new one could be taken for Ding.
        if (stream && owner != pid && ![known containsObject:@(owner)] && owner != getpid() && CGRectIntersectsRect(r, CGRectMake(x, y, w, h)))
            @synchronized (reasons) { [reasons addObject:[NSString stringWithFormat:@"window-of:%@", [window[(id)kCGWindowOwnerName] stringByReplacingOccurrencesOfString:@" " withString:@"-"]]]; }
        if ([window[(id)kCGWindowLayer] intValue]) continue;
        if (owner == pid && !seen) {
            seen = true;
            printf("front %d %.0f,%.0f,%.0f,%.0f\n", !front, r.origin.x, r.origin.y, r.size.width, r.size.height);
            if (front) fail([front stringByAppendingString:@" was in front of Ding"]);
            if (stream && !CGRectEqualToRect(r, CGRectMake(x, y, w, h))) fail(@"the window came up somewhere else");
        }
        front = front ?: window[(id)kCGWindowOwnerName] ?: @"something";
    }
    if (!seen) fail(@"Ding had no window");
    if (stream) {
        [stream stopCaptureWithCompletionHandler:^(NSError *error) { dispatch_semaphore_signal(done); }];
        dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));
        if (!eye->codes) {
            tell(eye, kind, ask[@"ref"], ask[@"other"], from);
            // Only now is it known whether anything is wrong, and then the pictures are what shows it.
            if (ask[@"pic"] && ([kind isEqual:@"film"] || [kind hasPrefix:@"ref"] || wrong || failed)) for (int i = 0; i < eye->count; i++)
                if (lit(eye->pictures[i].bytes, eye->across * eye->down) > .5) save(eye->pictures[i], eye->across, eye->down, [NSString stringWithFormat:@"%@-%d.png", ask[@"pic"], i]);
        } else if (eye->code_count > CODES) spoil(@"more pictures than can be noted");
    }
    dispatch_source_cancel(guard);
    // Work beside it only shows in full at the end.
    if (beside > most_beside()) [reasons addObject:@"processors"];
    printf("beside %.3f %.2f %.3f\ndisturbed %s\n", beside, load_now(), busiest, [reasons.array componentsJoinedByString:@","].UTF8String);

    // Asked to quit as from the Dock. Only this one process, never another Ding.
    [ding terminate];
    for (int i = 0; i < 250 && !kill(pid, 0); i++) usleep(20000);
    if (is_ours(pid, exe, since)) { printf("killed 1\n"); kill(pid, SIGKILL); usleep(300000); }
    opened = 0;
    for (int i = 0; i < 100 && dings(); i++) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]];
    IOPMAssertionRelease(awake);
    // Told in any case, so that a failure doesn't vanish behind something from outside.
    if (failed && !noted(@"used")) printf("failed %s\ntimeout %d\n", failed.UTF8String, late);
    if (noted(@"used")) return refuse(USED, @"somebody used this Mac");
    if (noted(@"locked") || noted(@"display-changed") || (reasons.count && !trial)) return refuse(BUSY, [reasons.array componentsJoinedByString:@","]);
    if (failed) return refuse(FAILED, failed);
    return wrong ? refuse(WRONG, wrong) : 0;
}

int main(int count, char **args) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        names = [NSMutableSet new];
        if (count >= 2 && !strcmp(args[1], "state")) {
            for (int i = 2; i < count; i++) [names addObject:[NSBundle bundleWithPath:@(args[i])].bundleIdentifier ?: @""];
            return state();
        }
        if (count < 3 || strcmp(args[1], "run")) return 64;
        NSMutableDictionary *ask = [NSMutableDictionary new];
        for (int i = 2; i < count; i++) {
            NSString *pair = @(args[i]);
            NSUInteger cut = [pair rangeOfString:@"="].location;
            if (cut == NSNotFound) return 64;
            if (cut + 1 < pair.length) ask[[pair substringToIndex:cut]] = [pair substringFromIndex:cut + 1];
        }
        for (NSString *name in @[@"id", @"app", @"home", @"kind", @"seed", @"display", @"refresh"]) if (!ask[name]) return 64;
        signal(SIGINT, stop);
        signal(SIGTERM, stop);
        return launch(ask);
    }
}
