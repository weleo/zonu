// The title bar of the main window. The toolkit gives it the tall kind of bar with 52 points; Ding's has 40,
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
