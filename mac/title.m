// What macOS decides about the main window: its title bar, and the colours of the system. The toolkit gives it the tall kind of bar with 52 points; Ding's has 40,
// which is the compact kind. That puts the window's buttons on the middle line and makes all of it move the window.
#import <AppKit/AppKit.h>

// Once, before there is a window. The bar is put right when its window gets its size, so before it is seen.
void ding_slim_title(void) {
    for (NSNotificationName name in @[NSWindowDidResizeNotification, NSWindowDidBecomeKeyNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            NSWindow *window = note.object;
            if (!window.toolbar || window.toolbarStyle == NSWindowToolbarStyleUnifiedCompact) return;
            NSRect frame = window.frame;
            window.toolbarStyle = NSWindowToolbarStyleUnifiedCompact;
            [window setFrame:frame display:NO];
        }];
}

// How tall the title bar is, and where the window's own buttons end, in points. Both are 0 in full screen,
// where macOS takes them away.
int32_t ding_title_size(uint32_t which) {
    for (NSWindow *window in NSApp.windows) {
        if (!window.toolbar || !window.visible) continue;
        if (window.styleMask & NSWindowStyleMaskFullScreen) return 0;
        NSButton *last = [window standardWindowButton:NSWindowZoomButton];
        return (int32_t)lround(which ? NSMaxX([last convertRect:last.bounds toView:nil]) : NSHeight(window.frame) - NSMaxY(window.contentLayoutRect));
    }
    return -1;
}

// The accent colour chosen in the System Settings, and the colour of a window, as 0xRRGGBB.
uint32_t ding_system_color(uint32_t which) {
    __block uint32_t out = 0;
    [NSApplication.sharedApplication.effectiveAppearance performAsCurrentDrawingAppearance:^{
        NSColor *color = [which ? NSColor.windowBackgroundColor : NSColor.controlAccentColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        out = (uint32_t)lround(color.redComponent * 255) << 16 | (uint32_t)lround(color.greenComponent * 255) << 8 | (uint32_t)lround(color.blueComponent * 255);
    }];
    return out;
}
