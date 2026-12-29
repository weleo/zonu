// Rounds the corners of Quick Add. The toolkit gives a panel square ones and no way to change that.
#import <AppKit/AppKit.h>

// Once. The panel is made anew each time, so this waits for it to get the keyboard, before it is seen,
// and for every change of its height, because the shadow follows the shape only when told.
void ding_round_bar(void) {
    for (NSNotificationName name in @[NSWindowDidBecomeKeyNotification, NSWindowDidResizeNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            NSWindow *bar = note.object;
            if (![bar isKindOfClass:NSPanel.class] || ![bar.title isEqualToString:@"Quick Add"]) return;
            bar.contentView.layer.cornerRadius = 5;
            bar.contentView.layer.masksToBounds = YES;
            [bar invalidateShadow];
        }];
}
