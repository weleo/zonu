// Lets files from the Finder be dropped on the window. The toolkit takes no drops, and nothing else on
// macOS tells where they are. What a drop means is decided in drops.blood.
#import <AppKit/AppKit.h>

void zonu_wake(void);

enum { NOTHING, HOVERING, DROPPED };

static uint32_t state, welcome;
static NSPoint point;
static NSMutableData *paths;

// Lies over the toolkit's own view, but for files only.
@interface ZonuZone : NSView
@end

@implementation ZonuZone
// The mouse goes through to the view below, which never notices this one.
- (NSView *)hitTest:(NSPoint)at { return nil; }
- (BOOL)isAccessibilityElement { return NO; }

- (void)tell:(uint32_t)now at:(NSPoint)where {
    if (state == now && NSEqualPoints(point, where)) return;
    state = now;
    point = where;
    zonu_wake();
}
- (NSPoint)place:(id<NSDraggingInfo>)drag {
    NSPoint at = [self convertPoint:drag.draggingLocation fromView:nil];
    return NSMakePoint(at.x, self.bounds.size.height - at.y);
}
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)drag { return [self draggingUpdated:drag]; }
// Comes again and again while files are held over the window, so the answer is never old.
- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)drag {
    [self tell:HOVERING at:[self place:drag]];
    if (!welcome) return NSDragOperationNone;
    NSDragOperation can = drag.draggingSourceOperationMask;
    return can & NSDragOperationCopy ? NSDragOperationCopy : can & NSDragOperationLink ? NSDragOperationLink : can & NSDragOperationGeneric;
}
- (void)draggingExited:(id<NSDraggingInfo>)drag { [self tell:NOTHING at:NSZeroPoint]; }
- (void)draggingEnded:(id<NSDraggingInfo>)drag { if (state == HOVERING) [self tell:NOTHING at:NSZeroPoint]; }
- (BOOL)performDragOperation:(id<NSDraggingInfo>)drag {
    NSArray<NSURL *> *files = [drag.draggingPasteboard readObjectsForClasses:@[NSURL.class] options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}];
    paths = [NSMutableData new];
    for (NSURL *file in files) {
        const char *path = file.filePathURL.fileSystemRepresentation;
        if (path) [paths appendBytes:path length:strlen(path) + 1];
    }
    if (!paths.length) return NO;
    [self tell:DROPPED at:[self place:drag]];
    return YES;
}
@end

// Whether files are held over the window or were dropped, and where, from its top left. Main thread only.
uint32_t zonu_drop_state(float *x, float *y) {
    static ZonuZone *zone;
    if (!zone.window) {
        for (NSWindow *window in NSApp.windows) {
            if ([window isKindOfClass:NSPanel.class]) continue;
            for (NSView *below in window.contentView.subviews) {
                if (![below isKindOfClass:NSClassFromString(@"UiMetalView")]) continue;
                zone = [[ZonuZone alloc] initWithFrame:below.bounds];
                zone.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
                [zone registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
                [below addSubview:zone];
                break;
            }
        }
    }
    *x = (float)point.x;
    *y = (float)point.y;
    return state;
}

// Whether they may be dropped where they are.
void zonu_drop_welcome(uint32_t yes) { welcome = yes; }

// Copies the dropped paths, each with a 0 at its end, and forgets them. Without enough room for them it
// only says how much they need.
uint64_t zonu_drop_take(uint8_t *out, size_t room) {
    uint64_t need = paths.length;
    if (room < need) return need;
    [paths getBytes:out length:need];
    paths = nil;
    state = NOTHING;
    return need;
}
