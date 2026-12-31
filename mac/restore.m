// AppKit supplies the modal alert and keyboard-accessible picker the toolkit lacks.
// Blood sends the title, detail, buttons and choices, one per line. With one button it
// only tells, with two and no choices the second goes ahead at a risk.
#import <AppKit/AppKit.h>

uint64_t zonu_restore(const uint8_t *bytes, size_t length) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
        NSArray<NSString *> *lines = [text componentsSeparatedByString:@"\n"];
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
        NSPopUpButton *picker = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
        picker.accessibilityLabel = lines[0];
        // Identical labels (two restores in one minute) must keep separate indexes.
        for (NSUInteger i = 4; i < lines.count; i++)
            [picker.menu addItemWithTitle:lines[i] action:nil keyEquivalent:@""];
        [picker selectItemAtIndex:0];
        [picker sizeToFit];
        alert.accessoryView = picker;
        return [alert runModal] == NSAlertFirstButtonReturn ? picker.indexOfSelectedItem + 1 : 0;
    }
}
