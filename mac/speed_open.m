// Opens Ding for the speed test the way the Finder and the Dock do, through LaunchServices and in front, and watches it from
// outside. It isn't part of Ding; ./tools/speed.sh builds it.
//   speed_open state                                    what this Mac is doing right now
//   speed_open APP HOME KIND LOG SEED X,Y,W,H LISTENER  one launch, with the listener or, for "-", without
// KIND is launch, film, blind, input, input-seen, scroll or rest. All but blind, input, scroll and rest watch the part of the
// screen where Ding's window comes up. Other apps are left out of what is seen, so it is black there until Ding shows something.
#import <AppKit/AppKit.h>
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#include <libproc.h>
#include <mach/mach_time.h>

static double now(void) { return CACurrentMediaTime() * 1000; }
static double in_ms(uint64_t ticks) {
    static mach_timebase_info_data_t base;
    if (!base.denom) mach_timebase_info(&base);
    return (double)ticks * base.numer / base.denom / 1e6;
}
static void wait_until(double ms) { if (now() < ms) usleep((useconds_t)((ms - now()) * 1000)); }

static bool can_see(void) {
    NSDictionary *session = CFBridgingRelease(CGSessionCopyCurrentDictionary());
    return session && ![session[@"CGSSessionScreenIsLocked"] boolValue] && [session[(id)kCGSessionOnConsoleKey] boolValue] && !CGDisplayIsAsleep(CGMainDisplayID());
}

// Seconds since somebody last touched the keyboard, mouse or trackpad.
static double idle(void) { return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGAnyInputEventType); }

static bool is_running(void) { return [NSRunningApplication runningApplicationsWithBundleIdentifier:@"local.ding.app"].count > 0; }

// Programs that build or test something, or another Ding: whoever they belong to, no time taken beside them counts.
static NSString *busy(void) {
    static const char *const names[] = { "blood", "clang", "ld", "swift-frontend", "xcodebuild", "node", "ding", "probe", "bench" };
    pid_t all[4096];
    int count = proc_listallpids(all, sizeof all);
    NSMutableArray *found = [NSMutableArray new];
    for (int i = 0; i < count; i++) {
        char name[64] = "";
        proc_name(all[i], name, sizeof name);
        for (size_t n = 0; n < sizeof names / sizeof *names; n++) {
            if (strcmp(name, names[n])) continue;
            // Many of them only wait. More than a tenth of a processor since it was last asked for is work.
            static double before[100000], asked[100000];
            struct rusage_info_v6 u = { 0 };
            if (proc_pid_rusage(all[i], RUSAGE_INFO_V6, (rusage_info_t *)&u) || all[i] >= 100000) continue;
            double spent = in_ms(u.ri_user_time + u.ri_system_time), at = now();
            if (asked[all[i]] && spent - before[all[i]] > (at - asked[all[i]]) * .1) [found addObject:@(name)];
            before[all[i]] = spent;
            asked[all[i]] = at;
        }
    }
    return [found componentsJoinedByString:@","];
}

// How much of all processors together was in use since the last call, from 0 to 1.
static double use(void) {
    static uint64_t was[2];
    host_cpu_load_info_data_t load;
    mach_msg_type_number_t size = HOST_CPU_LOAD_INFO_COUNT;
    host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, (host_info_t)&load, &size);
    uint64_t idle = load.cpu_ticks[CPU_STATE_IDLE], all = idle + load.cpu_ticks[CPU_STATE_USER] + load.cpu_ticks[CPU_STATE_SYSTEM] + load.cpu_ticks[CPU_STATE_NICE];
    double share = all > was[1] ? 1 - (double)(idle - was[0]) / (all - was[1]) : 0;
    was[0] = idle;
    was[1] = all;
    return share;
}

static int state(void) {
    busy();
    usleep(300000);
    CFTypeRef power = IOPSCopyPowerSourcesInfo();
    NSString *source = (__bridge NSString *)IOPSGetProvidingPowerSourceType(power);
    NSProcessInfo *mac = NSProcessInfo.processInfo;
    CGDisplayModeRef mode = CGDisplayCopyDisplayMode(CGMainDisplayID());
    double load[1] = { 0 };
    getloadavg(load, 1);
    // Asks whether capturing is allowed, and never for it.
    printf("busy %s\nidle %.0f\nseen %d\ncapture %d\nrunning %d\nmains %d\nsaving %d\nthermal %ld\nload %.2f\nhz %ld\nwide %zu\ntall %zu\n", busy().UTF8String, idle(), can_see(), CGPreflightScreenCaptureAccess(),
        is_running(), [source isEqualToString:@kIOPMACPowerKey], mac.lowPowerModeEnabled, (long)mac.thermalState, load[0],
        (long)NSScreen.mainScreen.maximumFramesPerSecond, CGDisplayModeGetPixelWidth(mode), CGDisplayModeGetPixelHeight(mode));
    CGDisplayModeRelease(mode);
    CFRelease(power);
    return 0;
}

// MARK: the eye

enum { SEEN = 4096, KEPT = 64 };

// Notes every new picture on the display and when it was shown there.
@interface Eye : NSObject <SCStreamOutput>
@end

@implementation Eye {
    @public
    double shown[SEEN];
    int changed[SEEN], count, kept;
    NSData *pictures[KEPT];
    size_t across, down;
    NSData *last;
}
- (void)stream:(SCStream *)stream didOutputSampleBuffer:(CMSampleBufferRef)sample ofType:(SCStreamOutputType)type {
    NSDictionary *about = [(__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(sample, false) firstObject];
    if ([about[SCStreamFrameInfoStatus] intValue] != SCFrameStatusComplete || count == SEEN) return;
    CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
    CVPixelBufferLockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
    across = CVPixelBufferGetWidth(image);
    down = CVPixelBufferGetHeight(image);
    NSMutableData *px = [NSMutableData dataWithLength:across * down * 4];
    for (size_t y = 0; y < down; y++) memcpy((char *)px.mutableBytes + y * across * 4, (char *)CVPixelBufferGetBaseAddress(image) + y * CVPixelBufferGetBytesPerRow(image), across * 4);
    CVPixelBufferUnlockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
    const uint32_t *a = px.bytes, *b = last.bytes;
    int differ = b ? 0 : (int)(across * down);
    if (b) for (size_t i = 0; i < across * down; i++) differ += a[i] != b[i];
    if (!differ) return;
    shown[count] = in_ms([about[SCStreamFrameInfoDisplayTime] unsignedLongLongValue]);
    changed[count] = differ;
    if (count < KEPT) pictures[count] = px;
    last = px;
    count++;
}
@end

static SCStream *watch(Eye *eye, CGRect where, double scale) {
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block SCShareableContent *all;
    [SCShareableContent getShareableContentWithCompletionHandler:^(SCShareableContent *content, NSError *error) {
        all = content;
        dispatch_semaphore_signal(done);
    }];
    dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
    if (!all.displays.count) return nil;
    SCContentFilter *only = [[SCContentFilter alloc] initWithDisplay:all.displays.firstObject excludingApplications:all.applications exceptingWindows:@[]];
    SCStreamConfiguration *how = [SCStreamConfiguration new];
    how.sourceRect = where;
    how.width = where.size.width * scale;
    how.height = where.size.height * scale;
    how.minimumFrameInterval = CMTimeMake(1, 240);
    how.queueDepth = 8;
    how.pixelFormat = kCVPixelFormatType_32BGRA;
    how.showsCursor = NO;
    SCStream *stream = [[SCStream alloc] initWithFilter:only configuration:how delegate:nil];
    [stream addStreamOutput:eye type:SCStreamOutputTypeScreen sampleHandlerQueue:dispatch_queue_create("eye", dispatch_queue_attr_make_with_qos_class(NULL, QOS_CLASS_USER_INTERACTIVE, 0)) error:nil];
    __block bool fine;
    [stream startCaptureWithCompletionHandler:^(NSError *error) {
        fine = !error;
        dispatch_semaphore_signal(done);
    }];
    dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
    return fine ? stream : nil;
}

// For each picture: when, how much changed, how much of it is Ding, and how far it is from the last one.
static void tell(Eye *eye, NSString *film) {
    size_t all = eye->across * eye->down;
    const uint8_t *rest = eye->pictures[MIN(eye->count, KEPT) - 1].bytes;
    for (int i = 0; i < eye->count; i++) {
        printf("seen %.4f %.6f", eye->shown[i], (double)eye->changed[i] / all);
        if (i < KEPT) {
            const uint8_t *px = eye->pictures[i].bytes;
            size_t lit = 0, off = 0;
            for (size_t p = 0; p < all * 4; p += 4) {
                int far = 0;
                for (int c = 0; c < 3; c++) far = MAX(far, abs(px[p + c] - rest[p + c]));
                off += far > 6;
                lit += px[p] + px[p + 1] + px[p + 2] > 0;
            }
            printf(" %.6f %.6f", (double)lit / all, (double)off / all);
            if (film && lit) {
                CGContextRef c = CGBitmapContextCreate((void *)px, eye->across, eye->down, 8, eye->across * 4, NSColorSpace.sRGBColorSpace.CGColorSpace, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
                CGImageRef image = CGBitmapContextCreateImage(c);
                NSData *png = [[[NSBitmapImageRep alloc] initWithCGImage:image] representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
                [png writeToFile:[NSString stringWithFormat:@"%@-%d.png", film, i] atomically:YES];
                CGImageRelease(image);
                CGContextRelease(c);
            }
        }
        printf("\n");
    }
}

// MARK: one launch

static void print_usage(const char *what, pid_t pid) {
    struct rusage_info_v6 u = { 0 };
    proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&u);
    printf("%s %.4f %llu %llu %.4f %llu\n", what, now(), u.ri_phys_footprint, u.ri_lifetime_max_phys_footprint,
        in_ms(u.ri_user_time + u.ri_system_time), u.ri_interrupt_wkups + u.ri_pkg_idle_wkups);
}

// Whoever stops the test doesn't want a Ding left over.
static volatile pid_t opened_pid;
static void stop(int signal) {
    if (opened_pid) kill(opened_pid, SIGKILL);
    _exit(130);
}

int main(int count, char **args) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        if (count == 2 && !strcmp(args[1], "state")) return state();
        if (count != 8) return 64;
        if (!can_see()) { fprintf(stderr, "The screen is locked or asleep, so nothing opened now would be in front.\n"); return 3; }
        if (is_running()) { fprintf(stderr, "Ding is running. Quit it first, or the two get in each other's way.\n"); return 4; }
        if (idle() < 10) { fprintf(stderr, "Somebody is using this Mac.\n"); return 7; }
        IOPMAssertionID awake;
        IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep, kIOPMAssertionLevelOn, CFSTR("Speed test of Ding"), &awake);

        signal(SIGINT, stop);
        signal(SIGTERM, stop);
        NSString *kind = @(args[3]), *log = @(args[4]);
        double x, y, w, h;
        if (sscanf(args[6], "%lf,%lf,%lf,%lf", &x, &y, &w, &h) != 4) return 64;
        bool listener = strcmp(args[7], "-"), film = [kind isEqual:@"film"];
        NSMutableDictionary *env = [@{ @"DING_HOME": @(args[2]) } mutableCopy];
        if (listener) [env addEntriesFromDictionary:@{ @"DING_SPEED": kind, @"DING_SPEED_LOG": log, @"DING_SPEED_SEED": @(args[5]), @"DYLD_INSERT_LIBRARIES": @(args[7]) }];

        Eye *eye = [Eye new];
        SCStream *stream;
        if ([@[@"launch", @"film", @"input-seen"] containsObject:kind]) {
            stream = watch(eye, CGRectMake(x, y, w, h), film ? 2 : .5);
            if (!stream) { fprintf(stderr, "The screen can't be captured. Allow it for your terminal in System Settings, Privacy & Security, Screen Recording.\n"); return 6; }
        }
        // Whatever the launch before set in motion comes to rest, and shows whether anything else is going on.
        busy();
        use();
        usleep(500000);
        NSString *others = busy();
        double load = use();
        // A trial run says so beforehand and is never published.
        bool trial = getenv("DING_SPEED_TRIAL");
        if (!trial && (others.length || load > .15)) { fprintf(stderr, "Something else keeps this Mac busy: %.0f %% %s\n", load * 100, others.UTF8String); return 8; }

        NSWorkspaceOpenConfiguration *how = [NSWorkspaceOpenConfiguration configuration];
        how.activates = YES;
        how.addsToRecentItems = NO;
        how.environment = env;
        __block NSRunningApplication *ding;
        __block NSError *trouble;
        dispatch_semaphore_t opened = dispatch_semaphore_create(0);
        double from = now();
        [NSWorkspace.sharedWorkspace openApplicationAtURL:[NSURL fileURLWithPath:@(args[1])] configuration:how completionHandler:^(NSRunningApplication *it, NSError *error) {
            ding = it;
            trouble = error;
            dispatch_semaphore_signal(opened);
        }];
        dispatch_semaphore_wait(opened, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC));
        if (!ding) { fprintf(stderr, "Ding didn't open: %s\n", trouble.localizedDescription.UTF8String); return 5; }
        pid_t pid = opened_pid = ding.processIdentifier;
        printf("request %.4f\n", from);

        if ([kind isEqual:@"rest"]) {
            for (int i = 0; i <= 60; i++) {
                wait_until(from + i * 500);
                print_usage("rest", pid);
            }
        } else if (listener) {
            while (access(log.fileSystemRepresentation, F_OK) && !kill(pid, 0) && now() < from + 70000) usleep(20000);
        }
        wait_until(from + 1200);
        print_usage("end", pid);
        // Ding itself is new since then, so only the others count here.
        others = busy();
        double loads[1] = { 0 };
        getloadavg(loads, 1);
        printf("disturbed %d\nuse %.3f %.3f %.2f\n", !trial && others.length > 0, load, use(), loads[0]);
        printf("touched %d\n", idle() * 1000 < now() - from);
        // Is it in front, and where? The windows come from front to back; layer 0 leaves out what is always on top.
        bool front = true;
        for (NSDictionary *window in CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID))) {
            if ([window[(id)kCGWindowLayer] intValue]) continue;
            CGRect at;
            CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)window[(id)kCGWindowBounds], &at);
            if ([window[(id)kCGWindowOwnerPID] intValue] == pid) printf("front %d %.0f,%.0f,%.0f,%.0f\n", front, at.origin.x, at.origin.y, at.size.width, at.size.height);
            front = false;
        }
        if (stream) {
            dispatch_semaphore_t done = dispatch_semaphore_create(0);
            [stream stopCaptureWithCompletionHandler:^(NSError *error) { dispatch_semaphore_signal(done); }];
            dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));
            tell(eye, film ? log : nil);
        }

        // Asked to quit as from the Dock. Only this one process, never another Ding.
        [ding terminate];
        for (int i = 0; i < 250 && !kill(pid, 0); i++) usleep(20000);
        if (!kill(pid, 0)) { printf("killed 1\n"); kill(pid, SIGKILL); usleep(300000); }
        IOPMAssertionRelease(awake);
    }
    return 0;
}
