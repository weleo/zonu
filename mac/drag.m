// What other apps give to Zonu. Read at most 100 items, including for the hover test, without making
// an NSPasteboardItem for every file on the board.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

void zonu_wake(void);

static const NSUInteger MOST = 100, MOST_BYTES = 4000000, ADDRESS = 8192;

static void missing(NSMutableData *all) {
    if (all.length <= MOST_BYTES - 3) [all appendBytes:"+\0" length:3];
}

// Keep the path as dragged. Never resolve aliases, file references or symlinks here.
static NSData *localPath(NSData *bytes) {
    if (!bytes.length || bytes.length > ADDRESS || memchr(bytes.bytes, 0, bytes.length)) return nil;
    NSString *s = [[NSString alloc] initWithData:bytes encoding:NSUTF8StringEncoding];
    if (!s || [s containsString:@"%00"]) return nil;
    NSURLComponents *url = [NSURLComponents componentsWithString:s encodingInvalidCharacters:NO];
    if (![url.scheme.lowercaseString isEqual:@"file"] || url.user || url.password || url.port || url.query || url.fragment ||
        (url.host.length && ![url.host.lowercaseString isEqual:@"localhost"]) ||
        [url.percentEncodedPath.lowercaseString containsString:@"%2f"]) return nil;
    NSString *path = url.path;
    if (![path hasPrefix:@"/"] || [path hasPrefix:@"/.file/"] || [path containsString:@"\0"]) return nil;
    return [path dataUsingEncoding:NSUTF8StringEncoding];
}

// One kind and two zero-terminated UTF-8 fields. Never repair an embedded zero.
static void put(NSMutableData *all, char kind, NSData *first, NSData *second) {
    if (!first.length || memchr(first.bytes, 0, first.length)) return;
    if (second.length && memchr(second.bytes, 0, second.length)) second = nil;
    if (all.length + first.length + second.length + 3 > MOST_BYTES) return missing(all);
    [all appendBytes:&kind length:1];
    [all appendData:first];
    [all appendBytes:"" length:1];
    if (second) [all appendData:second];
    [all appendBytes:"" length:1];
}

static BOOL offered(PasteboardRef board, PasteboardItemID item, CFStringRef type, PasteboardFlavorFlags *flags) {
    return PasteboardGetItemFlavorFlags(board, item, type, flags) == noErr;
}

// The OS returns one whole flavor. Check its byte count before decoding or copying into the packet.
static NSData *field(PasteboardRef board, PasteboardItemID item, CFStringRef type, NSUInteger limit, NSUInteger *left) {
    PasteboardFlavorFlags flags;
    if (!*left || !offered(board, item, type, &flags) || (flags & (kPasteboardFlavorPromised | kPasteboardFlavorSystemTranslated))) return nil;
    CFDataRef data = NULL;
    if (PasteboardCopyItemFlavorData(board, item, type, &data) != noErr) return nil;
    NSData *bytes = CFBridgingRelease(data);
    if (bytes.length > *left) { *left = 0; return nil; }
    *left -= bytes.length;
    return bytes.length <= limit ? bytes : nil;
}

// With no output, ask only whether these are all files. The words of a page or message are never used.
BOOL zonu_drag_read(NSPasteboard *source, NSMutableData *all) {
    PasteboardRef board = NULL;
    if (PasteboardCreate((__bridge CFStringRef)source.name, &board) != noErr) return NO;
    ItemCount count = 0;
    BOOL files = PasteboardGetItemCount(board, &count) == noErr && count;
    NSUInteger left = MOST_BYTES;
    for (NSUInteger i = 1; i <= MIN(count, MOST); i++) @autoreleasepool {
        PasteboardItemID item;
        if (PasteboardGetItemIdentifier(board, i, &item) != noErr) { files = NO; break; }
        PasteboardFlavorFlags flags;
        if (offered(board, item, CFSTR("public.file-url"), &flags)) {
            if (all) put(all, 'f', localPath(field(board, item, CFSTR("public.file-url"), ADDRESS, &left)), nil);
        } else {
            files = NO;
            if (!all) break;
            if (offered(board, item, CFSTR("public.url"), &flags)) {
                NSData *url = field(board, item, CFSTR("public.url"), ADDRESS, &left);
                if (url.length) put(all, 'l', url, field(board, item, CFSTR("public.url-name"), 4000, &left));
            } else {
                put(all, 't', field(board, item, CFSTR("public.utf8-plain-text"), MOST_BYTES, &left), nil);
            }
        }
        if (!left) break;
    }
    CFRelease(board);
    if (all && (count > MOST || !left)) missing(all);
    return files;
}

NSData *zonu_drag_pack(NSPasteboard *board) {
    NSMutableData *all = [NSMutableData new];
    zonu_drag_read(board, all);
    return all;
}

// ---- The Dock icon ----

static NSMutableArray<NSData *> *waiting;

@interface ZonuDock : NSObject
@end

@implementation ZonuDock
- (void)receive:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    if (waiting.count >= 16 || AEGetDescDataSize(event.aeDesc) > MOST_BYTES) return;
    NSAppleEventDescriptor *files = [event paramDescriptorForKeyword:keyDirectObject];
    if (files.descriptorType != typeAEList) return;
    NSInteger count = files.numberOfItems;
    NSMutableData *all = [NSMutableData new];
    for (NSInteger i = 1; i <= MIN(count, (NSInteger)MOST); i++) {
        NSAppleEventDescriptor *file = [files descriptorAtIndex:i];
        if (file.descriptorType == typeFileURL && AEGetDescDataSize(file.aeDesc) <= ADDRESS)
            put(all, 'f', localPath(file.data), nil);
        if (file.descriptorType == typeBookmarkData && AEGetDescDataSize(file.aeDesc) <= 65536) {
            // Only the last known path stored in the bookmark. Resolving it could mount a volume.
            id path = [NSURL resourceValuesForKeys:@[NSURLPathKey] fromBookmarkData:file.data][NSURLPathKey];
            if ([path isKindOfClass:NSString.class] && [path hasPrefix:@"/"] && [path lengthOfBytesUsingEncoding:NSUTF8StringEncoding] <= ADDRESS)
                put(all, 'f', [path dataUsingEncoding:NSUTF8StringEncoding], nil);
        }
    }
    if (!all.length) return;
    if (count > MOST) missing(all);
    // AppKit can redeliver the launch event. Two separate drops of the same files still count.
    static NSData *last;
    static NSTimeInterval until;
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (now < until && [last isEqual:event.data]) return;
    last = event.data;
    until = now + 5;
    [waiting addObject:all];
    zonu_wake();
}
- (void)listen:(NSNotification *)note {
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:self andSelector:@selector(receive:reply:)
                                                  forEventClass:kCoreEventClass andEventID:kAEOpenDocuments];
}
@end

// Before the toolkit calls finishLaunching. AppKit sets a handler of its own on the way, so this one is set after it, and
// still in time for the files that launched the app.
void zonu_drag_begin(void) {
    static ZonuDock *dock;
    dock = [ZonuDock new];
    waiting = [NSMutableArray new];
    for (NSNotificationName name in @[NSApplicationWillFinishLaunchingNotification, NSApplicationDidFinishLaunchingNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:dock selector:@selector(listen:) name:name object:nil];
    }
}

// Copies what was dropped on the Dock icon longest ago and forgets it. Without enough room it only says how much it needs.
uint64_t zonu_drag_take(uint8_t *out, size_t room) {
    NSData *first = waiting.firstObject;
    if (first.length && first.length <= room) {
        [first getBytes:out length:first.length];
        [waiting removeObjectAtIndex:0];
    }
    return first.length;
}

// Whole to-dos stay private to the app. Matching text alone cannot prove that this is still our copy.
static NSInteger written;
static BOOL writeText(NSPasteboard *board, NSString *text) {
    written = [board clearContents];
    return [board setString:text forType:NSPasteboardTypeString] && board.changeCount == written;
}

uint32_t zonu_drag_write(const uint8_t *text, size_t length) {
    @autoreleasepool {
        NSString *s = [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding];
        return s && writeText(NSPasteboard.generalPasteboard, s);
    }
}

uint32_t zonu_drag_ours(void) { return NSPasteboard.generalPasteboard.changeCount == written; }

// Blood keeps delivering the drag to its first view. Only the window server knows which window
// is in front at that point (including windows of other apps). Use the event, not a later mouse location.
@interface UiMetalView : NSView
@property(nonatomic, assign) uint64_t shellHandle;
@end

static UiMetalView *canvas(NSWindow *window) {
    for (NSView *view in window.contentView.subviews)
        if ([view isKindOfClass:UiMetalView.class]) return (UiMetalView *)view;
    return nil;
}

uint64_t zonu_drag_at(uint64_t source, float *x, float *y) {
    for (NSWindow *window in NSApp.windows) {
        UiMetalView *from = canvas(window);
        if (!from || from.shellHandle != source) continue;
        NSPoint p = NSMakePoint(*x, from.isFlipped ? *y : NSHeight(from.bounds) - *y);
        NSPoint screen = [window convertPointToScreen:[from convertPoint:p toView:nil]];
        NSInteger number = [NSWindow windowNumberAtPoint:screen belowWindowWithWindowNumber:0];
        NSWindow *front = [NSApp windowWithWindowNumber:number];
        UiMetalView *to = canvas(front);
        if (!to) return 0;
        p = [to convertPoint:[front convertPointFromScreen:screen] fromView:nil];
        if (!NSPointInRect(p, to.bounds)) return 0;
        *x = p.x;
        *y = to.isFlipped ? p.y : NSHeight(to.bounds) - p.y;
        return to.shellHandle;
    }
    return 0;
}
