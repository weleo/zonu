// The Services menu, in both directions: "Add to Zonu" for text selected in other apps, and the picked to-dos as text for
// their services. mac/Info.plist names the first one, core/caught.blood says what becomes of the text.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

void zonu_wake(void);

static NSString *offered;
static NSMutableArray<NSData *> *caught;

// Browsers don't say where a selection is from, except those that also give it as a web archive.
static NSString *source(NSPasteboard *board) {
    NSString *link = [board stringForType:NSPasteboardTypeURL] ?: [board stringForType:@"org.chromium.source-url"];
    if (!link) {
        NSData *archive = [board dataForType:@"com.apple.webarchive"];
        id plist = archive ? [NSPropertyListSerialization propertyListWithData:archive options:0 format:NULL error:nil] : nil;
        id main = [plist isKindOfClass:NSDictionary.class] ? plist[@"WebMainResource"] : nil;
        id url = [main isKindOfClass:NSDictionary.class] ? main[@"WebResourceURL"] : nil;
        if ([url isKindOfClass:NSString.class]) link = url;
    }
    // Others lead nowhere, such as about:blank.
    return [@[@"http", @"https", @"message"] containsObject:[NSURL URLWithString:link ?: @""].scheme.lowercaseString ?: @""] ? link : @"";
}

@interface ZonuServices : NSObject <NSServicesMenuRequestor>
@end

@implementation ZonuServices
// The name stands in mac/Info.plist.
- (void)addToZonu:(NSPasteboard *)board userData:(NSString *)data error:(NSString **)error {
    NSString *text = [board stringForType:NSPasteboardTypeString] ?: @"";
    NSString *link = source(board);
    if (!text.length && !link.length) return;
    // The link is on the first line, which may be empty.
    [caught addObject:[[NSString stringWithFormat:@"%@\n%@", link, text] dataUsingEncoding:NSUTF8StringEncoding]];
    zonu_wake();
}
- (BOOL)writeSelectionToPasteboard:(NSPasteboard *)board types:(NSArray<NSPasteboardType> *)types {
    if (!offered) return NO;
    [board declareTypes:@[NSPasteboardTypeString] owner:nil];
    return [board setString:offered forType:NSPasteboardTypeString];
}
@end

static ZonuServices *helper;

// AppKit asks the delegate of the app last, after everything in the window. The toolkit's has no answer to this.
static id requestor(id self, SEL command, NSPasteboardType send, NSPasteboardType back) {
    BOOL text = [send isEqualToString:NSPasteboardTypeString] || [send isEqualToString:@"NSStringPboardType"];
    return offered && text && !back.length ? helper : nil;
}

// Once, after the first window: that is when there is a menu bar. `title` is that of the submenu.
void zonu_services_start(const uint8_t *title, size_t length) {
    @autoreleasepool {
        helper = [ZonuServices new];
        caught = [NSMutableArray new];
        class_addMethod([(id)NSApp.delegate class], @selector(validRequestorForSendType:returnType:), (IMP)requestor, "@@:@@");
        // AppKit only looks at what its delegate can do when it is set.
        id delegate = NSApp.delegate;
        NSApp.delegate = nil;
        NSApp.delegate = delegate;
        [NSApp registerServicesMenuSendTypes:@[NSPasteboardTypeString] returnTypes:@[]];
        NSMenu *app = NSApp.mainMenu.itemArray.firstObject.submenu;
        NSInteger at = [app indexOfItemWithTarget:nil andAction:@selector(hide:)];
        if (at >= 0) {
            NSString *name = [[NSString alloc] initWithBytes:title length:length encoding:NSUTF8StringEncoding];
            NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:name action:nil keyEquivalent:@""];
            item.submenu = [[NSMenu alloc] initWithTitle:name];
            [app insertItem:item atIndex:at];
            [app insertItem:NSMenuItem.separatorItem atIndex:at + 1];
            NSApp.servicesMenu = item.submenu;
        }
        // Two apps with one name for this would get each other's text, so it is that of the bundle.
        NSString *port = NSBundle.mainBundle.bundleIdentifier;
        if (port) NSRegisterServicesProvider(helper, port);
    }
}

// The picked to-dos as text, or nothing.
void zonu_services_offer(const uint8_t *text, size_t length) {
    offered = length ? [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] : nil;
}

// Copies the text caught longest ago, the link on its first line, and forgets it. Without enough room it only says how much
// it needs.
uint64_t zonu_services_take(uint8_t *out, size_t room) {
    NSData *first = caught.firstObject;
    if (room < first.length) return first.length;
    [first getBytes:out length:first.length];
    if (first) [caught removeObjectAtIndex:0];
    return first.length;
}
