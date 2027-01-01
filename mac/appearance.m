// Tells Zonu about the Mac's appearance and display settings, waking the event loop on a change.
// The toolkit gives each window a look of its own but never reports the system's.
#import <AppKit/AppKit.h>

// Which of the languages Zonu speaks the Mac prefers for it, in the order of ALL_LANGS in core/lang.blood. English also when
// it prefers none of them. Info.plist names the same ones, so that the system's own dialogs follow.
uint32_t zonu_language(void) {
    NSArray<NSString *> *all = @[@"en", @"de", @"fr", @"it", @"es", @"ru", @"ja", @"zh-Hans", @"zh-Hant"];
    NSString *best = [NSBundle preferredLocalizationsFromArray:all].firstObject;
    NSUInteger at = best ? [all indexOfObject:best] : 0;
    return at == NSNotFound ? 0 : (uint32_t)at;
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

// Read these once and on notification, never per frame. Bit 0 is for the appearance.
static uint32_t display_options(NSWorkspace *workspace) {
    return (workspace.accessibilityDisplayShouldReduceMotion ? 2u : 0u)
         | (workspace.accessibilityDisplayShouldIncreaseContrast ? 4u : 0u)
         | (workspace.accessibilityDisplayShouldReduceTransparency ? 8u : 0u);
}

// Main thread only, like everything in AppKit.
uint32_t zonu_appearance(void) {
    static ZonuAppearance *watcher;
    static uint32_t options;
    NSApplication *app = [NSApplication sharedApplication];
    if (!watcher) {
        watcher = [ZonuAppearance new];
        [app addObserver:watcher forKeyPath:@"effectiveAppearance" options:0 context:NULL];
        NSWorkspace *workspace = NSWorkspace.sharedWorkspace;
        [workspace.notificationCenter addObserverForName:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                options = display_options(NSWorkspace.sharedWorkspace);
                zonu_wake();
            }];
        options = display_options(workspace);
    }
    NSAppearanceName name = [app.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return options | ([name isEqualToString:NSAppearanceNameDarkAqua] ? 1u : 0u);
}

// Light or dark for the whole app, whatever macOS uses: 1 for light, 2 for dark, and 0 to follow macOS again.
// `effectiveAppearance` above follows, and with it everything that macOS draws.
void zonu_theme(uint32_t which) {
    NSAppearanceName name = which == 1 ? NSAppearanceNameAqua : which == 2 ? NSAppearanceNameDarkAqua : nil;
    [NSApplication sharedApplication].appearance = name ? [NSAppearance appearanceNamed:name] : nil;
}

// The first day of the week in System Settings, 0 for Monday to 6 for Sunday. Read again only when it changes.
uint32_t zonu_week_start(void) {
    static uint32_t start = 7;
    if (start == 7) {
        static id watcher;
        if (!watcher) {
            watcher = [NSNotificationCenter.defaultCenter addObserverForName:NSCurrentLocaleDidChangeNotification object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { start = 7; zonu_wake(); }];
        }
        // NSCalendar counts from 1 for Sunday.
        start = (uint32_t)((NSCalendar.autoupdatingCurrentCalendar.firstWeekday + 5) % 7);
    }
    return start;
}

// How dates and times are written in System Settings: 1 if the day comes before the month, plus 2 for a clock of twelve
// hours. Read again only when it changes.
uint32_t zonu_date_style(void) {
    static uint32_t style = 4;
    if (style == 4) {
        static id watcher;
        if (!watcher) {
            watcher = [NSNotificationCenter.defaultCenter addObserverForName:NSCurrentLocaleDidChangeNotification object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { style = 4; zonu_wake(); }];
        }
        NSDateFormatter *formatter = [NSDateFormatter new];
        formatter.locale = NSLocale.autoupdatingCurrentLocale;
        formatter.timeStyle = NSDateFormatterNoStyle;
        formatter.dateStyle = NSDateFormatterShortStyle;
        NSString *date = formatter.dateFormat;
        NSUInteger day = [date rangeOfString:@"d"].location, month = [date rangeOfString:@"M"].location;
        formatter.dateStyle = NSDateFormatterNoStyle;
        formatter.timeStyle = NSDateFormatterShortStyle;
        BOOL twelve = [formatter.dateFormat rangeOfString:@"a"].location != NSNotFound;
        style = (day < month ? 1u : 0u) | (twelve ? 2u : 0u);
    }
    return style;
}
