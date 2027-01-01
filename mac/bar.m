// The corners of Quick Add and the parts of keyboard shortcuts that need the Mac.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

void zonu_wake(void);

// The upper edge of Quick Add, above its buttons, moves it.
static const CGFloat strip = 10;
static BOOL moved;
static NSRect bar_at, bar_screen;

// Follows the pointer until the button comes up, and never leaves the part of the screen that windows may use.
static void drag_bar(NSWindow *bar) {
    NSPoint from = NSEvent.mouseLocation, origin = bar.frame.origin;
    while (YES) {
        NSEvent *e = [NSApp nextEventMatchingMask:NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp untilDate:NSDate.distantFuture
                                           inMode:NSEventTrackingRunLoopMode dequeue:YES];
        if (!e || e.type == NSEventTypeLeftMouseUp) break;
        NSPoint at = NSEvent.mouseLocation;
        NSRect room = (bar.screen ?: NSScreen.mainScreen).visibleFrame;
        for (NSScreen *s in NSScreen.screens) if (NSPointInRect(at, s.frame)) room = s.visibleFrame;
        NSSize size = bar.frame.size;
        CGFloat x = round(MAX(NSMinX(room), MIN(origin.x + at.x - from.x, NSMaxX(room) - size.width)));
        CGFloat y = round(MIN(NSMaxY(room) - size.height, MAX(origin.y + at.y - from.y, NSMinY(room))));
        [bar setFrameOrigin:NSMakePoint(x, y)];
        bar_at = bar.frame, bar_screen = room, moved = YES;
    }
    if (moved) zonu_wake();
}

// Round the panel when it gets the keyboard and refresh its shadow whenever it changes size.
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
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown handler:^NSEvent *(NSEvent *e) {
        if (![e.window isKindOfClass:NSPanel.class] || ![e.window.title isEqualToString:name_of_bar]) return e;
        if (NSHeight(e.window.frame) - e.locationInWindow.y > strip) return e;
        drag_bar(e.window);
        return nil;
    }];
}

// Whether it was dragged since the last call: its left and upper edge, and the part of the screen it is on now.
uint32_t zonu_bar_moved(float *x, float *top, float *low, float *tall) {
    if (!moved) return 0;
    moved = NO;
    *x = NSMinX(bar_at), *top = NSMaxY(bar_at), *low = NSMinY(bar_screen), *tall = NSHeight(bar_screen);
    return 1;
}

// 2 for a macOS shortcut, 1 for another app, 0 if free. Modifier bits: 1 for ⌘, 2 for ⇧, 4 for ⌥, 8 for ⌃.
// macOS tells only those who ask for the same, and lets all others share a key without a word.
uint32_t zonu_key_taken(uint32_t key, uint32_t mods) {
    UInt32 held = (mods & 1 ? cmdKey : 0) | (mods & 2 ? shiftKey : 0) | (mods & 4 ? optionKey : 0) | (mods & 8 ? controlKey : 0);
    // An enabled system shortcut must stay with macOS, even when Carbon would let us share it.
    CFArrayRef system = NULL;
    if (CopySymbolicHotKeys(&system) != noErr || !system) return 2;
    for (NSDictionary *entry in CFBridgingRelease(system)) {
        if (![entry[(__bridge NSString *)kHISymbolicHotKeyEnabled] boolValue]) continue;
        UInt32 flags = [entry[(__bridge NSString *)kHISymbolicHotKeyModifiers] unsignedIntValue];
        if ((flags & ~kEventKeyModifierFnMask) == held && [entry[(__bridge NSString *)kHISymbolicHotKeyCode] unsignedIntValue] == key) return 2;
    }
    EventHotKeyRef mine = NULL;
    OSStatus answer = RegisterEventHotKey(key, held, (EventHotKeyID){ 'Zonu', 0 }, GetApplicationEventTarget(),
                                          kEventHotKeyExclusive, &mine);
    if (mine) UnregisterEventHotKey(mine);
    return answer == eventHotKeyExistsErr;
}

// Carbon registers a position. Keep the same character as the window when the keyboard changes.
uint32_t zonu_keys_layout_changed(void) {
    static BOOL listening, changed;
    if (!listening) {
        listening = YES;
        [NSDistributedNotificationCenter.defaultCenter addObserverForName:(__bridge NSString *)kTISNotifySelectedKeyboardInputSourceChanged
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *) {
                changed = YES;
                zonu_wake();
            }];
    }
    BOOL result = changed;
    changed = NO;
    return result;
}

static const unichar named[128] = {
    [kVK_Escape] = 27, [kVK_Delete] = '\b', [kVK_Return] = '\r', [kVK_Space] = ' ',
    [kVK_UpArrow] = 0x2191, [kVK_DownArrow] = 0x2193, [kVK_LeftArrow] = 0x2190, [kVK_RightArrow] = 0x2192,
    [kVK_F1] = NSF1FunctionKey, [kVK_F2] = NSF2FunctionKey, [kVK_F3] = NSF3FunctionKey,
    [kVK_F4] = NSF4FunctionKey, [kVK_F5] = NSF5FunctionKey, [kVK_F6] = NSF6FunctionKey,
    [kVK_F7] = NSF7FunctionKey, [kVK_F8] = NSF8FunctionKey, [kVK_F9] = NSF9FunctionKey,
    [kVK_F10] = NSF10FunctionKey, [kVK_F11] = NSF11FunctionKey, [kVK_F12] = NSF12FunctionKey
};

// Blood binds individual characters. Ask the active layout which ones a key can type
// without Command, Control or Option, including Shift and Caps Lock.
uint64_t zonu_keys_letters(uint32_t *out, size_t capacity) {
    TISInputSourceRef source = TISCopyCurrentKeyboardLayoutInputSource();
    if (!source) return 0;
    CFDataRef data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData);
    const UCKeyboardLayout *layout = data ? (const void *)CFDataGetBytePtr(data) : NULL;
    UInt32 type = LMGetKbdType();
    size_t n = 0;
    const UInt32 mods[] = {0, shiftKey, alphaLock, shiftKey | alphaLock};
    if (layout) for (unsigned i = 0; i < 128; i++) {
        if (named[i]) continue;
        for (unsigned m = 0; m < 4 && n < capacity; m++) {
            UInt32 state = 0;
            UniCharCount count = 0;
            UniChar text[8];
            if (UCKeyTranslate(layout, i, kUCKeyActionDown, mods[m] >> 8, type, 0,
                               &state, 8, &count, text) != noErr || !count || state) continue;
            if (CFStringIsSurrogateHighCharacter(text[0])) {
                if (count > 1 && CFStringIsSurrogateLowCharacter(text[1]))
                    out[n++] = CFStringGetLongCharacterForSurrogatePair(text[0], text[1]);
            } else if (!CFStringIsSurrogateLowCharacter(text[0])) out[n++] = text[0];
        }
    }
    CFRelease(source);
    return n;
}

// The character a key types on the keyboard in use without any other, in lower case. 0 for none, and for an accent
// that waits for a letter.
uint32_t zonu_keys_typed(uint32_t code) {
    TISInputSourceRef source = TISCopyCurrentKeyboardLayoutInputSource();
    if (!source) return 0;
    CFDataRef data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData);
    UInt32 state = 0;
    UniCharCount count = 0;
    UniChar text[4];
    BOOL one = data && code < 128 && UCKeyTranslate((const void *)CFDataGetBytePtr(data), code, kUCKeyActionDown, 0, LMGetKbdType(), 0,
                                                    &state, 4, &count, text) == noErr && count == 1 && !state && text[0] > 32 && text[0] != 127;
    CFRelease(source);
    return one ? text[0] : 0;
}

// Whether the keyboard in use types Latin letters.
uint32_t zonu_keys_latin(void) {
    TISInputSourceRef source = TISCopyCurrentKeyboardLayoutInputSource();
    CFBooleanRef latin = source ? TISGetInputSourceProperty(source, kTISPropertyInputSourceIsASCIICapable) : NULL;
    BOOL result = !latin || CFBooleanGetValue(latin);
    if (source) CFRelease(source);
    return result;
}

static uint32_t codeIn(TISInputSourceRef source, uint32_t ch) {
    if (!source) return UINT32_MAX;
    CFDataRef data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData);
    const UCKeyboardLayout *layout = data ? (const void *)CFDataGetBytePtr(data) : NULL;
    uint32_t result = UINT32_MAX;
    UInt32 type = LMGetKbdType();
    if (layout) for (unsigned i = 0; i < 128; i++) {
        UInt32 state = 0;
        UniCharCount count = 0;
        UniChar text[4];
        if (UCKeyTranslate(layout, i, kUCKeyActionDown, 0, type, kUCKeyTranslateNoDeadKeysMask,
                           &state, 4, &count, text) == noErr && count == 1 && text[0] == ch) {
            result = i;
            break;
        }
    }
    CFRelease(source);
    return result;
}

// Where K is on a Russian keyboard, the Latin one that macOS keeps beside it knows.
uint32_t zonu_keys_code(uint32_t ch) {
    for (unsigned i = 0; i < 128; i++) if (named[i] == ch) return i;
    uint32_t code = codeIn(TISCopyCurrentKeyboardLayoutInputSource(), ch);
    return code != UINT32_MAX ? code : codeIn(TISCopyCurrentASCIICapableKeyboardLayoutInputSource(), ch);
}

// While Blood's view has focus it dispatches keys straight to the menus. A temporary first
// responder beside it lets AppKit see the next key first. It takes no space or mouse events.
@interface ZonuRecorder : NSView
@end
@implementation ZonuRecorder
- (BOOL)acceptsFirstResponder { return YES; }
@end

static ZonuRecorder *recorder;
static __weak NSResponder *previous;
static uint32_t recorded;
static uint64_t modifiers;

void zonu_keys_record(uint32_t on) {
    static id monitor;
    if (!on) {
        if (monitor) [NSEvent removeMonitor:monitor];
        monitor = nil;
        if (recorder && recorder.window.firstResponder == recorder) [recorder.window makeFirstResponder:previous];
        [recorder removeFromSuperview];
        recorder = nil;
        recorded = 0;
        return;
    }
    if (monitor) return;
    NSWindow *window = NSApp.keyWindow;
    // Only Settings has a toolbar and no minimise button (mac/title.m).
    if (!window.toolbar || (window.styleMask & NSWindowStyleMaskMiniaturizable)) {
        recorded = 27;
        return;
    }
    previous = window.firstResponder;
    recorder = [ZonuRecorder new];
    [window.contentView addSubview:recorder];
    [window makeFirstResponder:recorder];
    monitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *e) {
        if (!recorder.window.keyWindow || e.window != recorder.window || e.window.firstResponder != recorder) return e;
        if (recorded || e.isARepeat) return nil;
        NSEventModifierFlags flags = e.modifierFlags;
        modifiers = (flags & NSEventModifierFlagCommand ? 1 : 0) | (flags & NSEventModifierFlagShift ? 2 : 0)
                  | (flags & NSEventModifierFlagOption ? 4 : 0) | (flags & NSEventModifierFlagControl ? 8 : 0);
        recorded = e.keyCode < 128 ? named[e.keyCode] : 0;
        if (!recorded) {
            NSString *base = [e charactersByApplyingModifiers:0].lowercaseString;
            unichar c = base.length == 1 ? [base characterAtIndex:0] : 0;
            recorded = c >= 32 && c < 0xf700 && !CFStringIsSurrogateHighCharacter(c) && !CFStringIsSurrogateLowCharacter(c) ? c : 27;
            // An accent that waits for a letter: say so, instead of giving up without a word.
            if (!base.length) recorded = 1;
        }
        zonu_wake();
        return nil;
    }];
}

uint32_t zonu_keys_recorded(uint64_t *mods) {
    BOOL lost = recorder && (!recorder.window.keyWindow || recorder.window.firstResponder != recorder);
    *mods = lost || recorded == 27 ? 0 : modifiers;
    uint32_t result = lost ? 27 : recorded;
    recorded = 0;
    return result;
}
