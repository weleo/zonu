// The listener of the speed test. It isn't part of Zonu: ./tools/speed.sh builds it as a library of its own, and
// DYLD_INSERT_LIBRARIES loads it beside the very program people download. It notes when things happen and, in some runs,
// sends keys, clicks and scrolling. Notes stay in memory and are written once at the end, so that writing costs no time in between.
// Every time is in ms on the clock that Metal, too, uses for when a frame was shown. Compiled without ARC.
// ZONU_SPEED says what to do: launch only takes notes, first also clicks as soon as there is a window, input and scroll do what
// their names say, and clock does some of both and numbers each picture, so that the eye in speed_open.m can tell them apart.
#import <AppKit/AppKit.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <os/signpost.h>
#include <errno.h>
#include <fcntl.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <pthread.h>
#include <spawn.h>
#include <stdarg.h>
#include <stdatomic.h>
#include <sys/stat.h>
#include <sys/time.h>

// The size of Zonu's wallpaper, WALL_W and WALL_H in host.blood. It takes longer than all other pictures together.
enum { WALL_W = 1600, WALL_H = 1000, FRAMES = 8192, EVENTS = 4096, MARKS = 32, BEATS = 8192 };

typedef struct {
    double asked, got, committed, cpu, shown, gpu_from, gpu_to;
    // The texture it is drawn into, only to tell it from others. It may long have been let go.
    const void *onto;
} Frame;
typedef struct {
    const char *what;
    double due, posted, taken, cpu;
} Event;
typedef struct {
    const char *name;
    double at;
} Mark;

static Frame frames[FRAMES];
static Event events[EVENTS];
static Mark marks[MARKS];
static double beats[BEATS][2];
static _Atomic int frame_count, mark_count, beat_count, event_count;
static int foreign, complete = -1, notes = -1;
static _Atomic bool wall;
static bool listening, planned, first, input, scroll, numbered;
// The layer of the main window. Quick Add has one of its own, and there may be a transparent one above this one.
static CAMetalLayer *surface;
static os_log_t signposts;

static double now(void) { return CACurrentMediaTime() * 1000; }
// Processor time of this thread, which stands still while it waits.
static double worked(void) { return clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) / 1e6; }

// Each mark ends one phase of the launch and begins the next, in Instruments as well.
static void mark(const char *name, double at) {
    int i = atomic_fetch_add(&mark_count, 1);
    if (i >= MARKS) return;
    marks[i] = (Mark){ name, at };
    if (i) os_signpost_interval_end(signposts, OS_SIGNPOST_ID_EXCLUSIVE, "phase", "until %{public}s", name);
    os_signpost_interval_begin(signposts, OS_SIGNPOST_ID_EXCLUSIVE, "phase", "after %{public}s", name);
}
#define ONCE(name) do { static atomic_flag done = ATOMIC_FLAG_INIT; if (!atomic_flag_test_and_set(&done)) mark(name, now()); } while (0)

// MARK: calls to the system

// Whether Zonu opened the made-up to-dos, and whether it ever opened others. Only with the first and without the second is
// anything typed or clicked, and that is asked again before every single key.
static const char BOOK[] = "zonu.json";
static struct stat scratch;
static bool have_scratch;
static _Atomic bool made_up, real;
static bool may_type(void) { return made_up && !real; }

// The whole run has to end then, whatever else becomes of this launch, and Zonu may not live to write its notes.
static void raise_alarm(void) {
    if (atomic_exchange(&real, true)) return;
    const char *log = getenv("ZONU_SPEED_LOG");
    char path[PATH_MAX];
    if (!log) return;
    // Either of the two is the alarm. The second needs no room on the disk.
    int fd = snprintf(path, sizeof path, "%s.strange", log) < (int)sizeof path ? open(path, O_CREAT | O_WRONLY, 0644) : -1;
    if (fd >= 0) close(fd);
    if (snprintf(path, sizeof path, "%s.clear", log) < (int)sizeof path) unlink(path);
}

// Looks at a file that is open, whatever it was called when it was asked for: by a relative name, through a folder that was opened
// before, or through a link. True if it is a book.
static bool saw_book(int fd, const char *asked) {
    if (fd < 0) return false;
    int before = errno;
    const char *cut = asked ? strrchr(asked, '/') : NULL, *name = cut ? cut + 1 : asked ?: "";
    char path[PATH_MAX] = "";
    bool known = fcntl(fd, F_GETPATH, path) != -1;
    char *last = known ? strrchr(path, '/') : NULL;
    // Also what is about to become the book, and copies of it.
    bool book = strcasestr(name, BOOK) || (last && strcasestr(last + 1, BOOK));
    if (book) {
        struct stat file, folder;
        bool whole = last && !strcasecmp(last + 1, BOOK);
        if (last) *(last == path ? last + 1 : last) = 0;
        // The folder is compared and not its name. A second name for the same file could be that of somebody's own.
        bool ours = last && have_scratch && !fstat(fd, &file) && file.st_nlink <= 1 && !stat(path, &folder) && folder.st_dev == scratch.st_dev && folder.st_ino == scratch.st_ino;
        if (!ours) raise_alarm(); else if (whole) made_up = true;
        book = whole || !strcasecmp(name, BOOK);
    }
    errno = before;
    return book;
}
static void note_book(int fd, const char *path, double at) {
    static atomic_flag done = ATOMIC_FLAG_INIT;
    if (saw_book(fd, path) && !atomic_flag_test_and_set(&done)) mark("book", at);
}
static int see_open(const char *path, int how, ...) {
    va_list rest;
    va_start(rest, how);
    int mode = how & O_CREAT ? va_arg(rest, int) : 0;
    va_end(rest);
    double at = now();
    int fd = open(path, how, mode);
    note_book(fd, path, at);
    return fd;
}
static int see_openat(int dir, const char *path, int how, ...) {
    va_list rest;
    va_start(rest, how);
    int mode = how & O_CREAT ? va_arg(rest, int) : 0;
    va_end(rest);
    double at = now();
    int fd = openat(dir, path, how, mode);
    note_book(fd, path, at);
    return fd;
}
// Zonu asks /usr/bin/defaults whether motion is to be reduced.
static int see_spawn(pid_t *pid, const char *file, const posix_spawn_file_actions_t *acts, const posix_spawnattr_t *attr, char *const argv[], char *const envp[]) {
    ONCE("motion");
    return posix_spawnp(pid, file, acts, attr, argv, envp);
}
#define INTERPOSE(ours, theirs) __attribute__((used)) static const struct { const void *a, *b; } swap_##theirs \
    __attribute__((section("__DATA,__interpose"))) = { (const void *)ours, (const void *)theirs }
INTERPOSE(see_open, open);
INTERPOSE(see_openat, openat);
INTERPOSE(see_spawn, posix_spawnp);

// MARK: calls to AppKit and Metal

typedef struct {
    const char *what;
    double at;
    double x, y;
    const char *text;
    int key, wheel;
} Step;
static Step steps[EVENTS];
static int step_count;
static NSWindow *aim;
static NSInteger number;
static double tall;
static NSWindow *main_window(void);
static double click(const char *what, double at, double x, double y);
static bool press_button(Step *s);
static bool post_step(int i, double due);
static void finish_up(void);

// Puts ours in the place of a method. What was there is kept in `theirs` before, because another thread may call it at any moment.
// It must be done once for each. Where several threads could come by, dispatch_once lets the others wait until it is done.
static void swap(Class class, SEL name, IMP ours, void *theirs) {
    Method method = class_getInstanceMethod(class, name);
    if (!method) return;
    __atomic_store_n((IMP *)theirs, method_getImplementation(method), __ATOMIC_RELEASE);
    method_setImplementation(method, ours);
}

static void (*finish)(id, SEL);
static void see_finish(id app, SEL name) {
    ONCE("appkit");
    finish(app, name);
}

static void (*order)(id, SEL, id);
static void see_order(NSWindow *window, SEL name, id sender) {
    ONCE("window");
    order(window, name, sender);
    if (!first || planned || window != main_window() || !may_type()) return;
    // The earliest click there can be, on All. It waits until Zonu is ready for it.
    planned = true;
    aim = window;
    number = window.windowNumber;
    tall = window.contentView.bounds.size.height;
    click("first", 0, 90, 193);
    if (press_button(&steps[0])) post_step(0, now());
}

// Which frame is drawn into this texture, or -1 if it isn't one of the main window. Metal uses the same few textures in turn, so the
// last one with it is meant.
static int frame_into(id<MTLTexture> onto) {
    int n = MIN(frame_count, FRAMES);
    for (int i = n - 1; onto && i >= 0 && i >= n - 8; i--) if (frames[i].onto == onto) return i;
    return -1;
}
// Command buffers and pens carry the number of the frame they are for, counted from 1.
static char belongs;
static void belong(id it, int frame) { objc_setAssociatedObject(it, &belongs, @(frame + 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
static int frame_of(id it) { return [objc_getAssociatedObject(it, &belongs) intValue] - 1; }

// The wallpaper counts from the frame that draws it. Its texture is there long before, while other cores still paint into it, and it
// may be drawn into something nobody sees. From the queue to what draws, each class shows itself the first time it is used. Once the
// wallpaper is found, drawing is left alone. If any of this doesn't take hold, there is no draw-complete, and tools/speed.blood
// takes that for a fault of the test.
static void (*draw_with)(id, SEL, id, NSUInteger);
static void see_draw_with(id<MTLRenderCommandEncoder> pen, SEL name, id<MTLTexture> it, NSUInteger where) {
    if (!wall && it.width == WALL_W && it.height == WALL_H) {
        int i = frame_of(pen);
        if (i >= 0 && !atomic_exchange(&wall, true)) {
            complete = i;
            mark("draw-complete", frames[i].asked);
            method_setImplementation(class_getInstanceMethod(object_getClass(pen), name), (IMP)draw_with);
        }
    }
    draw_with(pen, name, it, where);
}
static id (*get_pen)(id, SEL, id);
static id see_pen(id<MTLCommandBuffer> buffer, SEL name, MTLRenderPassDescriptor *how) {
    id pen = get_pen(buffer, name, how);
    int i = frame_into(how.colorAttachments[0].texture);
    if (i >= 0) belong(buffer, i);
    if (!pen || wall) return pen;
    belong(pen, i);
    static dispatch_once_t once;
    dispatch_once(&once, ^{ swap(object_getClass(pen), @selector(setFragmentTexture:atIndex:), (IMP)see_draw_with, &draw_with); });
    return pen;
}
static id (*get_buffer)(id, SEL);
static id see_buffer(id<MTLCommandQueue> queue, SEL name) {
    id buffer = get_buffer(queue, name);
    static dispatch_once_t once;
    if (buffer) dispatch_once(&once, ^{ swap(object_getClass(buffer), @selector(renderCommandEncoderWithDescriptor:), (IMP)see_pen, &get_pen); });
    return buffer;
}
static id (*get_queue)(id, SEL);
static id see_queue(id<MTLDevice> device, SEL name) {
    id queue = get_queue(device, name);
    static dispatch_once_t once;
    if (queue) dispatch_once(&once, ^{ swap(object_getClass(queue), @selector(commandBuffer), (IMP)see_buffer, &get_buffer); });
    return queue;
}
static void see_device(id<MTLDevice> device) {
    static dispatch_once_t once;
    if (device) dispatch_once(&once, ^{ swap(object_getClass(device), @selector(newCommandQueue), (IMP)see_queue, &get_queue); });
}
// Blood asks for all of them, and for the usual one if there are several.
static NSArray<id<MTLDevice>> *see_devices(void) {
    NSArray *all = MTLCopyAllDevices();
    see_device(all.firstObject);
    return all;
}
static id<MTLDevice> see_usual(void) {
    id<MTLDevice> it = MTLCreateSystemDefaultDevice();
    see_device(it);
    return it;
}
INTERPOSE(see_devices, MTLCopyAllDevices);
INTERPOSE(see_usual, MTLCreateSystemDefaultDevice);

// Eighteen squares of 8 points at (24, 500) say which picture this is: white, black, then its number in 16 bits.
static id<MTLRenderPipelineState> paint;
static void (*present)(id, SEL, id);
static void see_present(id<MTLCommandBuffer> buffer, SEL name, id<CAMetalDrawable> it) {
    int i = frame_into(it.texture);
    if (i >= 0 && paint) {
        int number = (i & 0xffff) | 2 << 16;
        // 2 pixels a point on most displays, and 1 on others.
        double scale = surface.contentsScale;
        MTLRenderPassDescriptor *how = [MTLRenderPassDescriptor renderPassDescriptor];
        how.colorAttachments[0].texture = it.texture;
        how.colorAttachments[0].loadAction = MTLLoadActionLoad;
        how.colorAttachments[0].storeAction = MTLStoreActionStore;
        id<MTLRenderCommandEncoder> pen = [buffer renderCommandEncoderWithDescriptor:how];
        [pen setRenderPipelineState:paint];
        for (int k = 0; k < 18; k++) {
            float light = number >> (17 - k) & 1;
            [pen setScissorRect:(MTLScissorRect){ (24 + k * 8) * scale, 500 * scale, 8 * scale, 8 * scale }];
            [pen setFragmentBytes:&light length:sizeof light atIndex:0];
            [pen drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
        }
        [pen endEncoding];
    }
    present(buffer, name, it);
}
static void get_paint(void) {
    NSString *code = @"using namespace metal;"
        "vertex float4 v(uint i [[vertex_id]]) { return float4(float2(i == 1 ? 3 : -1, i == 2 ? 3 : -1), 0, 1); }"
        "fragment float4 f(constant float &light [[buffer(0)]]) { return float4(float3(light), 1); }";
    id<MTLLibrary> library = [surface.device newLibraryWithSource:[@"#include <metal_stdlib>\n" stringByAppendingString:code] options:nil error:nil];
    MTLRenderPipelineDescriptor *how = [[MTLRenderPipelineDescriptor new] autorelease];
    how.vertexFunction = [[library newFunctionWithName:@"v"] autorelease];
    how.fragmentFunction = [[library newFunctionWithName:@"f"] autorelease];
    how.colorAttachments[0].pixelFormat = surface.pixelFormat;
    paint = [surface.device newRenderPipelineStateWithDescriptor:how error:nil];
}

// Whether this is the layer of the main window. Its own is asked before the one above it, so the first in that window is the right one.
// Whatever size it has: the same window is half as many pixels wide on some displays.
static bool is_main(CAMetalLayer *layer) {
    if (surface || !pthread_main_np()) return surface && layer == surface;
    CALayer *root = main_window().contentView.layer;
    for (CALayer *it = root ? layer : nil; it; it = it.superlayer) if (it == root) surface = layer;
    return surface;
}
static id (*drawable)(id, SEL);
static id see_drawable(CAMetalLayer *layer, SEL name) {
    double asked = now();
    id<CAMetalDrawable> it = drawable(layer, name);
    if (!it || !is_main(layer)) return it;
    int i = atomic_fetch_add(&frame_count, 1);
    if (i >= FRAMES) return it;
    frames[i].onto = it.texture;
    frames[i].asked = asked;
    frames[i].got = now();
    if (i == 0) mark("draw", asked);
    // 0 for a frame that Metal knows no time for. Those of the launch are such: they come up together with the window.
    [it addPresentedHandler:^(id<MTLDrawable> shown) { frames[i].shown = shown.presentedTime * 1000; }];
    return it;
}

static void (*commit)(id, SEL);
static void see_commit(id<MTLCommandBuffer> buffer, SEL name) {
    int i = frame_of(buffer);
    if (pthread_main_np() && i >= 0) {
        [buffer addCompletedHandler:^(id<MTLCommandBuffer> done) {
            frames[i].gpu_from = done.GPUStartTime * 1000;
            frames[i].gpu_to = done.GPUEndTime * 1000;
        }];
        commit(buffer, name);
        frames[i].committed = now();
        frames[i].cpu = worked();
    } else commit(buffer, name);
}

// MARK: keys, clicks and scrolling

static NSWindow *main_window(void) {
    // It is called what the app is called.
    NSString *name = NSBundle.mainBundle.infoDictionary[@"CFBundleName"];
    for (NSWindow *window in NSApp.windows) if ([window.title isEqualToString:name]) return window;
    return nil;
}

// macOS looks for the window under a wheel event by where the pointer really is.
static NSWindow *(*window_of)(id, SEL);
static NSInteger (*number_of)(id, SEL);
static NSPoint (*place_of)(id, SEL);
static NSWindow *see_window(NSEvent *e, SEL name) { return e.type == NSEventTypeScrollWheel ? aim : window_of(e, name); }
static NSInteger see_number(NSEvent *e, SEL name) { return e.type == NSEventTypeScrollWheel ? aim.windowNumber : number_of(e, name); }
static NSPoint see_place(NSEvent *e, SEL name) { return e.type == NSEventTypeScrollWheel ? NSMakePoint(500, 350) : place_of(e, name); }

static double chance(double most) { return drand48() * most; }
static double click(const char *what, double at, double x, double y) {
    steps[step_count++] = (Step){ .what = what, .at = at, .x = x, .y = y };
    return at;
}
static double press(const char *what, double at, const char *text, int key) {
    steps[step_count++] = (Step){ .what = what, .at = at, .text = text, .key = key };
    return at;
}

// The moment something is due has nothing to do with the refresh of the display, nor with whether Zonu is done
// with what came before. Otherwise a frozen window would be asked fewer questions.
static double plan_input(double t, int rounds) {
    t = click("focus", t, 500, 71) + 400;
    for (int round = 0; round < rounds; round++) {
        for (int i = 0; i < 3; i++) t = press("letter", t, (const char *[]){ "t", "e", "a" }[i], (int[]){ 17, 14, 0 }[i]) + 180 + chance(50);
        t = press("add", t, "\r", 36) + 300 + chance(50);
    }
    // A ticked to-do stays for a moment before it leaves the list, and the next one moves up.
    for (int i = 0; i < rounds; i++) t = click("tick", t, 265, 120) + 1200 + chance(50);
    t = press("find", t, "f", 3) + 400;
    for (int round = 0; round < (rounds + 1) / 2; round++) {
        for (int i = 0; i < 4; i++) t = press("search", t, (const char *[]){ "m", "i", "l", "k" }[i], (int[]){ 46, 34, 37, 40 }[i]) + 220 + chance(50);
        for (int i = 0; i < 4; i++) t = press("clear", t, "\x7f", 51) + 180 + chance(50);
    }
    return t;
}
// Through All, back and forth, a second each way: 240 small steps a second, so that every frame has something new to show.
static void plan_scroll(double t, int seconds) {
    t = click("all", t, 90, 193) + 1500;
    for (int i = 0; i < seconds * 240; i++) steps[step_count++] = (Step){ .what = "wheel", .at = t + i / 0.24, .wheel = i / 240 % 2 ? 5 : -5 };
}

static void wait_until(double ms) {
    static mach_timebase_info_data_t base;
    if (!base.denom) mach_timebase_info(&base);
    mach_wait_until((uint64_t)(ms * 1e6) * base.denom / base.numer);
}

static void post(Step *s, double due, NSInteger number, double tall) {
    double time = due / 1000;
    NSPoint at = NSMakePoint(s->x, tall - s->y);
    if (s->wheel) {
        CGEventRef raw = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitPixel, 1, s->wheel);
        NSEvent *e = [NSEvent eventWithCGEvent:raw];
        CFRelease(raw);
        [NSApp postEvent:e atStart:NO];
    } else if (s->text) {
        NSString *text = @(s->text);
        [NSApp postEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:at modifierFlags:!strcmp(s->what, "find") ? NSEventModifierFlagCommand : 0
            timestamp:time windowNumber:number context:nil characters:text charactersIgnoringModifiers:text isARepeat:NO keyCode:s->key] atStart:NO];
    } else {
        [NSApp postEvent:[NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:at modifierFlags:0 timestamp:time
            windowNumber:number context:nil eventNumber:0 clickCount:1 pressure:0] atStart:NO];
    }
}


// Both ask first and say whether they did it.
static bool post_step(int i, double due) {
    if (!may_type()) return false;
    events[i].what = steps[i].what;
    events[i].due = due;
    events[i].posted = now();
    event_count = i + 1;
    post(&steps[i], due, number, tall);
    return true;
}
static bool press_button(Step *s) {
    if (!may_type()) return false;
    [NSApp postEvent:[NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(s->x, tall - s->y) modifierFlags:0
        timestamp:now() / 1000 windowNumber:number context:nil eventNumber:0 clickCount:1 pressure:1] atStart:NO];
    return true;
}

// On a thread of its own: were the main thread busy, a timer there would come late and hide just that.
static void *play(void *_) {
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    double from = now();
    bool still = scroll && !input;
    // Not one more, once it may not.
    bool go = true;
    for (int i = 0; go && i < step_count; i++) {
        @autoreleasepool {
            Step *s = &steps[i];
            double due = from + s->at;
            if (still && s->wheel) {
                // The list has come to rest: time for a picture of it, from outside.
                still = false;
                wait_until(due - 900);
                char path[1024];
                snprintf(path, sizeof path, "%s.still", getenv("ZONU_SPEED_LOG"));
                close(open(path, O_CREAT | O_WRONLY, 0644));
            }
            if (!s->wheel && !s->text) {
                // A finger holds the button for a moment. What counts is when it lets go.
                wait_until(due - 60);
                go = press_button(s);
            }
            if (!go) break;
            wait_until(due);
            go = post_step(i, due);
        }
    }
    if (go) wait_until(now() + 1200);
    dispatch_async(dispatch_get_main_queue(), ^{ finish_up(); });
    return NULL;
}

// When the display takes each picture it could have, and when it wants the next, whether or not Zonu has one for it.
@interface Beat : NSObject
@end
@implementation Beat
- (void)beat:(CADisplayLink *)link {
    int i = atomic_fetch_add(&beat_count, 1);
    if (i >= BEATS) return;
    beats[i][0] = link.timestamp * 1000;
    beats[i][1] = link.targetTimestamp * 1000;
}
@end
static void *count_beats(void *screen) {
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    @autoreleasepool {
        CADisplayLink *link = [(NSScreen *)screen displayLinkWithTarget:[Beat new] selector:@selector(beat:)];
        [link addToRunLoop:NSRunLoop.currentRunLoop forMode:NSRunLoopCommonModes];
        CFRunLoopRun();
    }
    return NULL;
}
static void spawn(void *(*what)(void *), void *with) {
    pthread_t thread;
    pthread_create(&thread, NULL, what, with);
    pthread_detach(thread);
}

static void start(void) {
    if (!may_type()) return finish_up();
    planned = true;
    aim = main_window();
    number = aim.windowNumber;
    tall = aim.contentView.bounds.size.height;
    // Only now, because it isn't needed for the launch and would cost it time.
    id<MTLCommandBuffer> buffer = [[surface.device newCommandQueue] commandBuffer];
    swap(object_getClass(buffer), @selector(commit), (IMP)see_commit, &commit);
    if (numbered) {
        get_paint();
        swap(object_getClass(buffer), @selector(presentDrawable:), (IMP)see_present, &present);
    }
    double t = 100;
    if (input) t = plan_input(t, numbered ? 3 : 8) + 400;
    if (scroll) {
        CGEventRef raw = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitPixel, 1, 1);
        Class class = object_getClass([NSEvent eventWithCGEvent:raw]);
        CFRelease(raw);
        swap(class, @selector(window), (IMP)see_window, &window_of);
        swap(class, @selector(windowNumber), (IMP)see_number, &number_of);
        swap(class, @selector(locationInWindow), (IMP)see_place, &place_of);
        plan_scroll(t, numbered ? 2 : 5);
        spawn(count_beats, aim.screen);
    }
    spawn(play, NULL);
}

// MARK: the loop of Zonu

static void after(double ms, dispatch_block_t what) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW, ms * NSEC_PER_MSEC), dispatch_get_main_queue(), what); }

static NSEvent *(*next)(id, SEL, NSEventMask, NSDate *, NSRunLoopMode, BOOL);
static NSEvent *see_next(NSApplication *app, SEL name, NSEventMask mask, NSDate *until, NSRunLoopMode mode, BOOL take) {
    if (!listening && complete >= 0 && app.active && app.keyWindow) {
        listening = true;
        mark("listening", now());
        after(first ? 1500 : 700, ^{ if (input || scroll) start(); else finish_up(); });
    }
    NSEvent *e = next(app, name, mask, until, mode, take);
    if (!e || !planned) return e;
    NSEventType type = e.type;
    // Sent while it still might, and not taken yet.
    if (!may_type() && (type == NSEventTypeKeyDown || type == NSEventTypeLeftMouseDown || type == NSEventTypeLeftMouseUp || type == NSEventTypeScrollWheel)) return nil;
    if (type != NSEventTypeKeyDown && type != NSEventTypeLeftMouseUp && type != NSEventTypeScrollWheel) return e;
    static int turn;
    // They come in the order they were sent. A wheel event has no time of its own to know it by.
    if (turn < event_count && (type == NSEventTypeScrollWheel || fabs(e.timestamp * 1000 - events[turn].due) < .01)) {
        events[turn].taken = now();
        events[turn++].cpu = worked();
    } else foreign++;
    return e;
}

// MARK: the end

static void finish_up(void) {
    static bool done;
    if (done) return;
    done = true;
    const char *log = getenv("ZONU_SPEED_LOG");
    char part[1024];
    snprintf(part, sizeof part, "%s.part", log);
    // The display goes on while this is written.
    int all_frames = frame_count, all_beats = beat_count;
    FILE *f = notes < 0 ? NULL : fdopen(notes, "w");
    if (!f) return;
    fprintf(f, "attempt %s\npid %d\nkind %s\nseed %s\n", getenv("ZONU_SPEED_ID"), getpid(), getenv("ZONU_SPEED"), getenv("ZONU_SPEED_SEED"));
    fprintf(f, "asked %d %d %d\n", step_count, all_frames, all_beats);
    // 0 for none, 1 for the made-up ones alone, 2 for any other.
    fprintf(f, "book %d\n", real ? 2 : made_up);
    NSWindow *window = main_window();
    fprintf(f, "window %d %d %d %d %.0f %.0f %ld\n", NSApp.active, window.isKeyWindow, (window.occlusionState & NSWindowOcclusionStateVisible) != 0,
        foreign, surface.drawableSize.width, surface.drawableSize.height, (long)window.screen.maximumFramesPerSecond);
    for (int i = 0; i < MIN(mark_count, MARKS); i++) fprintf(f, "mark %s %.4f\n", marks[i].name, marks[i].at);
    int count = MIN(all_frames, FRAMES);
    for (int i = 0; i < count; i++) {
        Frame *x = &frames[i];
        fprintf(f, "frame %d %.4f %.4f %.4f %.4f %.4f %.4f %.4f\n", i, x->asked, x->got, x->committed, x->cpu, x->gpu_from, x->gpu_to, x->shown);
    }
    for (int i = 0; i < event_count; i++) fprintf(f, "event %s %.4f %.4f %.4f %.4f\n", events[i].what, events[i].due, events[i].posted, events[i].taken, events[i].cpu);
    for (int i = 0; i < MIN(all_beats, BEATS); i++) fprintf(f, "beat %.4f %.4f\n", beats[i][0], beats[i][1]);
    fprintf(f, "end %.4f\n", now());
    fclose(f);
    rename(part, log);
}

__attribute__((constructor)) static void load(void) {
    const char *kind = getenv("ZONU_SPEED");
    if (!kind || !getenv("ZONU_SPEED_LOG") || !getenv("ZONU_SPEED_ID") || !getenv("ZONU_HOME")) return;
    double at = now();
    have_scratch = !stat(getenv("ZONU_HOME"), &scratch);
    // Made now, so that the eye can tell a Zonu that hangs from one without a listener. Notes of another launch are never written over.
    char part[1024];
    snprintf(part, sizeof part, "%s.part", getenv("ZONU_SPEED_LOG"));
    notes = open(part, O_CREAT | O_EXCL | O_WRONLY, 0644);
    // Zonu's own child processes start without it.
    unsetenv("DYLD_INSERT_LIBRARIES");
    signposts = os_log_create("nu.zo.speed", "launch");
    struct proc_bsdinfo me;
    struct timeval wall_now;
    gettimeofday(&wall_now, NULL);
    double same = now();
    if (proc_pidinfo(getpid(), PROC_PIDTBSDINFO, 0, &me, sizeof me) == sizeof me) {
        mark("process", same - ((wall_now.tv_sec - (double)me.pbi_start_tvsec) * 1000 + (wall_now.tv_usec - (double)me.pbi_start_tvusec) / 1000));
    }
    mark("loaded", at);
    first = strstr(kind, "first");
    numbered = !strcmp(kind, "clock");
    input = numbered || !strcmp(kind, "input");
    scroll = numbered || !strcmp(kind, "scroll");
    srand48(atol(getenv("ZONU_SPEED_SEED") ?: "1"));

    swap(NSApplication.class, @selector(finishLaunching), (IMP)see_finish, &finish);
    swap(NSApplication.class, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:), (IMP)see_next, &next);
    swap(NSWindow.class, @selector(makeKeyAndOrderFront:), (IMP)see_order, &order);
    swap(CAMetalLayer.class, @selector(nextDrawable), (IMP)see_drawable, &drawable);
    // Should anything never happen, the notes still get out.
    after(input || scroll ? 60000 : 8000, ^{ finish_up(); });
    mark("zonu", now());
}
