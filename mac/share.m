// The Mac's share menu for a piece of text. Who is offered in it is up to macOS.
#import <AppKit/AppKit.h>

@interface ZonuShare : NSObject <NSSharingServicePickerDelegate>
@property NSString *title;
@end

@implementation ZonuShare
- (void)sharingServicePicker:(NSSharingServicePicker *)picker didChooseSharingService:(NSSharingService *)service { service.subject = self.title; }
@end

// Opens it at a point of the window, counted from its upper left corner, or in the middle below the title bar when `x` is
// negative. Returns 0 without a window to open it in.
uint32_t zonu_share_show(const uint8_t *title, size_t title_length, const uint8_t *text, size_t length, float x, float y) {
    static NSSharingServicePicker *picker;
    static ZonuShare *helper;
    @autoreleasepool {
        NSView *view = NSApp.mainWindow.toolbar ? NSApp.mainWindow.contentView : nil;
        if (!view) for (NSWindow *window in NSApp.windows) if (window.toolbar && window.visible) { view = window.contentView; break; }
        NSString *shared = [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding];
        if (!view || !shared) return 0;
        if (x < 0) {
            x = view.bounds.size.width / 2;
            y = view.window.frame.size.height - NSMaxY(view.window.contentLayoutRect);
        }
        helper = [ZonuShare new];
        helper.title = [[NSString alloc] initWithBytes:title length:title_length encoding:NSUTF8StringEncoding];
        picker = [[NSSharingServicePicker alloc] initWithItems:@[shared]];
        picker.delegate = helper;
        NSRect at = NSMakeRect(x, view.flipped ? y : view.bounds.size.height - y, 1, 1);
        [picker showRelativeToRect:at ofView:view preferredEdge:view.flipped ? NSRectEdgeMaxY : NSRectEdgeMinY];
        return 1;
    }
}
