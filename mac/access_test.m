// AppKit smoke test. Compiled only in the scratch copy made by tools/access.sh.
// Calls our own process's NSAccessibility methods, never another application's.
#define require(x) do { if (!(x)) { fprintf(stderr, "Failed at %d: %s\n", __LINE__, #x); _Exit(1); } } while (0)

#include "access_text_test.m"

static ZonuElement *findControl(id root, NSString *role, NSString *label) {
    for (ZonuElement *child in [root accessibilityChildren]) {
        if ([child.accessibilityRole isEqual:role] && (!label || [child.accessibilityLabel hasPrefix:label])) return child;
        ZonuElement *found = findControl(child, role, label);
        if (found) return found;
    }
    return nil;
}

static ZonuSurface *surface(BOOL panel, NSWindow *skip) {
    for (NSWindow *w in NSApp.windows) {
        if (w == skip || !w.visible || [w isKindOfClass:NSPanel.class] != panel) continue;
        // No accessibility call here. Each window starts with a different query.
        for (NSView *view in w.contentView.subviews)
            if ([view isKindOfClass:ZonuInput.class]) return objc_getAssociatedObject(view, &surfaces);
    }
    return nil;
}

// One assignment per published tree. Observe only while opening the detail.
@interface ZonuSnapshotCounter : NSObject
@property NSUInteger count;
@end
@implementation ZonuSnapshotCounter
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)obj change:(NSDictionary *)change context:(void *)context {
    self.count++;
}
@end

static void choose(NSString *title) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        for (NSMenuItem *item in top.submenu.itemArray)
            if ([item.title hasPrefix:title]) {
                [top.submenu performActionForItemAtIndex:[top.submenu indexOfItem:item]];
                return;
            }
    require(false);
}

// Let the main loop consume the previous request and present a new frame between steps.
static void inspect(void) {
    static int step;
    static ZonuSnapshotCounter *counter;
    static ZonuSurface *main, *settings, *quick;
    static ZonuElement *row, *star, *search;
    switch (step++) {
        case 0: {
            main = surface(NO, nil);
            require(main && !main.requested && !main.elements.count);
            require(![(id)main isKindOfClass:NSView.class] && !main.ring);
            NSRect frame = [main.window convertRectToScreen:[main.input convertRect:main.input.bounds toView:nil]];
            NSPoint point = NSMakePoint(NSMidX(frame), NSMidY(frame));
            require([main.window accessibilityHitTest:point] == main && main.requested);
            break;
        }
        case 1: {
            require(main.elements.count && [main.window.accessibilityChildren containsObject:main]);
            ZonuElement *sidebar = findControl(main, NSAccessibilityListRole, @"Sidebar");
            ZonuElement *list = findControl(main, NSAccessibilityListRole, @"Inbox");
            require(sidebar && list && sidebar.accessibilitySelectedChildren.count == 1);
            NSAccessibilityCustomRotor *lists = main.accessibilityCustomRotors.firstObject;
            NSAccessibilityCustomRotorSearchParameters *p = [NSAccessibilityCustomRotorSearchParameters new];
            p.searchDirection = NSAccessibilityCustomRotorSearchDirectionNext;
            p.currentItem = [main rotor:lists resultForSearchParameters:p];
            require(p.currentItem.targetElement == sidebar);
            p.currentItem = [main rotor:lists resultForSearchParameters:p];
            require(p.currentItem.targetElement == list);
            p.searchDirection = NSAccessibilityCustomRotorSearchDirectionPrevious;
            require([main rotor:lists resultForSearchParameters:p].targetElement == sidebar);
            row = findControl(list, NSAccessibilityRowRole, @"Tick this box");
            star = findControl(row, NSAccessibilityCheckBoxRole, @"Star");
            require(row && star && ![star.accessibilityValue boolValue]);
            require([list.accessibilityVisibleChildren containsObject:row]);
            NSRect f = star.accessibilityFrame;
            NSPoint center = NSMakePoint(NSMidX(f), NSMidY(f));
            require(!NSIsEmptyRect(f) && [main accessibilityHitTest:center] == star);
            require([main.window accessibilityHitTest:center] == star);
            require([row isAccessibilitySelectorAllowed:@selector(accessibilityPerformShowMenu)]);
            require(![star isAccessibilitySelectorAllowed:@selector(accessibilityPerformShowMenu)]);
            require([star accessibilityPerformPress]);
            break;
        }
        case 2:
            require([star.accessibilityValue boolValue]);
            require(main.accessibilityFocusedUIElement == star);
            require(main.ring && main.ring.superlayer == main.input.layer);
            CGFloat width = main.ring.borderWidth;
            require(width > 0 && NSEqualRects(NSInsetRect(main.ring.frame, width, width), star.box));
            require(main.window.accessibilityFocusedUIElement == star);
            if (main.window.keyWindow) {
                require(NSApp.accessibilityApplicationFocusedUIElement == star);
                require(NSApp.accessibilityFocusedUIElement == star);
            }
            fprintf(stderr, "Checked focus in %s\n", main.window.keyWindow ? "key window and app" : "background window only");
            counter = [ZonuSnapshotCounter new];
            [main addObserver:counter forKeyPath:@"order" options:0 context:nil];
            require([row accessibilityPerformPress]);
            break;
        case 3:
            [main removeObserver:counter forKeyPath:@"order"];
            fprintf(stderr, "Snapshots while opening detail: %lu\n", (unsigned long)counter.count);
            // Allow focus and settlement updates, but not one tree per animation frame.
            require(counter.count > 0 && counter.count <= 5);
            testNoteLines(findControl(main, NSAccessibilityTextAreaRole, nil));
            search = findControl(main, NSAccessibilityTextFieldRole, @"Search");
            require([search.accessibilitySubrole isEqual:NSAccessibilitySearchFieldSubrole]);
            [search setAccessibilityFocused:YES];
            break;
        case 4:
            require(main.window.accessibilityFocusedUIElement == search && !main.ring);
            choose(@"Settings");
            break;
        case 5:
            settings = surface(NO, main.window);
            require(settings && !settings.requested);
            require(settings.window.accessibilityFocusedUIElement == settings && settings.requested);
            break;
        case 6:
            require(settings.elements.count);
            require(findControl(settings, NSAccessibilityRadioButtonRole, @"General"));
            require(findControl(settings, NSAccessibilityCheckBoxRole, nil));
            choose(@"Quick Add");
            break;
        case 7:
            quick = surface(YES, nil);
            require(quick && !quick.requested && !quick.ring);
            require([quick.window.accessibilityChildren containsObject:quick]);
            (void)quick.accessibilityChildren;
            break;
        case 8:
            require(quick.elements.count && !quick.ring);
            require(findControl(quick, NSAccessibilityTextFieldRole, nil));
            require(findControl(quick, NSAccessibilityCheckBoxRole, nil));
            fprintf(stderr, "AppKit accessibility checks passed\n");
            _Exit(0);
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 400 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ inspect(); });
}

__attribute__((constructor)) static void runProbe(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ inspect(); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 12 * NSEC_PER_SEC), dispatch_get_global_queue(0,0), ^{ require(false); });
}
