// Two things about Quick Add that the toolkit can't do: round corners, and noticing that its keys are taken.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

// Once. The panel is made anew each time, so this waits for it to get the keyboard, before it is seen,
// and for every change of its height, because the shadow follows the shape only when told.
// `title` is what its window is called.
void zonu_round_bar(const uint8_t *title, size_t length) {
    NSString *name_of_bar = [[NSString alloc] initWithBytes:title length:length encoding:NSUTF8StringEncoding];
    for (NSNotificationName name in @[NSWindowDidBecomeKeyNotification, NSWindowDidResizeNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            NSWindow *bar = note.object;
            if (![bar isKindOfClass:NSPanel.class] || ![bar.title isEqualToString:name_of_bar]) return;
            bar.contentView.layer.cornerRadius = 5;
            bar.contentView.layer.masksToBounds = YES;
            [bar invalidateShadow];
        }];
}

// Whether another app keeps this key for itself, together with `mods`: 1 for ⌘, 2 for ⇧, 4 for ⌥, 8 for ⌃.
// macOS tells only those who ask for the same, and lets all others share a key without a word.
uint32_t zonu_key_taken(uint32_t key, uint32_t mods) {
    UInt32 held = (mods & 1 ? cmdKey : 0) | (mods & 2 ? shiftKey : 0) | (mods & 4 ? optionKey : 0) | (mods & 8 ? controlKey : 0);
    EventHotKeyRef mine = NULL;
    OSStatus answer = RegisterEventHotKey(key, held, (EventHotKeyID){ 'Zonu', 0 }, GetApplicationEventTarget(),
                                          kEventHotKeyExclusive, &mine);
    if (mine) UnregisterEventHotKey(mine);
    return answer == eventHotKeyExistsErr;
}
