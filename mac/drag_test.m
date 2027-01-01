// Run with ./mac/drag_test.sh
#import "drag.m"
#include <assert.h>

void zonu_wake(void) {}
static int failures;
#define check(ok) do { if (!(ok)) { fprintf(stderr, "failed: %s\n", #ok); failures++; } } while (0)

static NSData *pack(NSString *type, NSData *bytes) {
    NSPasteboard *p = [NSPasteboard pasteboardWithUniqueName];
    [p clearContents];
    assert([p setData:bytes forType:type]);
    NSData *all = zonu_drag_pack(p);
    [p releaseGlobally];
    return all;
}

static NSData *utf8(NSString *s) { return [s dataUsingEncoding:NSUTF8StringEncoding]; }

static void dragOut(void) {
    NSString *copy = @"Inbox\n• Tea 🍵\n• Grüezi";
    NSData *bytes = utf8(copy);
    NSPasteboardItem *item = plainText(bytes.bytes, bytes.length);
    check([item.types isEqual:@[NSPasteboardTypeString]]);
    check([[item stringForType:NSPasteboardTypeString] isEqual:copy]);
    check(!plainText(NULL, 0) && !zonu_drag_start(bytes.bytes, bytes.length));
    // No window is open. The source needs only the operation and context from these callbacks.
    NSDraggingSession *session = (id)[NSObject new];
    float x, y;
    for (int i = 0; i < 4; ++i) {
        outgoing = [ZonuOut new];
        landed = NO;
        position = NSZeroPoint;
        ZonuOut *source = outgoing;
        check([source draggingSession:session sourceOperationMaskForDraggingContext:NSDraggingContextOutsideApplication] == NSDragOperationCopy);
        check([source draggingSession:session sourceOperationMaskForDraggingContext:NSDraggingContextWithinApplication] == NSDragOperationGeneric);
        check(!zonu_drag_back([ZonuOut new], NSZeroPoint, YES));
        check(zonu_drag_back(source, NSMakePoint(42, 51), NO));
        check(zonu_drag_next(&x, &y) == MOVED && x == 42 && y == 51);
        if (i >= 2) check(zonu_drag_back(source, NSMakePoint(18, 20), YES));
        NSDragOperation op = i == 0 ? NSDragOperationCopy : i == 2 ? NSDragOperationNone : NSDragOperationGeneric;
        [source draggingSession:session endedAtPoint:NSZeroPoint operation:op];
        check(zonu_drag_next(&x, &y) == (i == 3 ? RETURNED : FINISHED));
        if (i == 3) check(x == 18 && y == 20);
        check(!zonu_drag_back(source, NSZeroPoint, YES) && !zonu_drag_next(&x, &y));
    }
}

int main(void) {
    @autoreleasepool {
        dragOut();
        check([pack(NSPasteboardTypeFileURL, utf8(@"file:///tmp/a%0Ab")) isEqual:utf8(@"f/tmp/a\nb\0\0")]);
        check(!pack(NSPasteboardTypeFileURL, utf8(@"file://elsewhere/tmp/private")).length);
        check(!pack(NSPasteboardTypeFileURL, utf8(@"file:///tmp/a%00b")).length);
        check(!pack(NSPasteboardTypeFileURL, utf8(@"file:///tmp/a%2Fb")).length);
        check(!pack(NSPasteboardTypeString, utf8(@"htt\0ps://example.org")).length);
        // Invalid UTF-8 must reach Blood unchanged for rejection, never as a replacement string.
        check([pack(NSPasteboardTypeString, [NSData dataWithBytes:"\xed\xa0\x80" length:3])
               isEqual:[NSData dataWithBytes:"t\xed\xa0\x80\0" length:6]]);
        check(!pack(NSPasteboardTypeHTML, utf8(@"<b>Tea</b>")).length);
        check(!pack(NSPasteboardTypeRTF, utf8(@"{\\rtf1 Tea}")).length);
        check([pack(NSPasteboardTypeURL, utf8(@"message://%3Cx@y%3E")) isEqual:utf8(@"lmessage://%3Cx@y%3E\0\0")]);
        NSPasteboard *p = [NSPasteboard pasteboardWithUniqueName];
        assert(writeText(p, @"Tea"));
        [p clearContents];
        assert([p setString:@"Tea" forType:NSPasteboardTypeString]);
        check(p.changeCount != written);
        NSMutableArray *items = [NSMutableArray new];
        for (int i = 0; i < 101; i++) {
            NSPasteboardItem *item = [NSPasteboardItem new];
            [item setString:@"x" forType:NSPasteboardTypeString];
            [items addObject:item];
        }
        [p clearContents];
        assert([p writeObjects:items]);
        NSData *batch = zonu_drag_pack(p);
        check(batch.length == 403 && ((const char *)batch.bytes)[400] == '+');
        [p releaseGlobally];

        waiting = [NSMutableArray new];
        ZonuDock *dock = [ZonuDock new];
        NSAppleEventDescriptor *event = [NSAppleEventDescriptor appleEventWithEventClass:kCoreEventClass eventID:kAEOpenDocuments
            targetDescriptor:NSAppleEventDescriptor.nullDescriptor returnID:42 transactionID:kAnyTransactionID];
        NSAppleEventDescriptor *files = NSAppleEventDescriptor.listDescriptor;
        [files insertDescriptor:[NSAppleEventDescriptor descriptorWithFileURL:[NSURL URLWithString:@"file:///tmp/Tea"]] atIndex:1];
        [event setParamDescriptor:files forKeyword:keyDirectObject];
        [dock receive:event reply:nil];
        check(zonu_drag_take(NULL, 0) == 11);
        uint8_t buf[32];
        check(zonu_drag_take(buf, sizeof buf) == 11 && !memcmp(buf, "f/tmp/Tea\0", 11));
        [dock receive:[event copy] reply:nil];
        check(!zonu_drag_take(NULL, 0));
        // Launch Services sends bookmarks. Extract the name from one even when the file is gone.
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        assert([utf8(@"Tea") writeToFile:path atomically:YES]);
        NSData *bookmark = [[NSURL fileURLWithPath:path] bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:nil];
        assert(bookmark && [NSFileManager.defaultManager removeItemAtPath:path error:nil]);
        files = NSAppleEventDescriptor.listDescriptor;
        [files insertDescriptor:[NSAppleEventDescriptor descriptorWithDescriptorType:typeBookmarkData data:bookmark] atIndex:1];
        [event setParamDescriptor:files forKeyword:keyDirectObject];
        [dock receive:event reply:nil];
        check(zonu_drag_take(NULL, 0) > 3);
    }
    return failures != 0;
}
