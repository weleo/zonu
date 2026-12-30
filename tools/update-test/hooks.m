// Appended to mac/menu.m in the scratch build alone. Fail closed before reaching the store.
#import <unistd.h>
#import <signal.h>
#define ROOT "SCRATCH_ROOT/"
__attribute__((constructor)) static void proofStart(void) {
    const char *stable = getenv("ZONU_HOME"), *nightly = getenv("ZONU_NIGHTLY_HOME");
    if (!stable || !nightly || strcmp(stable, ROOT "stable") || strcmp(nightly, ROOT "nightly")) _exit(91);
    FILE *fp = fopen(ROOT "pids", "a");
    if (!fp) _exit(92);
    fprintf(fp, "%d\n", getpid());
    fclose(fp);
    if (!unlink(ROOT "late")) sleep(14);
}

void zonu_up_mark(const uint8_t *name, size_t length) {
    char path[PATH_MAX];
    snprintf(path, sizeof path, ROOT "%.*s", (int)length, name);
    // A byte per event lets the harness distinguish startup from a later refresh.
    FILE *fp = fopen(path, "a");
    if (!fp) _exit(93);
    fputc(1, fp);
    fclose(fp);
    snprintf(path, sizeof path, ROOT "kill-%.*s", (int)length, name);
    if (!unlink(path)) kill(getpid(), SIGKILL);
    if (length == 5 && !memcmp(name, "saved", 5) && !access(ROOT "stalled", F_OK)) {
        FILE *book = fopen(ROOT "stable/zonu.json", "a");
        if (!book) _exit(94);
        usleep(900000);
        fclose(book);
    }
}

#ifdef MENU_DRIVER
static uint32_t action;
uint32_t zonu_up_action(void) {
    uint32_t next = action;
    action = 0;
    return next;
}

// Click the actual menu item, or ask to quit in the same way the Dock does.
static void proofDrive(void) {
    zonu_up_mark((uint8_t *)"window", 6);
    [NSTimer scheduledTimerWithTimeInterval:0.02 repeats:YES block:^(NSTimer *timer) {
        if (!unlink(ROOT "quit")) {
            [timer invalidate];
            [NSApp terminate:nil];
            return;
        }
        if (!unlink(ROOT "toggle")) { action = 1; choose(0); }
        if (!unlink(ROOT "approve")) { action = 2; choose(0); }
        BOOL check = !access(ROOT "manual", F_OK);
        if (!check && access(ROOT "restart", F_OK)) return;
        NSString *title = check ? @"Check for Updates…" : @"Restart to update";
        for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
            for (NSMenuItem *item in top.submenu.itemArray) {
                if (item.hidden || ![item.title isEqualToString:title]) continue;
                if (!unlink(check ? ROOT "manual" : ROOT "restart")) [NSApp sendAction:item.action to:item.target from:item];
                return;
            }
        }
    }];
}
#endif
