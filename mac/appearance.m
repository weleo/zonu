// Tells Zonu whether the Mac is light or dark, and wakes its event loop when that changes.
// The toolkit gives each window a look of its own but never reports the system's.
#import <AppKit/AppKit.h>

// Which of the languages Zonu speaks the Mac prefers for it: 0 for English, 1 for German. English also when the Mac
// prefers none of the two. Info.plist names the same ones, so that the system's own dialogs follow.
uint32_t zonu_language(void) {
    return [[NSBundle preferredLocalizationsFromArray:@[@"en", @"de"]].firstObject isEqualToString:@"de"];
}

// The loop sleeps until something happens in the window; an empty event counts. Any thread may call this.
void zonu_wake(void) {
    @autoreleasepool {
        [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                           timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0]
                 atStart:NO];
    }
}

@interface ZonuAppearance : NSObject
@end

@implementation ZonuAppearance
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    zonu_wake();
}
@end

// Main thread only, like everything in AppKit.
uint32_t zonu_is_dark(void) {
    static ZonuAppearance *watcher;
    NSApplication *app = [NSApplication sharedApplication];
    if (!watcher) {
        watcher = [ZonuAppearance new];
        [app addObserver:watcher forKeyPath:@"effectiveAppearance" options:0 context:NULL];
    }
    NSAppearanceName name = [app.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [name isEqualToString:NSAppearanceNameDarkAqua] ? 1u : 0u;
}
