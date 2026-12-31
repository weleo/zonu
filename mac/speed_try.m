// Tries out when the listener of the speed test types and when it doesn't, with made-up files in a scratch folder. Opens no window
// and no Zonu. ./tools/speed_test.sh builds and runs it.
#include "speed_watch.m"

#define SURE(what) do { if (!(what)) { fprintf(stderr, "speed_try.m:%d: %s isn't so.\n", __LINE__, #what); return 1; } } while (0)

static char top[PATH_MAX];
static const char *in(const char *name) {
    static char path[4][PATH_MAX];
    static int turn;
    char *to = path[turn++ % 4];
    snprintf(to, PATH_MAX, "%s/%s", top, name);
    return to;
}
static void make(const char *name) { close(open(in(name), O_CREAT | O_WRONLY, 0644)); }
// Starts over as a launch does, with the scratch folder called `home`.
static void again(const char *home) {
    made_up = real = false;
    have_scratch = !stat(home, &scratch);
    unlink(in("log.strange"));
    make("log.clear");
}
static bool alarmed(void) { return !access(in("log.strange"), F_OK); }
static bool open_one(const char *path) {
    int fd = see_open(path, O_RDONLY);
    if (fd >= 0) close(fd);
    return fd >= 0;
}

static int books(void) {
    // Asked for and not there is not opened. Neither is it a reason to type nor an alarm.
    again(in("home"));
    SURE(!open_one(in("home/none/zonu.json")) && !open_one(in("nowhere/zonu.json")) && !may_type() && !real && !alarmed());
    SURE(open_one(in("home/zonu.json")) && may_type() && !alarmed());
    // By way of a link to the folder, and the other way round.
    again(in("home"));
    SURE(open_one(in("way/zonu.json")) && may_type());
    again(in("way"));
    SURE(open_one(in("home/zonu.json")) && may_type());

    // By its bare name, in a folder that was opened before.
    int home = open(in("home"), O_RDONLY | O_DIRECTORY), own = open(in("own"), O_RDONLY | O_DIRECTORY);
    again(in("home"));
    int fd = see_openat(home, "zonu.json", O_RDONLY);
    SURE(fd >= 0 && may_type());
    close(fd);
    fd = see_openat(own, "zonu.json", O_RDONLY);
    SURE(fd >= 0 && !may_type() && real && alarmed());
    close(fd);
    // By its bare name in the folder Zonu is in.
    again(in("home"));
    SURE(!fchdir(own) && open_one("zonu.json") && real && !may_type());
    close(home);
    close(own);

    // On a full disk no alarm could be made. A folder in its place keeps it from being made here.
    again(in("home"));
    SURE(open_one(in("home/zonu.json")) && !access(in("log.clear"), F_OK) && !mkdir(in("log.strange"), 0755));
    SURE(open_one(in("own/zonu.json")) && real && !may_type() && access(in("log.clear"), F_OK));
    rmdir(in("log.strange"));

    // Somebody's own, under any name and by any way.
    for (int i = 0; i < 6; i++) {
        again(in("home"));
        SURE(open_one(in("home/zonu.json")) && may_type());
        const char *way = (const char *[]){ "own/zonu.json", "home/../own/zonu.json", "own/ZONU.JSON", "link", "leads/zonu.json", "twice/zonu.json" }[i];
        if (access(in(way), F_OK)) continue; // ZONU.JSON, where the disk tells them apart
        // The last two are in a folder that is itself the scratch folder.
        if (i >= 4) again(in(i == 4 ? "leads" : "twice"));
        SURE(open_one(in(way)) && real && !may_type() && alarmed());
        // Once is enough, whatever comes afterwards.
        SURE(open_one(in("home/zonu.json")) && !may_type());
    }
    // One that is only about to become the book.
    again(in("home"));
    fd = see_open(in("own/zonu.json.new"), O_CREAT | O_WRONLY, 0600);
    SURE(fd >= 0 && real);
    close(fd);
    // Anything else says nothing, and without a scratch folder every book is somebody's own.
    again(in("home"));
    SURE(open_one(in("own/other.json")) && !made_up && !real);
    again(in("nowhere"));
    SURE(open_one(in("home/zonu.json")) && real && !may_type());
    return 0;
}

static void *later(void *_) {
    usleep(100000);
    open_one(in("own/zonu.json"));
    return NULL;
}
static int keys(void) {
    [NSApplication sharedApplication];
    // Forty keys, 10 ms apart. After a tenth of a second another book is opened.
    for (int i = 0; i < 40; i++) press("letter", i * 10, "t", 17);
    again(in("home"));
    play(NULL);
    SURE(!event_count);
    SURE(open_one(in("home/zonu.json")));
    play(NULL);
    SURE(event_count == 40);
    event_count = 0;
    spawn(later, NULL);
    play(NULL);
    SURE(event_count > 0 && event_count < 20 && real);
    int sent = event_count;
    SURE(!post_step(0, now()) && !press_button(&steps[0]) && event_count == sent);

    // What was sent and not taken yet doesn't reach Zonu either.
    next = (void *)[NSApplication instanceMethodForSelector:@selector(nextEventMatchingMask:untilDate:inMode:dequeue:)];
    planned = true;
    for (int i = 0; i < 100; i++) SURE(!see_next(NSApp, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:), NSEventMaskKeyDown, nil, NSDefaultRunLoopMode, YES));
    return 0;
}

// A frame that draws a picture of this size, onto nothing anybody sees.
static void draw_one(id<MTLCommandQueue> queue, id<MTLTexture> onto, id<MTLTexture> it) {
    frames[atomic_fetch_add(&frame_count, 1)].asked = now();
    id<MTLCommandBuffer> buffer = [queue commandBuffer];
    MTLRenderPassDescriptor *how = [MTLRenderPassDescriptor renderPassDescriptor];
    how.colorAttachments[0].texture = onto;
    how.colorAttachments[0].loadAction = MTLLoadActionClear;
    id<MTLRenderCommandEncoder> pen = [buffer renderCommandEncoderWithDescriptor:how];
    [pen setFragmentTexture:it atIndex:0];
    [pen endEncoding];
    [buffer commit];
    [buffer waitUntilCompleted];
}
static int wallpaper(void) {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    // Without graphics there is no Zonu either.
    if (!device) return 0;
    see_device(device);
    id<MTLCommandQueue> queue = [device newCommandQueue];
    id<MTLTexture> (^sized)(NSUInteger, NSUInteger) = ^(NSUInteger w, NSUInteger h) {
        MTLTextureDescriptor *how = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:w height:h mipmapped:NO];
        how.usage = MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget;
        return [device newTextureWithDescriptor:how];
    };
    // It is there from the start, and still nothing is finished before a frame draws it.
    id<MTLTexture> onto = sized(64, 64), icon = sized(36, 36), painting = sized(WALL_W, WALL_H);
    int before = mark_count;
    SURE(complete == -1);
    draw_one(queue, onto, icon);
    SURE(complete == -1);
    draw_one(queue, onto, painting);
    SURE(complete == 1 && mark_count == before + 1 && !strcmp(marks[before].name, "draw-complete") && marks[before].at == frames[1].asked);
    draw_one(queue, onto, painting);
    SURE(complete == 1 && mark_count == before + 1);
    return 0;
}

int main(void) {
    @autoreleasepool {
        char scratch_name[] = "/tmp/zonu-speed-try-XXXXXX";
        if (!mkdtemp(scratch_name) || !realpath(scratch_name, top)) return 1;
        for (int i = 0; i < 4; i++) mkdir(in((const char *[]){ "home", "own", "leads", "twice" }[i]), 0755);
        make("home/zonu.json");
        make("own/zonu.json");
        make("own/other.json");
        symlink(in("home"), in("way"));
        symlink(in("own/zonu.json"), in("link"));
        symlink(in("own/zonu.json"), in("leads/zonu.json"));
        make("twice/zonu.json");
        link(in("twice/zonu.json"), in("twice/other.json"));
        setenv("ZONU_SPEED_LOG", in("log"), 1);
        int result = books() ?: keys() ?: wallpaper();
        // Only what was made here.
        for (int i = 0; i < 12; i++) unlink(in((const char *[]){ "home/zonu.json", "own/zonu.json", "own/zonu.json.new", "own/other.json", "way", "link", "leads/zonu.json", "twice/zonu.json", "twice/other.json", "log.strange", "log.clear", "log.part" }[i]));
        for (int i = 0; i < 4; i++) rmdir(in((const char *[]){ "home", "own", "leads", "twice" }[i]));
        rmdir(top);
        if (!result) puts("ok");
        return result;
    }
}
