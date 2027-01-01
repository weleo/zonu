// AppKit smoke test. Compiled only in the scratch copy made by tools/access.sh.
// Calls our own process's NSAccessibility methods, never another application's.
#define require(x) do { if (!(x)) { fprintf(stderr, "Failed at %d: %s\n", __LINE__, #x); _Exit(1); } } while (0)

#include <sys/stat.h>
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

// The toolkit captures its own Metal output, without Core Animation sublayers.
// Composite the real border in the scratch process, even when its window isn't key.
extern uint64_t blood_ui_screenshot(uint64_t host, const uint8_t *path, uint64_t length);

static void captureRing(ZonuSurface *s) {
    if (!getenv("ZONU_RING_SHOT")) return;
    const uint8_t path[] = "focus.png";
    require(blood_ui_screenshot(((ZonuInput *)s.input).shellHandle, path, sizeof(path) - 1));
    NSBitmapImageRep *screen = [NSBitmapImageRep imageRepWithData:[NSData dataWithContentsOfFile:@"focus.png"]];
    require(screen);
    NSBitmapImageRep *image = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
        pixelsWide:screen.pixelsWide pixelsHigh:screen.pixelsHigh bitsPerSample:8 samplesPerPixel:4
        hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    NSGraphicsContext *graphics = [NSGraphicsContext graphicsContextWithBitmapImageRep:image];
    CGContextRef ctx = graphics.CGContext;
    require(ctx);
    CGContextDrawImage(ctx, CGRectMake(0, 0, image.pixelsWide, image.pixelsHigh), screen.CGImage);
    CGContextTranslateCTM(ctx, 0, image.pixelsHigh);
    CGContextScaleCTM(ctx, image.pixelsWide / NSWidth(s.input.bounds), -image.pixelsHigh / NSHeight(s.input.bounds));
    CGContextTranslateCTM(ctx, NSMinX(s.ring.frame), NSMinY(s.ring.frame));
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    BOOL hidden = s.ring.hidden;
    s.ring.hidden = NO;
    [s.ring renderInContext:ctx];
    s.ring.hidden = hidden;
    [CATransaction commit];
    NSData *png = [image representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    require([png writeToFile:@"focus.png" atomically:YES]);
}

static void checkRing(ZonuSurface *s, NSRect box) {
    CALayer *ring = s.ring, *edge = ring.sublayers.firstObject;
    require(ring && ring.superlayer == s.input.layer && edge);
    CGFloat width = ring.borderWidth + edge.borderWidth;
    require(ring.borderWidth > 0 && edge.borderWidth > 0);
    require(NSEqualRects(NSInsetRect(ring.frame, width, width), box));
    require(NSEqualRects(NSInsetRect(ring.bounds, ring.borderWidth, ring.borderWidth), edge.frame));

    // Exercise both directions without moving focus or changing the Mac's settings.
    NSAppearance *original = s.window.appearance;
    for (NSAppearanceName name in @[NSAppearanceNameDarkAqua, NSAppearanceNameAqua,
            NSAppearanceNameAccessibilityHighContrastDarkAqua, NSAppearanceNameAccessibilityHighContrastAqua]) {
        NSAppearance *appearance = [NSAppearance appearanceNamed:name];
        s.window.appearance = appearance;
        [s.input displayIfNeeded];
        [appearance performAsCurrentDrawingAppearance:^{
            NSColor *expected = [NSColor.keyboardFocusIndicatorColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
            require(CGColorEqualToColor(ring.borderColor, [expected colorWithAlphaComponent:1].CGColor));
        }];
        NSColor *line = [[NSColor colorWithCGColor:edge.borderColor] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        CGFloat a = luminance([NSColor colorWithCGColor:ring.borderColor]) + 0.05;
        CGFloat b = luminance(line) + 0.05;
        require(line.alphaComponent == 1 && MAX(a, b) / MIN(a, b) >= 4.5);

        // An accent change can arrive without an appearance or geometry change.
        ring.borderColor = nil;
        [NSNotificationCenter.defaultCenter postNotificationName:NSSystemColorsDidChangeNotification object:nil];
        require(ring.borderColor && s.ring == ring);
    }
    s.window.appearance = original;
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

extern uint32_t zonu_language(void);
extern uint64_t zonu_restore(const uint8_t *bytes, size_t length);

// Run the real picker with a synthetic choice. No book is read or replaced.
static void checkRestoreAlert(ZonuElement *star, ZonuElement *row) {
    const uint8_t choices[] = "Restore test\nScratch copy\nRestore\nCancel\n1\n1\nBackup\nOne to-do";
    // Accepted before the alert, but its turn comes while it is up.
    require([star accessibilityPerformPress]);
    [NSRunLoop.mainRunLoop performInModes:@[NSModalPanelRunLoopMode] block:^{
        require(NSApp.modalWindow && NSApp.modalWindow != star.surface.window);
        uint8_t action;
        require(!zonu_ax_action(((ZonuInput *)star.surface.input).shellHandle, &action));
        require(![star accessibilityPerformPress]);
        require(![row accessibilityPerformShowMenu]);
        [star setAccessibilityFocused:YES];
        [NSApp stopModalWithCode:NSAlertFirstButtonReturn];
    }];
    require(zonu_restore(choices, sizeof(choices) - 1) == 1);
    require(!star.surface.queue.count && !star.surface.actions.count);
}

// Calls back with the alert once it is up, then answers it.
static void answer(NSModalResponse button, void (^seen)(void)) {
    [NSRunLoop.mainRunLoop performInModes:@[NSModalPanelRunLoopMode] block:^{
        require(NSApp.modalWindow);
        if (seen) seen();
        [NSApp stopModalWithCode:button];
    }];
}

static NSData *savedBook(void) {
    return [NSData dataWithContentsOfFile:[@(getenv("ZONU_HOME")) stringByAppendingPathComponent:@"zonu.json"]];
}

// Let the main loop consume the previous request and present a new frame between steps.
static void inspect(void) {
    static int step;
    static ZonuSnapshotCounter *counter;
    static ZonuSurface *main, *settings, *quick;
    static __weak NSWindow *closed;
    static NSPoint origin;
    static ZonuElement *row, *star, *search, *slider;
    static NSData *saved;
    static BOOL starred;
    BOOL de = zonu_language() == 1;
    NSString *prefs = de ? @"Einstellungen" : @"Settings";
    NSString *about = de ? @"Info" : @"About";
    // A new book opens in the introduction.
    NSString *first = de ? @"Zonu kennenlernen" : @"Meet Zonu";
    switch (step++) {
        case 0: {
            const char *mode = getenv("ZONU_RING_SHOT");
            if (mode) NSApp.appearance = [NSAppearance appearanceNamed:strcmp(mode, "dark") == 0 ?
                NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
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
            ZonuElement *sidebar = findControl(main, NSAccessibilityListRole, de ? @"Seitenleiste" : @"Sidebar");
            ZonuElement *list = findControl(main, NSAccessibilityListRole, first);
            require(sidebar && list && sidebar.accessibilitySelectedChildren.count == 1);
            require(main.accessibilityWindow == main.window && list.accessibilityWindow == main.window);
            NSAccessibilityCustomRotor *lists = main.accessibilityCustomRotors.firstObject;
            NSAccessibilityCustomRotorSearchParameters *p = [NSAccessibilityCustomRotorSearchParameters new];
            p.searchDirection = NSAccessibilityCustomRotorSearchDirectionNext;
            p.currentItem = [main rotor:lists resultForSearchParameters:p];
            require(p.currentItem.targetElement == sidebar);
            p.currentItem = [main rotor:lists resultForSearchParameters:p];
            require(p.currentItem.targetElement == list);
            p.searchDirection = NSAccessibilityCustomRotorSearchDirectionPrevious;
            require([main rotor:lists resultForSearchParameters:p].targetElement == sidebar);
            row = findControl(list, NSAccessibilityRowRole, de ? @"Hak das hier ab" : @"Tick this box");
            star = findControl(row, NSAccessibilityCheckBoxRole, de ? @"Stern" : @"Star");
            require(row && star && ![star.accessibilityValue boolValue]);
            require([list.accessibilityVisibleChildren containsObject:row]);
            NSRect f = star.accessibilityFrame;
            NSPoint center = NSMakePoint(NSMidX(f), NSMidY(f));
            require(!NSIsEmptyRect(f) && [main accessibilityHitTest:center] == star);
            require([main.window accessibilityHitTest:center] == star);
            require([row isAccessibilitySelectorAllowed:@selector(accessibilityPerformShowMenu)]);
            require(![star isAccessibilitySelectorAllowed:@selector(accessibilityPerformShowMenu)]);
            checkRestoreAlert(star, row);
            require([star accessibilityPerformPress]);
            break;
        }
        case 2:
            require([star.accessibilityValue boolValue]);
            require(main.accessibilityFocusedUIElement == star);
            captureRing(main);
            checkRing(main, star.box);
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
            require([findControl(main, NSAccessibilityButtonRole, de ? @"Suchen" : @"Search") accessibilityPerformPress]);
            break;
        case 4:
            search = findControl(main, NSAccessibilityTextFieldRole, nil);
            require([search.accessibilitySubrole isEqual:NSAccessibilitySearchFieldSubrole]);
            require(main.window.accessibilityFocusedUIElement == search && !main.ring);
            require(![star accessibilityPerformPress]);
            require(!star.accessibilityWindow && !star.accessibilityLabel && !star.accessibilityValue);
            [main.input insertText:first replacementRange:NSMakeRange(NSNotFound, 0)];
            break;
        case 5: {
            ZonuElement *results = findControl(main, NSAccessibilityListRole, nil);
            ZonuElement *found = findControl(results, NSAccessibilityRowRole, first);
            require(found && [results.accessibilitySelectedChildren isEqual:@[found]]);
            require(main.window.accessibilityFocusedUIElement == search && [found accessibilityPerformPress]);
            break;
        }
        case 6:
            star = findControl(findControl(main, NSAccessibilityListRole, first),
                               NSAccessibilityCheckBoxRole, de ? @"Stern" : @"Star");
            // After a restore neither a waiting action nor an element someone kept reaches the new to-dos.
            require([star accessibilityPerformPress]);
            zonu_ax_forget();
            require(!main.queue.count && !main.actions.count && !main.elements.count);
            require(![star accessibilityPerformPress]);
            // Only a new frame publishes the elements again, and behind another app's dialog nothing else asks for one.
            [main.window setContentSize:NSMakeSize(NSWidth(main.input.bounds), NSHeight(main.input.bounds) - 10)];
            choose(prefs);
            break;
        case 7:
            settings = surface(NO, main.window);
            require(settings && !settings.requested);
            require(settings.window.accessibilityFocusedUIElement == settings && settings.requested);
            break;
        case 8:
            require(settings.elements.count);
            require(main.elements.count && !star.surface && ![main.order containsObject:star]);
            require(findControl(settings, NSAccessibilityRadioButtonRole, de ? @"Allgemein" : @"General"));
            require(findControl(settings, NSAccessibilityCheckBoxRole, nil));
            origin = settings.window.frame.origin;
            origin.x += 12;
            [settings.window setFrameOrigin:origin];
            require([findControl(settings, NSAccessibilityRadioButtonRole, de ? @"Darstellung" : @"Appearance") accessibilityPerformPress]);
            break;
        case 9:
            slider = findControl(settings, NSAccessibilitySliderRole, de ? @"Textgr" : @"Text size");
            require(slider && [slider.accessibilityValue isEqual:@100] && slider.accessibilityValueDescription.length);
            require([slider.accessibilityMinValue isEqual:@80] && [slider.accessibilityMaxValue isEqual:@145]);
            require(slider.accessibilityWindow == settings.window && slider.accessibilityTopLevelUIElement == settings.window);
            require(![slider accessibilityPerformPress] && [slider accessibilityPerformIncrement]);
            break;
        case 10:
            require([slider.accessibilityValue isEqual:@105] && settings.focused == slider);
            require([slider accessibilityPerformDecrement]);
            break;
        case 11:
            require([slider.accessibilityValue isEqual:@100]);
            require([findControl(settings, NSAccessibilityRadioButtonRole, about) accessibilityPerformPress]);
            break;
        case 12:
            require([settings.window.title isEqual:about]);
            require(![slider accessibilityPerformIncrement]);
            closed = settings.window;
            [closed performClose:nil];
            settings = nil;
            break;
        case 13:
            // A hidden window or a retained NSApp.windows snapshot would keep the layer alive.
            require(!closed);
            choose(prefs);
            break;
        case 14:
            settings = surface(NO, main.window);
            require(settings && NSEqualPoints(settings.window.frame.origin, origin));
            require([settings.window.title isEqual:about]);
            require(settings.window.accessibilityFocusedUIElement == settings && settings.requested);
            break;
        case 15:
            require(findControl(settings, NSAccessibilityRadioButtonRole, about).accessibilitySelected);
            choose(de ? @"Schnelleingabe" : @"Quick Add");
            break;
        case 16: {
            quick = surface(YES, nil);
            require(quick && !quick.ring);
            // A panel becoming key can receive a focus query before this turn.
            // Check cold enumeration separately if the live group is already awake.
            ZonuSurface *cold = quick.requested ? [ZonuSurface new] : quick;
            require(!cold.requested && !cold.accessibilityChildren.count && cold.requested);
            require([quick.window.accessibilityChildren containsObject:quick]);
            break;
        }
        case 17:
            require(quick.elements.count && !quick.ring);
            require(findControl(quick, NSAccessibilityTextFieldRole, nil));
            require(findControl(quick, NSAccessibilityCheckBoxRole, nil));
            closed = quick.window;
            choose(de ? @"Schnelleingabe" : @"Quick Add");
            quick = nil;
            break;
        case 18:
            // Keeping the panel hidden would leave the app polling after Quick Add.
            require(!closed);
            fprintf(stderr, "AppKit accessibility checks passed\n");
            // Now nothing can be saved, and something changes.
            saved = savedBook();
            require(saved && !chmod(getenv("ZONU_HOME"), 0500));
            star = findControl(findControl(main, NSAccessibilityListRole, first),
                               NSAccessibilityCheckBoxRole, de ? @"Stern" : @"Star");
            starred = [star.accessibilityValue boolValue];
            require([star accessibilityPerformPress]);
            break;
        case 19: {
            __block BOOL asked = NO;
            answer(NSAlertFirstButtonReturn, ^{ asked = YES; });
            [NSApp terminate:nil];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ require(asked); });
            break;
        }
        case 20:
            // Cancel kept the app, the change and the old file. Once saving works, quitting saves without asking.
            require(!NSApp.modalWindow && main.window.visible);
            require([star.accessibilityValue boolValue] != starred && [savedBook() isEqual:saved]);
            require(!chmod(getenv("ZONU_HOME"), 0700));
            atexit_b(^{
                require(![savedBook() isEqual:saved]);
                fprintf(stderr, "Quit checks passed\n");
            });
            [NSApp terminate:nil];
            return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 400 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ inspect(); });
}

__attribute__((constructor)) static void runProbe(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ inspect(); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 16 * NSEC_PER_SEC), dispatch_get_global_queue(0,0), ^{ require(false); });
}
