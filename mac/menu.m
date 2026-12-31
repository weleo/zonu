// Puts Zonu's items into the menu bar the toolkit makes, and keeps the number of the chosen one until
// Blood asks for it. What the items say and do is in core/menu.blood.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

enum { DOCK = 63 };

static NSMutableArray<NSNumber *> *chosen;
static NSMutableArray<NSMenuItem *> *alternatives;
static uint64_t can, on;
static NSMenu *dock;

static void choose(NSInteger number) {
    [chosen addObject:@(number)];
    // The loop sleeps until something happens in the window; an empty event counts.
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                       timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0]
             atStart:NO];
}

@interface ZonuMenu : NSObject <NSMenuItemValidation>
@end

@implementation ZonuMenu
- (void)choose:(NSMenuItem *)item { choose(item.tag); }
// From the Dock menu, which doesn't bring the app forward by itself.
- (void)chooseInFront:(NSMenuItem *)item {
    choose(DOCK);
    choose(item.tag);
}
- (BOOL)validateMenuItem:(NSMenuItem *)item {
    item.state = item.menu != dock && on >> item.tag & 1 ? NSControlStateValueOn : NSControlStateValueOff;
    // ⌘⌫ also erases words. The window knows whether a field has the keyboard, so the key stays its own.
    if ([item.keyEquivalent isEqualToString:@"\b"] && NSApp.currentEvent.type == NSEventTypeKeyDown) return NO;
    return can >> item.tag & 1;
}
// A click on the Dock icon. The toolkit hears of it but doesn't pass it on.
- (void)reopen:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply { choose(DOCK); }
@end

static ZonuMenu *target;

static NSMenu *dockMenu(id self, SEL command, NSApplication *app) { return dock; }

// The menu on the icon in the Dock: `number⇥title⇥1 if it needs the window`, or an empty line to part two groups. macOS
// asks the delegate of the app for it, and the toolkit's has none.
void zonu_menu_dock(const uint8_t *sheet, size_t length) {
    dock = [NSMenu new];
    NSString *text = [[NSString alloc] initWithBytes:sheet length:length encoding:NSUTF8StringEncoding];
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *part = [line componentsSeparatedByString:@"\t"];
        if (part.count != 3) { [dock addItem:NSMenuItem.separatorItem]; continue; }
        NSMenuItem *item = [dock addItemWithTitle:part[1] action:part[2].boolValue ? @selector(chooseInFront:) : @selector(choose:) keyEquivalent:@""];
        item.target = target;
        item.tag = part[0].integerValue;
    }
    class_addMethod([(id)NSApp.delegate class], @selector(applicationDockMenu:), (IMP)dockMenu, "@@:@");
}

static NSMenuItem *itemDoing(NSString *what) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        for (NSMenuItem *item in top.submenu.itemArray) if (item.action && [NSStringFromSelector(item.action) isEqualToString:what]) return item;
    return nil;
}

// What the items that aren't Zonu's are called here, by what they do. Empty in English.
static NSMutableDictionary<NSString *, NSString *> *names;

static void name(NSMenuItem *item) {
    NSString *title = item.action ? names[NSStringFromSelector(item.action)] : nil;
    if (title && ![item.title isEqualToString:title]) item.title = title;
}

// Once, after the first window: that is when the toolkit makes its menus.
void zonu_menu(const uint8_t *sheet, size_t length) {
    target = [ZonuMenu new];
    chosen = [NSMutableArray new];
    alternatives = [NSMutableArray new];
    NSString *text = [[NSString alloc] initWithBytes:sheet length:length encoding:NSUTF8StringEncoding];
    NSMenu *menu = nil;
    NSInteger place = 0, spot = 0;
    names = [NSMutableDictionary new];
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *part = [line componentsSeparatedByString:@"\t"];
        if ([line hasPrefix:@"="]) {
            names[[part[0] substringFromIndex:1]] = part[1];
        } else if ([line hasPrefix:@">"]) {
            NSString *title = [part[0] substringFromIndex:1];
            NSMenuItem *known = part[1].length ? itemDoing(part[1]) : nil;
            menu = known.menu;
            menu.title = title;
            if (!menu) {
                menu = [[NSMenu alloc] initWithTitle:title];
                NSMenuItem *top = [NSMenuItem new];
                top.submenu = menu;
                [NSApp.mainMenu insertItem:top atIndex:place];
            }
            place = [NSApp.mainMenu indexOfItemWithSubmenu:menu] + 1;
            spot = part[2].boolValue && known ? [menu indexOfItem:known] + 1 : 0;
        } else if (part.count == 4) {
            NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:part[1] action:@selector(choose:) keyEquivalent:part[2]];
            // Blood counts ⌘ ⇧ ⌥ ⌃ as 1 2 4 8.
            NSInteger keys = part[3].integerValue;
            item.keyEquivalentModifierMask = (keys & 1 ? NSEventModifierFlagCommand : 0) | (keys & 2 ? NSEventModifierFlagShift : 0)
                | (keys & 4 ? NSEventModifierFlagOption : 0) | (keys & 8 ? NSEventModifierFlagControl : 0);
            item.target = target;
            item.tag = part[0].integerValue;
            if (keys & 16) {
                item.hidden = YES;
                [alternatives addObject:item];
            }
            [menu insertItem:item atIndex:spot++];
        } else if (line.length) {
            [menu insertItem:[NSMenuItem separatorItem] atIndex:spot++];
        }
    }
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) for (NSMenuItem *item in top.submenu.itemArray) name(item);
    // macOS adds "Close All" later, and writes it with ß.
    if (names.count) [NSNotificationCenter.defaultCenter addObserverForName:NSMenuDidAddItemNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        NSMenu *grown = note.object;
        NSInteger at = [note.userInfo[@"NSMenuItemIndex"] integerValue];
        if (grown.supermenu == NSApp.mainMenu && at >= 0 && at < grown.numberOfItems) name([grown itemAtIndex:at]);
    }];
    // Help comes last. macOS adds its search field to it.
    NSApp.helpMenu = menu;
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:target andSelector:@selector(reopen:reply:)
                                                   forEventClass:kCoreEventClass andEventID:kAEReopenApplication];
}

// The number chosen longest ago, or 0.
uint32_t zonu_menu_next(void) {
    NSNumber *first = chosen.firstObject;
    if (!first) return 0;
    [chosen removeObjectAtIndex:0];
    return first.unsignedIntValue;
}

// One bit for each number: whether it can be chosen, and whether it has a tick.
void zonu_menu_state(uint64_t now_can, uint64_t now_on) {
    if (can != now_can) for (NSMenuItem *item in alternatives) item.hidden = !(now_can >> item.tag & 1);
    can = now_can;
    on = now_on;
}

// ---- Menus in the window ----

static NSInteger popped;

@interface ZonuPop : NSObject
@end

@implementation ZonuPop
- (void)pop:(NSMenuItem *)item { popped = item.tag; }
@end

// Shows a menu at a point of the window that is in use, counted from its upper left corner, and returns the number of
// the line that was chosen, or 0. Everything else waits meanwhile, as in every app with an open menu.
// `how` is 0 when the point is the menu's corner, 1 when it is the middle of its lower edge, and 2 when the
// line with the tick belongs there. The lines come from core/pop.blood.
uint32_t zonu_pop(const uint8_t *sheet, size_t length, int32_t x, int32_t y, uint32_t how) {
    @autoreleasepool {
        NSView *view = NSApp.keyWindow.toolbar ? NSApp.keyWindow.contentView : nil;
        if (!view) for (NSWindow *window in NSApp.windows) if (window.toolbar && window.visible) view = window.contentView;
        if (!view) return 0;
        ZonuPop *target = [ZonuPop new];
        NSMenu *menu = [NSMenu new];
        NSMenuItem *last = nil, *ticked = nil;
        NSInteger number = 0;
        NSString *text = [[NSString alloc] initWithBytes:sheet length:length encoding:NSUTF8StringEncoding];
        for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
            number++;
            NSArray<NSString *> *part = [line componentsSeparatedByString:@"\t"];
            if (part.count != 6) {
                if (menu.numberOfItems && [text componentsSeparatedByString:@"\n"].count > number) [menu addItem:NSMenuItem.separatorItem];
                continue;
            }
            NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:part[0] action:@selector(pop:) keyEquivalent:part[2]];
            item.target = target;
            item.tag = number;
            item.enabled = part[5].boolValue;
            if (part[1].length) item.image = [NSImage imageWithSystemSymbolName:part[1] accessibilityDescription:nil];
            if (part[3].boolValue) { item.state = NSControlStateValueOn; ticked = item; }
            if (part[4].boolValue) {
                if (!last.submenu) { last.submenu = [NSMenu new]; last.submenu.autoenablesItems = NO; last.enabled = YES; }
                [last.submenu addItem:item];
            } else {
                [menu addItem:item];
                last = item;
            }
        }
        menu.autoenablesItems = NO;
        NSPoint at = NSMakePoint(x, view.flipped ? y : view.bounds.size.height - y);
        if (how == 1) { at.x -= menu.size.width / 2; at.y += view.flipped ? -menu.size.height : menu.size.height; }
        popped = 0;
        NSUInteger held = NSEvent.pressedMouseButtons;
        [menu popUpMenuPositioningItem:how == 2 ? ticked : nil atLocation:at inView:view];
        // The menu swallows the end of the click that opened it; without it the toolkit waits for one.
        for (int button = 0; button < 2; button++) if (held >> button & 1)
            [NSApp postEvent:[NSEvent mouseEventWithType:button ? NSEventTypeRightMouseUp : NSEventTypeLeftMouseUp location:view.window.mouseLocationOutsideOfEventStream
                                           modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:view.window.windowNumber
                                                 context:nil eventNumber:0 clickCount:1 pressure:0] atStart:NO];
        return (uint32_t)popped;
    }
}
