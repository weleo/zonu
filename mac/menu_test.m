// Tries mac/menu.m on a menu bar like the toolkit's, without a window: ./mac/menu_test.sh
#import <AppKit/AppKit.h>

void zonu_menu(const uint8_t *sheet, size_t length);
void zonu_menu_input(uint64_t, uint32_t, uint32_t, uint32_t);
static int64_t routed;
uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b) {
    if (host != 71 || kind != 11 || mods || b) return 0;
    routed = a;
    return 1;
}

void zonu_menu_state(uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
void zonu_menu_dock(const uint8_t *sheet, size_t length);
uint32_t zonu_menu_next(void);
void zonu_menu_history(const uint8_t *text, size_t length);
uint32_t zonu_menu_custom(uint64_t n);
uint32_t zonu_menu_next(void);

@interface Helper : NSObject <NSApplicationDelegate>
@end
@implementation Helper
@end

// Stands for the window: the last one macOS asks who does what has no target.
@interface Hearer : NSObject <NSApplicationDelegate>
@property int heard;
@end
@implementation Hearer
- (void)undo:(id)sender { self.heard++; }
@end

static int bad;
static void same(NSString *what, NSString *is, NSString *should) {
    if ([is isEqualToString:should]) return;
    fprintf(stderr, "failed: %s is \"%s\", not \"%s\"\n", what.UTF8String, is.UTF8String, should.UTF8String);
    bad = 1;
}

static NSMenu *add(NSString *title, NSArray<NSString *> *items) {
    NSMenuItem *top = [NSMenuItem new];
    top.submenu = [[NSMenu alloc] initWithTitle:title];
    for (NSUInteger i = 0; i < items.count; i += 2) [top.submenu addItemWithTitle:items[i] action:NSSelectorFromString(items[i + 1]) keyEquivalent:@""];
    [NSApp.mainMenu addItem:top];
    return top.submenu;
}

static NSString *titles(NSMenu *menu) {
    NSMutableArray *out = [NSMutableArray new];
    for (NSMenuItem *item in menu.itemArray) [out addObject:item.separatorItem ? @"-" : item.title];
    return [out componentsJoinedByString:@"|"];
}

static void put(NSString *sheet) {
    NSData *bytes = [sheet dataUsingEncoding:NSUTF8StringEncoding];
    zonu_menu(bytes.bytes, bytes.length);
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        for (int german = 0; german < 2; german++) {
            NSApp.mainMenu = [NSMenu new];
            NSMenu *app = add(@"Zonu", @[@"Hide Zonu", @"hide:"]);
            // Other words than today's: only what an item does counts.
            NSMenu *edit = add(@"Editing", @[@"Copy it", @"copy:", @"Select Everything", @"selectAll:"]);
            NSMenu *window = add(@"Windows", @[@"Close it", @"performClose:"]);
            NSMenu *history = add(@"History", @[@"Undo", @"undo:", @"Redo", @"redo:"]);
            if (german) put(@"=hide:\tZonu ausblenden\n=copy:\tKopieren\n=selectAll:\tAlles auswählen\n=performClose:\tSchliessen\n=closeAll:\tAlle schliessen\n"
                             ">Zonu\thide:\t0\n1\tEinstellungen\t,\t1\n>Ablage\t\t0\n2\tDrucken\tp\t1\n>Bearbeiten\tselectAll:\t1\n0\n3\tSuchen\tf\t1\n0\tMarkdown\t\t0\n4\tFett\tb\t33\n"
                             ">Fenster\tperformClose:\t1\n5\tHauptfenster\t0\t1\n>Hilfe\t\t0\n6\tZonu im Web\t\t1\n");
            else put(@">Zonu\thide:\t0\n1\tSettings\t,\t1\n>File\t\t0\n2\tPrint\tp\t1\n>Edit\tselectAll:\t1\n0\n3\tFind\tf\t1\n0\tMarkdown\t\t0\n4\tBold\tb\t33\n"
                      ">Window\tperformClose:\t1\n5\tMain Window\t0\t1\n>Help\t\t0\n6\tZonu Website\t\t1\n");
            NSMutableArray *bar = [NSMutableArray new];
            for (NSMenuItem *top in NSApp.mainMenu.itemArray) [bar addObject:top.submenu.title];
            same(@"the menu bar", [bar componentsJoinedByString:@"|"], german ? @"Zonu|Ablage|Bearbeiten|Fenster|Hilfe|History" : @"Zonu|File|Edit|Window|Help|History");
            same(@"the app menu", titles(app), german ? @"Einstellungen|Zonu ausblenden" : @"Settings|Hide Zonu");
            same(@"the Edit menu", titles(edit), german ? @"Kopieren|Alles auswählen|-|Suchen|Markdown" : @"Copy it|Select Everything|-|Find|Markdown");
            NSMenu *marks = edit.itemArray.lastObject.submenu;
            same(@"Edit → Markdown", titles(marks), german ? @"Fett" : @"Bold");
            if (marks.itemArray.firstObject.keyEquivalentModifierMask != NSEventModifierFlagCommand) same(@"its key", @"?", @"⌘B");
            NSMenuItem *find = edit.itemArray[3];
            put(@"0\tMarkdown\t\t0\n4\tBold\ti\t33\n");
            same(@"changed nested shortcut", marks.itemArray.firstObject.keyEquivalent, @"i");
            put(@"3\tFind\tj\t5\n");
            same(@"changed shortcut", find.keyEquivalent, @"j");
            if (zonu_menu_custom(3) || find.keyEquivalentModifierMask != (NSEventModifierFlagCommand | NSEventModifierFlagOption)) bad = 1;
            put(@"3\tFind\t\t1\n");
            same(@"removed shortcut", find.keyEquivalent, @"");
            // The second word must not alias the first.
            NSUInteger original = find.tag;
            find.tag = 67;
            zonu_menu_state(0, 8, 0, 0, 8, 0);
            [edit update];
            if (!find.enabled || find.state != NSControlStateValueOn) bad = 1;
            zonu_menu_state(8, 0, 0, 8, 0, 0);
            [edit update];
            if (find.enabled || find.state != NSControlStateValueOff) bad = 1;
            find.tag = original;
            // Find reaches the input queue once, ahead of any text the user enters in the same turn.
            zonu_menu_input(71, 11, 3, 6);
            routed = 0;
            [edit update];
            [edit performActionForItemAtIndex:3];
            if (routed != 3 || zonu_menu_next()) bad = 1;
            zonu_menu_input(0, 11, 3, 6);
            // A disabled note command must not swallow the to-do's shortcut, or vice versa.
            put(@"4\tComplete Task\tk\t97\n5\tComplete\tk\t1\n");
            NSEvent *k = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:NSEventModifierFlagCommand
                timestamp:0 windowNumber:0 context:nil characters:@"k" charactersIgnoringModifiers:@"k" isARepeat:NO keyCode:40];
            for (int tag = 5; tag >= 4; tag--) {
                zonu_menu_state(1ULL << tag, 0, 0, 0, 0, 0);
                if (![NSApp.mainMenu performKeyEquivalent:k] || zonu_menu_next() != tag || zonu_menu_next()) bad = 1;
            }
            // Complete and Cancel both share a key with the note, at the same time.
            put(@"3\tFind\tk\t5\n4\tComplete Task\tk\t97\n5\tComplete\tk\t1\n1\tCancel Task\tk\t69\n");
            NSEvent *c = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:NSEventModifierFlagCommand | NSEventModifierFlagOption
                timestamp:0 windowNumber:0 context:nil characters:@"k" charactersIgnoringModifiers:@"k" isARepeat:NO keyCode:40];
            for (int note = 0; note < 2; note++) {
                zonu_menu_state(note ? 1 << 1 | 1 << 4 : 1 << 3 | 1 << 5, 0, 0, 0, 0, 0);
                if (![NSApp.mainMenu performKeyEquivalent:k] || zonu_menu_next() != (note ? 4 : 5)) bad = 1;
                if (![NSApp.mainMenu performKeyEquivalent:c] || zonu_menu_next() != (note ? 1 : 3) || zonu_menu_next()) bad = 1;
            }
            // The toolkit's Undo and Redo are grey as long as there is nothing. The window hears ⌘Z all the same.
            history.itemArray[0].keyEquivalent = @"z";
            for (int has = 0; has < 4; has++) {
                zonu_menu_state(0, 0, (uint64_t)(has & 1) << 62 | (uint64_t)(has >> 1) << 61, 0, 0, 0);
                [history update];
                same(@"Undo and Redo", ([NSString stringWithFormat:@"%d %d", history.itemArray[0].enabled, history.itemArray[1].enabled]),
                     ([NSString stringWithFormat:@"%d %d", has & 1, has >> 1]));
            }
            zonu_menu_history((const uint8_t *)"Undo Star\nRedo", 14);
            [history update];
            same(@"what they are called", titles(history), @"Undo Star|Redo");
            zonu_menu_history((const uint8_t *)"Undo\nRedo Star", 14);
            [history update];
            same(@"what they are called later", titles(history), @"Undo|Redo Star");
            zonu_menu_state(0, 0, 0, 0, 0, 0);
            Hearer *hearer = [Hearer new];
            NSApp.delegate = hearer;
            [NSApp postEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:NSEventModifierFlagCommand timestamp:0
                windowNumber:0 context:nil characters:@"z" charactersIgnoringModifiers:@"z" isARepeat:NO keyCode:6] atStart:YES];
            NSEvent *z = [NSApp nextEventMatchingMask:NSEventMaskKeyDown untilDate:nil inMode:NSDefaultRunLoopMode dequeue:YES];
            [NSApp.mainMenu performKeyEquivalent:z];
            same(@"how often ⌘Z arrived", @(hearer.heard).stringValue, @"1");
            NSApp.delegate = nil;
            [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0
                context:nil subtype:0 data1:0 data2:0] atStart:YES];
            [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:nil inMode:NSDefaultRunLoopMode dequeue:YES];
            // macOS adds this one when it likes.
            [window insertItemWithTitle:german ? @"Alle schließen" : @"Close All" action:NSSelectorFromString(@"closeAll:") keyEquivalent:@"" atIndex:1];
            same(@"the Window menu", titles(window), german ? @"Schliessen|Alle schliessen|Hauptfenster" : @"Close it|Close All|Main Window");
        }
        // The Dock menu brings the window up first, except for what doesn't need it.
        Helper *helper = [Helper new];
        NSApp.delegate = helper;
        const char *rows = "3\tQuick\t0\n\n5\tToday\t1";
        zonu_menu_dock((const uint8_t *)rows, strlen(rows));
        NSMenu *dock = [helper applicationDockMenu:NSApp];
        same(@"the Dock menu", titles(dock), @"Quick|-|Today");
        zonu_menu_state(1 << 3 | 1 << 5, 0, 0, 0, 0, 0);
        [dock update];
        [dock performActionForItemAtIndex:0];
        [dock performActionForItemAtIndex:2];
        uint32_t first = zonu_menu_next(), second = zonu_menu_next(), third = zonu_menu_next();
        same(@"what was chosen in it", ([NSString stringWithFormat:@"%u %u %u %u", first, second, third, zonu_menu_next()]), @"3 191 5 0");
        if (!bad) puts("ok: mac/menu.m");
        return bad;
    }
}
