// The toolkit owns NSApp.delegate. Take only the URL Apple event, on the main thread,
// and leave its bytes as they arrived for Blood to validate.
#import <AppKit/AppKit.h>

void zonu_wake(void);
static NSMutableArray<NSData *> *waiting;

@interface ZonuLinks : NSObject
@end

@implementation ZonuLinks
- (void)receive:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    if (waiting.count >= 16) return;
    NSString *url = [event paramDescriptorForKeyword:keyDirectObject].stringValue;
    if (!url.length || url.length > 256 * 1024) return;
    NSData *bytes = [url dataUsingEncoding:NSUTF8StringEncoding];
    if (!bytes.length || bytes.length > 256 * 1024) return;
    [waiting addObject:bytes];
    zonu_wake();
}
@end

// Before the toolkit calls finishLaunching, so the link that launched the app arrives too.
void zonu_link_begin(void) {
    static ZonuLinks *links;
    links = [ZonuLinks new];
    waiting = [NSMutableArray new];
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:links andSelector:@selector(receive:reply:)
                                                  forEventClass:kInternetEventClass andEventID:kAEGetURL];
}

// With too little room, only say how many bytes the next link needs.
uint64_t zonu_link_take(uint8_t *out, size_t room) {
    NSData *bytes = waiting.firstObject;
    size_t n = bytes.length;
    if (n && n <= room) {
        [bytes getBytes:out length:n];
        [waiting removeObjectAtIndex:0];
    }
    return n;
}

uint32_t zonu_link_open(const uint8_t *bytes, size_t length) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
        NSURL *url = [NSURL URLWithString:text encodingInvalidCharacters:NO];
        return url && [NSWorkspace.sharedWorkspace openURL:url];
    }
}

// A field contains data, never arguments to a command. File links have a separate,
// reveal-only path, even when their target is an application or a script.
static BOOL failed;
uint32_t zonu_link_failed(void) {
    BOOL error = failed;
    failed = NO;
    return error;
}

uint32_t zonu_link_follow(const uint8_t *bytes, size_t length, uint32_t reveal, uint32_t background) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
        if (!text.length) return 0;
        NSWorkspace *workspace = NSWorkspace.sharedWorkspace;
        if (reveal) {
            if (![text hasPrefix:@"/"]) return 0;
            [workspace activateFileViewerSelectingURLs:@[[NSURL fileURLWithPath:text isDirectory:NO]]];
            return 1;
        }
        NSURL *url = [NSURL URLWithString:text];
        if (!url.scheme.length || url.isFileURL) return 0;
        NSWorkspaceOpenConfiguration *how = NSWorkspaceOpenConfiguration.configuration;
        how.activates = !background;
        [workspace openURL:url configuration:how completionHandler:^(NSRunningApplication *app, NSError *error) {
            if (error) dispatch_async(dispatch_get_main_queue(), ^{
                failed = YES;
                zonu_wake();
            });
        }];
        return 1;
    }
}
