#include <sys/stat.h>
#import <AppKit/AppKit.h>

static void save(NSImage *image, NSString *file) {
    if (!image) return;
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:128 pixelsHigh:128 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [image drawInRect:NSMakeRect(0,0,128,128)];
    [NSGraphicsContext restoreGraphicsState];
    [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:file atomically:YES];
}

int main(int argc, char **argv) { @autoreleasepool {
    NSString *cwd = NSFileManager.defaultManager.currentDirectoryPath;
    NSURL *url = [NSURL fileURLWithPath:[cwd stringByAppendingPathComponent:@"IconLab.app"]];
    NSURL *alias = [NSURL fileURLWithPath:[cwd stringByAppendingPathComponent:@"Alias"]];
    if (argc == 1) {
        NSData *bookmark = [url bookmarkDataWithOptions:NSURLBookmarkCreationSuitableForBookmarkFile includingResourceValuesForKeys:nil relativeToURL:nil error:nil];
        if (!bookmark || ![NSURL writeBookmarkData:bookmark toURL:alias options:0 error:nil]) return 1;
        // Only a newly created empty directory, never an app.
        NSString *folder = [cwd stringByAppendingPathComponent:@"Empty"];
        if (mkdir(folder.fileSystemRepresentation, 0700)) return 2;
        NSImage *image = [[NSImage alloc] initWithContentsOfFile:@"art/blue.png"];
        if (!image || ![NSWorkspace.sharedWorkspace setIcon:image forFile:folder options:0]) return 3;
        return 0;
    }
    NSString *prefix = @(argv[1]);
    save([NSWorkspace.sharedWorkspace iconForFile:url.path], [prefix stringByAppendingString:@"-file.png"]);
    save([NSWorkspace.sharedWorkspace iconForFile:alias.path], [prefix stringByAppendingString:@"-alias.png"]);
    if (argc == 3) {
        pid_t pid = atoi(argv[2]);
        NSRunningApplication *app = [NSRunningApplication runningApplicationWithProcessIdentifier:pid];
        if (![app.bundleIdentifier hasPrefix:@"local.zonu.iconlab."]) return 4;
        save(app.icon, [prefix stringByAppendingString:@"-process.png"]);
        for (NSDictionary *w in CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionAll, kCGNullWindowID))) {
            BOOL dock = [w[@"kCGWindowOwnerName"] isEqual:@"Dock"];
            if (dock || [w[@"kCGWindowOwnerPID"] intValue] == pid) {
                CGRect r;
                CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)w[@"kCGWindowBounds"], &r);
                printf("%s %d %.0f %.0f %.0f %.0f %d %d\n", dock ? "dock" : "lab", [w[@"kCGWindowNumber"] intValue], r.origin.x, r.origin.y, r.size.width, r.size.height, [w[@"kCGWindowLayer"] intValue], [w[@"kCGWindowIsOnscreen"] intValue]);
            }
        }
    }
    return 0;
}}
