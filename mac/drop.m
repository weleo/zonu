// Lets files, links and text from other apps be dropped on the window. The toolkit takes no drops, and nothing else on
// macOS tells where they are. What a drop means is decided in drops.blood.
#import <AppKit/AppKit.h>

void zonu_wake(void);
BOOL zonu_drag_read(NSPasteboard *source, NSMutableData *all);
void zonu_drag_watch(NSView *view);
BOOL zonu_drag_back(id source, NSPoint point, BOOL dropped);
uint64_t zonu_board_things(NSPasteboard *board);
uint32_t zonu_board_state(uint64_t number);
uint64_t zonu_board_take(uint64_t number, uint8_t *out, size_t room);

// FILES is added to the others while there is nothing but files.
enum { NOTHING, HOVERING, DROPPED, FILES = 4 };

static uint32_t state, welcome, files;
static NSPoint point;
static uint64_t things;

// Lies over the toolkit's own view, but for drops only.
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
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)drag {
    if (things) return NSDragOperationNone;
    if (!drag.draggingSource) files = zonu_drag_read(drag.draggingPasteboard, nil) ? FILES : 0;
    return [self draggingUpdated:drag];
}
// Comes again and again while something is held over the window, so the answer is never old.
- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)drag {
    if (things) return NSDragOperationNone;
    // Only a position comes back when the original drag returns through the window edge.
    if (drag.draggingSource) return zonu_drag_back(drag.draggingSource, [self place:drag], NO) ? NSDragOperationGeneric : NSDragOperationNone;
    [self tell:HOVERING at:[self place:drag]];
    if (!welcome) return NSDragOperationNone;
    NSDragOperation can = drag.draggingSourceOperationMask;
    return can & NSDragOperationCopy ? NSDragOperationCopy : can & NSDragOperationLink ? NSDragOperationLink : can & NSDragOperationGeneric;
}
- (void)draggingExited:(id<NSDraggingInfo>)drag {
    if (drag.draggingSource) zonu_drag_back(drag.draggingSource, NSMakePoint(-1, -1), NO);
    else if (!things) [self tell:NOTHING at:NSZeroPoint];
}
- (void)draggingEnded:(id<NSDraggingInfo>)drag { if (state == HOVERING) [self tell:NOTHING at:NSZeroPoint]; }
- (BOOL)performDragOperation:(id<NSDraggingInfo>)drag {
    if (drag.draggingSource) return zonu_drag_back(drag.draggingSource, [self place:drag], YES);
    // One at a time: the last one is fetched on the next turn.
    if (things) return NO;
    things = zonu_board_things(drag.draggingPasteboard);
    // Usually it is known at once when nothing in it is of use. Then the other app is told so.
    if (things && zonu_board_state(things) && !zonu_board_take(things, NULL, 0)) things = 0;
    if (!things) return NO;
    [self tell:DROPPED at:[self place:drag]];
    return YES;
}
@end

// Whether something is held over the window or was dropped, and where, from its top left. Main thread only.
uint32_t zonu_drop_state(float *x, float *y) {
    static ZonuZone *zone;
    if (!zone.window) {
        for (NSWindow *window in NSApp.windows) {
            if ([window isKindOfClass:NSPanel.class]) continue;
            for (NSView *below in window.contentView.subviews) {
                if (![below isKindOfClass:NSClassFromString(@"UiMetalView")]) continue;
                zone = [[ZonuZone alloc] initWithFrame:below.bounds];
                zone.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
                [zone registerForDraggedTypes:@[NSPasteboardTypeFileURL, NSPasteboardTypeURL, NSPasteboardTypeString]];
                [below addSubview:zone];
                zonu_drag_watch(zone);
                break;
            }
        }
    }
    *x = (float)point.x;
    *y = (float)point.y;
    return state ? state | files : NOTHING;
}

// Whether it may be dropped where they are.
void zonu_drop_welcome(uint32_t yes) { welcome = yes; }

// What was dropped, by the number mac/board.m reads it under, once.
uint64_t zonu_drop_take(void) {
    uint64_t read = things;
    things = 0;
    state = NOTHING;
    return read;
}
