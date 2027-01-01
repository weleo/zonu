// What macOS decides about the windows: their title bars, and the colours of the system. The toolkit gives them
// the tall kind of bar with 52 points; Zonu's have the compact one with 40. That puts the window's buttons on
// the middle line and makes all of the bar move the window.
#import <AppKit/AppKit.h>

void zonu_wake(void);

static NSString *main_title;

// Once, before there is a window, with the `name` in the title of the main one. The bar is put right when its
// window gets its size, so before it is seen.
// The first is the main window. The other one has the settings: as in every app they keep their size, don't go
// into the Dock, and lie over the main window when that fills the screen.
void zonu_slim_title(const uint8_t *name, size_t length) {
    main_title = [[NSString alloc] initWithBytes:name length:length encoding:NSUTF8StringEncoding];
    __block BOOL first = YES;
    for (NSNotificationName name in @[NSWindowDidResizeNotification, NSWindowDidBecomeKeyNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            NSWindow *window = note.object;
            if (!window.toolbar || window.toolbarStyle == NSWindowToolbarStyleUnifiedCompact) return;
            NSRect frame = window.frame;
            window.toolbarStyle = NSWindowToolbarStyleUnifiedCompact;
            [window setFrame:frame display:NO];
            if (!first) {
                window.styleMask &= ~(NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable);
                window.collectionBehavior = NSWindowCollectionBehaviorFullScreenAuxiliary;
            }
            first = NO;
        }];
}

// In full screen it has no toolbar.
static NSWindow *main_window(void) {
    // Blood pumps events in its own pools. Don't let the windows array keep closed windows alive.
    @autoreleasepool {
        for (NSWindow *window in NSApp.windows) if (window.visible && [window.title isEqualToString:main_title]) return window;
    }
    return nil;
}

// About the main window: how tall the title bar is, where the window's own buttons end, in points, and whether
// it is in front, or another window of Zonu is. The first two are 0 in full screen, where macOS takes the buttons
// away. -1 while there is no window.
int32_t zonu_title_size(uint32_t which) {
    NSWindow *window = main_window();
    if (which == 3) return NSApp.active && NSApp.mainWindow != window;
    if (!window) return -1;
    if (which == 2) return NSApp.active && window.mainWindow;
    if (window.styleMask & NSWindowStyleMaskFullScreen) return 0;
    NSButton *last = [window standardWindowButton:NSWindowZoomButton];
    return (int32_t)lround(which ? NSMaxX([last convertRect:last.bounds toView:nil]) : NSHeight(window.frame) - NSMaxY(window.contentLayoutRect));
}

// The accent colour chosen in the System Settings, and the colour of a window, as 0xRRGGBB.
uint32_t zonu_system_color(uint32_t which) {
    __block uint32_t out = 0;
    [NSApplication.sharedApplication.effectiveAppearance performAsCurrentDrawingAppearance:^{
        NSColor *color = [which ? NSColor.windowBackgroundColor : NSColor.controlAccentColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        out = (uint32_t)lround(color.redComponent * 255) << 16 | (uint32_t)lround(color.greenComponent * 255) << 8 | (uint32_t)lround(color.blueComponent * 255);
    }];
    return out;
}

static void put(float *out, NSRect r) { out[0] = r.origin.x, out[1] = r.origin.y, out[2] = r.size.width, out[3] = r.size.height; }

// The part of each screen that windows may use, the one with the menu bar first. Four numbers each, from the lower left.
size_t zonu_win_screens(float *out, size_t room) {
    size_t n = 0;
    for (NSScreen *screen in NSScreen.screens) if (n + 4 <= room) put(out + n, screen.visibleFrame), n += 4;
    return n;
}

// Where the main window is, and then the same for its screen: 0 while there is none to see, 2 in full screen, else 1.
// Wakes Zonu from now on whenever that changes.
uint32_t zonu_win_frame(float *out, size_t room) {
    static BOOL listening;
    if (!listening) {
        listening = YES;
        for (NSNotificationName name in @[NSWindowDidMoveNotification, NSWindowDidResizeNotification, NSWindowDidEnterFullScreenNotification, NSWindowDidExitFullScreenNotification])
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                if ([((NSWindow *)note.object).title isEqualToString:main_title]) zonu_wake();
            }];
    }
    NSWindow *window = main_window();
    if (!window.screen || window.miniaturized || room < 8) return 0;
    put(out, window.frame), put(out + 4, window.screen.visibleFrame);
    return window.styleMask & NSWindowStyleMaskFullScreen ? 2 : 1;
}

void zonu_win_place(float x, float y, float w, float h) { [main_window() setFrame:NSMakeRect(x, y, w, h) display:NO]; }
