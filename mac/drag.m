// What other apps give to Zonu, by dropping it on the window or on the Dock icon. What becomes of it is decided in
// core/dropped.blood, which trusts none of it.
#import <AppKit/AppKit.h>

void zonu_wake(void);

static const NSUInteger MOST = 101, MOST_BYTES = 4000000;

// Says that something is missing.
static void missing(NSMutableData *all) { [all appendBytes:"+\0" length:3]; }

// One thing: its kind and two texts that end with a 0.
static void put(NSMutableData *all, char kind, const char *first, NSString *second) {
    if (!first || !*first) return;
    const char *more = [second stringByReplacingOccurrencesOfString:@"\0" withString:@""].UTF8String ?: "";
    if (all.length + strlen(first) + strlen(more) + 3 > MOST_BYTES - 1000) return missing(all);
    [all appendBytes:&kind length:1];
    [all appendBytes:first length:strlen(first) + 1];
    [all appendBytes:more length:strlen(more) + 1];
}

static NSString *head(NSString *text, NSUInteger most) {
    if (text.length > most) text = [text substringToIndex:most - CFStringIsSurrogateHighCharacter([text characterAtIndex:most - 1])];
    return [text stringByReplacingOccurrencesOfString:@"\0" withString:@""];
}

// The words of a page or message count only where there is no address. A file is never read.
NSData *zonu_drag_pack(NSPasteboard *board) {
    NSMutableData *all = [NSMutableData new];
    NSUInteger n = 0;
    for (NSPasteboardItem *item in board.pasteboardItems) {
        if (n++ == MOST) break;
        NSString *file = [item stringForType:NSPasteboardTypeFileURL];
        if (file) {
            put(all, 'f', [NSURL URLWithString:file].filePathURL.fileSystemRepresentation, @"");
            continue;
        }
        NSString *link = [item stringForType:NSPasteboardTypeURL];
        // An address is passed on as it stands or not at all.
        if (link.length && (link.length > 8192 || [link containsString:@"\0"])) continue;
        if (link.length) put(all, 'l', link.UTF8String, head([item stringForType:@"public.url-name"], 1000));
        if (link.length) continue;
        NSString *text = [item stringForType:NSPasteboardTypeString];
        put(all, 't', head(text, 1000000).UTF8String, @"");
        if (text.length > 1000000) missing(all);
    }
    return all;
}

// ---- The Dock icon ----

static NSMutableArray<NSData *> *waiting;

@interface ZonuDock : NSObject
@end

@implementation ZonuDock
- (void)receive:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    NSAppleEventDescriptor *files = [[event paramDescriptorForKeyword:keyDirectObject] coerceToDescriptorType:typeAEList];
    NSMutableData *all = [NSMutableData new];
    for (NSInteger i = 1; i <= files.numberOfItems && i <= (NSInteger)MOST; i++) {
        put(all, 'f', [files descriptorAtIndex:i].fileURLValue.filePathURL.fileSystemRepresentation, @"");
    }
    if (!all.length || waiting.count >= 16) return;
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
