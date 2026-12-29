// Tells Ding whether the Mac is light or dark, and wakes its event loop when that changes.
// The toolkit gives each window a look of its own but never reports the system's.
#import <AppKit/AppKit.h>

// The loop sleeps until something happens in the window; an empty event counts. Any thread may call this.
void ding_wake(void) {
    @autoreleasepool {
        [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                           timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0]
                 atStart:NO];
    }
}

@interface DingAppearance : NSObject
@end

@implementation DingAppearance
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    ding_wake();
}
@end

// Main thread only, like everything in AppKit.
uint32_t ding_is_dark(void) {
    static DingAppearance *watcher;
    NSApplication *app = [NSApplication sharedApplication];
    if (!watcher) {
        watcher = [DingAppearance new];
        [app addObserver:watcher forKeyPath:@"effectiveAppearance" options:0 context:NULL];
    }
    NSAppearanceName name = [app.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [name isEqualToString:NSAppearanceNameDarkAqua] ? 1u : 0u;
}
