// What macOS decides about the windows: their title bars, and the colours of the system. The toolkit gives them
// the tall kind of bar with 52 points; Zonu's have the compact one with 40. That puts the window's buttons on
// the middle line and makes all of the bar move the window.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

static NSString *main_title;
static __weak NSWindow *settings;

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
                settings = window;
                window.styleMask &= ~(NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable);
                window.collectionBehavior = NSWindowCollectionBehaviorFullScreenAuxiliary;
            }
            first = NO;
        }];
}

// The Settings window is reused. While it is ordered out, let Core Animation retire its
// full-size drawables. Restore at the current backing scale before Blood paints for reveal.
// Never clear layer.contents, which would detach Metal's presentation queue.
uint32_t zonu_settings_surface(uint32_t open) {
    NSWindow *window = settings;
    if (!window || window.visible) return window.visible;
    for (NSView *view in window.contentView.subviews) {
        if (![view.layer isKindOfClass:CAMetalLayer.class]) continue;
        CAMetalLayer *layer = (CAMetalLayer *)view.layer;
        CGSize size = open ? [view convertRectToBacking:view.bounds].size : CGSizeMake(1, 1);
        if (size.width && size.height && !CGSizeEqualToSize(size, layer.drawableSize)) {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            layer.drawableSize = size;
            [CATransaction commit];
        }
        break;
    }
    return 0;
}

// In full screen it has no toolbar.
static NSWindow *main_window(void) {
    for (NSWindow *window in NSApp.windows) if (window.visible && [window.title isEqualToString:main_title]) return window;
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
