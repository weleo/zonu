// Puts Ding's items into the menu bar the toolkit makes, and keeps the number of the chosen one until
// Blood asks for it. What the items say and do is in core/menu.blood.
#import <AppKit/AppKit.h>

enum { DOCK = 63 };

static NSMutableArray<NSNumber *> *chosen;
static uint64_t can, on;

static void choose(NSInteger number) {
    [chosen addObject:@(number)];
    // The loop sleeps until something happens in the window; an empty event counts.
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                       timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0]
             atStart:NO];
}

@interface DingMenu : NSObject <NSMenuItemValidation>
@end

@implementation DingMenu
- (void)choose:(NSMenuItem *)item { choose(item.tag); }
- (BOOL)validateMenuItem:(NSMenuItem *)item {
    item.state = on >> item.tag & 1 ? NSControlStateValueOn : NSControlStateValueOff;
    // ⌘⌫ also erases words. The window knows whether a field has the keyboard, so the key stays its own.
    if ([item.keyEquivalent isEqualToString:@"\b"] && NSApp.currentEvent.type == NSEventTypeKeyDown) return NO;
    return can >> item.tag & 1;
}
// A click on the Dock icon. The toolkit hears of it but doesn't pass it on.
- (void)reopen:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply { choose(DOCK); }
@end

static NSMenu *menuNamed(NSString *title) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) if ([top.submenu.title isEqualToString:title]) return top.submenu;
    return nil;
}

// Once, after the first window: that is when the toolkit makes its menus.
void ding_menu(const uint8_t *sheet, size_t length) {
    static DingMenu *target;
    target = [DingMenu new];
    chosen = [NSMutableArray new];
    NSString *text = [[NSString alloc] initWithBytes:sheet length:length encoding:NSUTF8StringEncoding];
    NSMenu *menu = nil;
    NSInteger place = 0, spot = 0;
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *part = [line componentsSeparatedByString:@"\t"];
        if ([line hasPrefix:@">"]) {
            NSString *title = [part[0] substringFromIndex:1];
            menu = menuNamed(title);
            if (!menu) {
                menu = [[NSMenu alloc] initWithTitle:title];
                NSMenuItem *top = [NSMenuItem new];
                top.submenu = menu;
                [NSApp.mainMenu insertItem:top atIndex:place];
                if ([title isEqualToString:@"Help"]) NSApp.helpMenu = menu;
            }
            place = [NSApp.mainMenu indexOfItemWithSubmenu:menu] + 1;
            spot = [menu indexOfItemWithTitle:part[1]] + 1;
        } else if (part.count == 4) {
            NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:part[1] action:@selector(choose:) keyEquivalent:part[2]];
            // Blood counts ⌘ ⇧ ⌥ ⌃ as 1 2 4 8.
            NSInteger keys = part[3].integerValue;
            item.keyEquivalentModifierMask = (keys & 1 ? NSEventModifierFlagCommand : 0) | (keys & 2 ? NSEventModifierFlagShift : 0)
                | (keys & 4 ? NSEventModifierFlagOption : 0) | (keys & 8 ? NSEventModifierFlagControl : 0);
            item.target = target;
            item.tag = part[0].integerValue;
            [menu insertItem:item atIndex:spot++];
        } else if (line.length) {
            [menu insertItem:[NSMenuItem separatorItem] atIndex:spot++];
        }
    }
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:target andSelector:@selector(reopen:reply:)
                                                   forEventClass:kCoreEventClass andEventID:kAEReopenApplication];
}

// The number chosen longest ago, or 0.
uint32_t ding_menu_next(void) {
    NSNumber *first = chosen.firstObject;
    if (!first) return 0;
    [chosen removeObjectAtIndex:0];
    return first.unsignedIntValue;
}

// One bit for each number: whether it can be chosen, and whether it has a tick.
void ding_menu_state(uint64_t now_can, uint64_t now_on) {
    can = now_can;
    on = now_on;
}
