// Tries out when the listener of the speed test types and when it doesn't, with made-up files in a scratch folder. Opens no window
// and no Ding. ./tools/speed_test.sh builds and runs it.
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
    SURE(!open_one(in("home/none/ding.json")) && !open_one(in("nowhere/ding.json")) && !may_type() && !real && !alarmed());
    SURE(open_one(in("home/ding.json")) && may_type() && !alarmed());
    // By way of a link to the folder, and the other way round.
    again(in("home"));
    SURE(open_one(in("way/ding.json")) && may_type());
    again(in("way"));
    SURE(open_one(in("home/ding.json")) && may_type());

    // By its bare name, in a folder that was opened before.
    int home = open(in("home"), O_RDONLY | O_DIRECTORY), own = open(in("own"), O_RDONLY | O_DIRECTORY);
    again(in("home"));
    int fd = see_openat(home, "ding.json", O_RDONLY);
    SURE(fd >= 0 && may_type());
    close(fd);
    fd = see_openat(own, "ding.json", O_RDONLY);
    SURE(fd >= 0 && !may_type() && real && alarmed());
    close(fd);
    // By its bare name in the folder Ding is in.
    again(in("home"));
    SURE(!fchdir(own) && open_one("ding.json") && real && !may_type());
    close(home);
    close(own);

    // Somebody's own, under any name and by any way.
    for (int i = 0; i < 6; i++) {
        again(in("home"));
        SURE(open_one(in("home/ding.json")) && may_type());
        const char *way = (const char *[]){ "own/ding.json", "home/../own/ding.json", "own/DING.JSON", "link", "leads/ding.json", "twice/ding.json" }[i];
        if (access(in(way), F_OK)) continue; // DING.JSON, where the disk tells them apart
        // The last two are in a folder that is itself the scratch folder.
        if (i >= 4) again(in(i == 4 ? "leads" : "twice"));
        SURE(open_one(in(way)) && real && !may_type() && alarmed());
        // Once is enough, whatever comes afterwards.
        SURE(open_one(in("home/ding.json")) && !may_type());
    }
    // One that is only about to become the book.
    again(in("home"));
    fd = see_open(in("own/ding.json.new"), O_CREAT | O_WRONLY, 0600);
    SURE(fd >= 0 && real);
    close(fd);
    // Anything else says nothing, and without a scratch folder every book is somebody's own.
    again(in("home"));
    SURE(open_one(in("own/other.json")) && !made_up && !real);
    again(in("nowhere"));
    SURE(open_one(in("home/ding.json")) && real && !may_type());
    return 0;
}

static void *later(void *_) {
    usleep(100000);
    open_one(in("own/ding.json"));
    return NULL;
}
static int keys(void) {
    [NSApplication sharedApplication];
    // Forty keys, 10 ms apart. After a tenth of a second another book is opened.
    for (int i = 0; i < 40; i++) press("letter", i * 10, "t", 17);
    again(in("home"));
    play(NULL);
    SURE(!event_count);
    SURE(open_one(in("home/ding.json")));
    play(NULL);
    SURE(event_count == 40);
    event_count = 0;
    spawn(later, NULL);
    play(NULL);
    SURE(event_count > 0 && event_count < 20 && real);
    int sent = event_count;
    SURE(!post_step(0, now()) && !press_button(&steps[0]) && event_count == sent);

    // What was sent and not taken yet doesn't reach Ding either.
    next = (void *)[NSApplication instanceMethodForSelector:@selector(nextEventMatchingMask:untilDate:inMode:dequeue:)];
    planned = true;
    for (int i = 0; i < 100; i++) SURE(!see_next(NSApp, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:), NSEventMaskKeyDown, nil, NSDefaultRunLoopMode, YES));
    return 0;
}

int main(void) {
    @autoreleasepool {
        char scratch_name[] = "/tmp/ding-speed-try-XXXXXX";
        if (!mkdtemp(scratch_name) || !realpath(scratch_name, top)) return 1;
        for (int i = 0; i < 4; i++) mkdir(in((const char *[]){ "home", "own", "leads", "twice" }[i]), 0755);
        make("home/ding.json");
        make("own/ding.json");
        make("own/other.json");
        symlink(in("home"), in("way"));
        symlink(in("own/ding.json"), in("link"));
        symlink(in("own/ding.json"), in("leads/ding.json"));
        make("twice/ding.json");
        link(in("twice/ding.json"), in("twice/other.json"));
        setenv("DING_SPEED_LOG", in("log"), 1);
        int result = books() ?: keys();
        // Only what was made here.
        for (int i = 0; i < 11; i++) unlink(in((const char *[]){ "home/ding.json", "own/ding.json", "own/ding.json.new", "own/other.json", "way", "link", "leads/ding.json", "twice/ding.json", "twice/other.json", "log.strange", "log.part" }[i]));
        for (int i = 0; i < 4; i++) rmdir(in((const char *[]){ "home", "own", "leads", "twice" }[i]));
        rmdir(top);
        if (!result) puts("ok");
        return result;
    }
}
