// Puts Zonu's items into the menu bar the toolkit makes, and keeps the number of the chosen one until
// Blood asks for it. What the items say and do is in core/menu.blood.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

// UNDO and REDO are the toolkit's own items. Only whether they can be chosen comes from Zonu. The same as in core/menu.blood.
enum { REDO = 189, UNDO = 190, DOCK = 191 };

static NSMutableArray<NSNumber *> *chosen;
static NSMutableArray<NSMenuItem *> *alternatives;
static NSMutableArray<NSMenuItem *> *commands;
static uint64_t can[3], on[3];
// The items that share their key with a later one, and that key.
static NSMapTable<NSMenuItem *, NSString *> *shared;
// What Undo and Redo are called for Zonu, and for a panel of macOS.
static NSArray<NSString *> *titles, *plain;

static BOOL bit(const uint64_t words[3], NSInteger tag) {
    return tag > 0 && tag < DOCK && (words[tag / 64] >> (tag % 64) & 1);
}

static void bindKey(NSMenuItem *item, NSString *key, NSInteger keys) {
    // The recorder stores ⇧; as the base key and Shift. AppKit matches the typed colon, even where it is on another key.
    if ([key isEqual:@";"] && (keys & 2)) { key = @":"; keys &= ~2; }
    else if ([key isEqual:@"↑"]) key = @"\uf700";
    else if ([key isEqual:@"↓"]) key = @"\uf701";
    else if ([key isEqual:@"←"]) key = @"\uf702";
    else if ([key isEqual:@"→"]) key = @"\uf703";
    else if ([key hasPrefix:@"F"] && key.length > 1) {
        unichar code = NSF1FunctionKey + [key substringFromIndex:1].integerValue - 1;
        key = [NSString stringWithCharacters:&code length:1];
    }
    if (keys & 64) [shared setObject:key forKey:item];
    // core/keyboard.blood has already found the key for this keyboard, and Settings shows the same one.
    item.allowsAutomaticKeyEquivalentLocalization = NO;
    item.keyEquivalent = key;
    item.keyEquivalentModifierMask = (keys & 1 ? NSEventModifierFlagCommand : 0) | (keys & 2 ? NSEventModifierFlagShift : 0)
        | (keys & 4 ? NSEventModifierFlagOption : 0) | (keys & 8 ? NSEventModifierFlagControl : 0);
}
static NSMenu *dock;

// Find and Go To must reach the window before the next text or Return in the same poll.
extern uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b);
static uint64_t inputHost;
static uint32_t hotkeyEvent, findItem, goToItem;

void zonu_menu_input(uint64_t host, uint32_t kind, uint32_t find, uint32_t goTo) {
    inputHost = host;
    hotkeyEvent = kind;
    findItem = find;
    goToItem = goTo;
}

static void choose(NSInteger number) {
    if (inputHost && (number == findItem || number == goToItem) &&
        blood_ui_post_event(inputHost, hotkeyEvent, 0, number, 0)) return;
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
// What has the keyboard does it, as if this weren't in between.
- (void)undo:(NSMenuItem *)item { [NSApp sendAction:_cmd to:nil from:item]; }
- (void)redo:(NSMenuItem *)item { [NSApp sendAction:_cmd to:nil from:item]; }
- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if (item.tag == UNDO || item.tag == REDO) {
        // A panel of macOS knows by itself. It gets a copy, as it may write what it would undo into the title.
        id to = [NSApp targetForAction:item.action to:nil from:item];
        BOOL ours = !to || [to isKindOfClass:NSClassFromString(@"UiMetalView")];
        NSArray<NSString *> *names = ours && titles.count == 2 ? titles : plain;
        NSString *title = names[item.tag == REDO];
        if (![item.title isEqualToString:title]) item.title = title;
        if (!ours) return ![to respondsToSelector:@selector(validateMenuItem:)] || [to validateMenuItem:[item copy]];
        // macOS swallows the key of a grey item. The window has to hear ⌘Z all the same: it knows what the keyboard is in.
        NSEvent *now = NSApp.currentEvent;
        return (now.type == NSEventTypeKeyDown && now.modifierFlags & NSEventModifierFlagCommand) || bit(can, item.tag);
    }
    item.state = item.menu != dock && bit(on, item.tag) ? NSControlStateValueOn : NSControlStateValueOff;
    // ⌘⌫ also erases words. The window knows whether a field has the keyboard, so the key stays its own.
    if ([item.keyEquivalent isEqualToString:@"\b"] && NSApp.currentEvent.type == NSEventTypeKeyDown) return NO;
    return bit(can, item.tag);
}
// A click on the Dock icon. The toolkit hears of it but doesn't pass it on.
- (void)reopen:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply { choose(DOCK); }
@end

static ZonuMenu *target;

// What Undo and Redo do now, one on each line. They are put into the menu when it opens.
void zonu_menu_history(const uint8_t *text, size_t length) {
    titles = [[[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] componentsSeparatedByString:@"\n"];
}

static NSMenu *dockMenu(id self, SEL command, NSApplication *app) { return dock; }

// The menu on the icon in the Dock: `number⇥title⇥1 if it needs the window`, or an empty line to part two groups. macOS
// asks the delegate of the app for it, and the toolkit's has none. Comes after zonu_menu, whose target it shares.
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

// Install once after the first window. When a shortcut changes, keep the same items and queue.
void zonu_menu(const uint8_t *sheet, size_t length) {
    NSString *text = [[NSString alloc] initWithBytes:sheet length:length encoding:NSUTF8StringEncoding];
    static __weak NSMenu *installed;
    shared = [NSMapTable strongToStrongObjectsMapTable];
    if (target && installed == NSApp.mainMenu) {
        [alternatives removeAllObjects];
        for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
            NSArray<NSString *> *part = [line componentsSeparatedByString:@"\t"];
            if (part.count != 4 || !part[0].integerValue) continue;
            NSMenuItem *item = commands[part[0].integerValue - 1];
            bindKey(item, part[2], part[3].integerValue);
            item.hidden = (part[3].integerValue & 16) != 0;
            if (item.hidden) [alternatives addObject:item];
        }
        return;
    }
    installed = NSApp.mainMenu;
    commands = [NSMutableArray new];
    target = [ZonuMenu new];
    chosen = [NSMutableArray new];
    alternatives = [NSMutableArray new];
    NSMenu *menu = nil, *under = nil;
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
            if (part[0].integerValue) [commands addObject:item];
            NSInteger keys = part[3].integerValue;
            bindKey(item, part[2], keys);
            item.target = target;
            item.tag = part[0].integerValue;
            if (keys & 16) {
                item.hidden = YES;
                [alternatives addObject:item];
            }
            if (!item.tag) {
                // Only the name of the menu behind it. Without an action, macOS leaves it on.
                item.action = NULL;
                item.submenu = under = [[NSMenu alloc] initWithTitle:part[1]];
            }
            if (keys & 32) [under addItem:item];
            else [menu insertItem:item atIndex:spot++];
        } else if (line.length) {
            [menu insertItem:[NSMenuItem separatorItem] atIndex:spot++];
        }
    }
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) for (NSMenuItem *item in top.submenu.itemArray) name(item);
    NSMenuItem *undo = itemDoing(@"undo:"), *redo = itemDoing(@"redo:");
    plain = @[undo.title ?: @"", redo.title ?: @""];
    undo.target = redo.target = target;
    undo.tag = UNDO;
    redo.tag = REDO;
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

// Window fallbacks must not keep a key replaced in System Settings.
uint32_t zonu_menu_custom(uint64_t n) {
    return n && n <= commands.count && commands[n - 1].userKeyEquivalent.length != 0;
}

// The number chosen longest ago, or 0.
uint32_t zonu_menu_next(void) {
    NSNumber *first = chosen.firstObject;
    if (!first) return 0;
    [chosen removeObjectAtIndex:0];
    return first.unsignedIntValue;
}

// One bit for each number: whether it can be chosen, and whether it has a tick.
void zonu_menu_state(uint64_t can0, uint64_t can1, uint64_t can2, uint64_t on0, uint64_t on1, uint64_t on2) {
    can[0] = can0;
    can[1] = can1;
    can[2] = can2;
    on[0] = on0;
    on[1] = on1;
    on[2] = on2;
    // A disabled command must let the other command with the same key through.
    for (NSMenuItem *item in shared) {
        NSString *key = bit(can, item.tag) ? [shared objectForKey:item] : @"";
        if (![item.keyEquivalent isEqual:key]) item.keyEquivalent = key;
    }
    for (NSMenuItem *item in alternatives) {
        BOOL hidden = !bit(can, item.tag);
        if (item.hidden != hidden) item.hidden = hidden;
    }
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
            if (part.count != 7) {
                if (menu.numberOfItems && [text componentsSeparatedByString:@"\n"].count > number) [menu addItem:NSMenuItem.separatorItem];
                continue;
            }
            NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:part[0] action:@selector(pop:) keyEquivalent:part[2]];
            item.target = target;
            item.tag = number;
            bindKey(item, part[2], part[6].integerValue);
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
