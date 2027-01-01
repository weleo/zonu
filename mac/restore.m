// AppKit supplies the modal alert and keyboard-accessible picker the toolkit lacks.
// Blood sends the title, detail, buttons and choices, one per line. With one button it
// only tells, with two the second goes ahead at a risk. After those comes the number of
// pickers, and for each the number of choices, what it is about, and the choices.
#import <AppKit/AppKit.h>

uint64_t zonu_restore(const uint8_t *bytes, size_t length) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
        // By character: as strings, a line break and an accent behind it are one.
        NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\n"]];
        NSAlert *alert = [NSAlert new];
        alert.messageText = lines[0];
        alert.informativeText = lines[1];
        [alert addButtonWithTitle:lines[2]];
        if (lines.count == 3) { [alert runModal]; return 0; }
        if (lines.count == 4) {
            // Escape takes the first one. Only a click takes the second.
            alert.buttons.firstObject.keyEquivalent = @"\e";
            [alert addButtonWithTitle:lines[3]].hasDestructiveAction = YES;
            return [alert runModal] == NSAlertSecondButtonReturn ? 2 : 0;
        }

        [alert addButtonWithTitle:lines[3]].keyEquivalent = @"\e";
        NSMutableArray<NSPopUpButton *> *pickers = [NSMutableArray new];
        NSMutableArray<NSArray<NSView *> *> *rows = [NSMutableArray new];
        NSUInteger at = 5;
        for (NSInteger n = lines[4].integerValue; n > 0; n--) {
            NSUInteger count = at < lines.count ? lines[at].integerValue : 0;
            if (!count || at + 2 + count > lines.count) return 0;
            NSPopUpButton *picker = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
            NSString *about = lines[at + 1];
            picker.accessibilityLabel = about.length ? about : lines[0];
            // Identical labels (two restores in one minute) must keep separate indexes.
            for (NSUInteger i = 0; i < count; i++)
                [picker.menu addItemWithTitle:lines[at + 2 + i] action:nil keyEquivalent:@""];
            [picker selectItemAtIndex:0];
            [picker sizeToFit];
            // The name of a list can be as long as it likes, the dialog can't.
            if (picker.frame.size.width > 260) [picker setFrameSize:NSMakeSize(260, picker.frame.size.height)];
            [pickers addObject:picker];
            [rows addObject:@[[NSTextField labelWithString:about], picker]];
            at += 2 + count;
        }
        if (pickers.count == 1) alert.accessoryView = pickers[0];
        if (pickers.count > 1) {
            NSGridView *grid = [NSGridView gridViewWithViews:rows];
            [grid columnAtIndex:0].xPlacement = NSGridCellPlacementTrailing;
            grid.rowAlignment = NSGridRowAlignmentFirstBaseline;
            for (NSPopUpButton *picker in pickers) [picker.widthAnchor constraintLessThanOrEqualToConstant:260].active = YES;
            [grid setFrameSize:grid.fittingSize];
            alert.accessoryView = grid;
        }
        if ([alert runModal] != NSAlertFirstButtonReturn) return 0;
        uint64_t chosen = 1, step = 1;
        for (NSPopUpButton *picker in pickers) {
            chosen += step * picker.indexOfSelectedItem;
            step *= 1000;
        }
        return chosen;
    }
}
