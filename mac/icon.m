// Main thread only. The empty slice gives the tile back to the Dock, which draws the bundle's icon in its current style.
#import <AppKit/AppKit.h>
#import <sys/mman.h>

// Draws nothing. Remembers where the pixels of the Dock tile are.
@interface ZonuTilePixels : NSView
@property void *start;
@property size_t length;
@end

@implementation ZonuTilePixels
- (void)drawRect:(NSRect)dirty {
    CGContextRef tile = NSGraphicsContext.currentContext.CGContext;
    // AppKit draws twice, and only the second time into the bitmap.
    void *start = tile ? CGBitmapContextGetData(tile) : NULL;
    if (!start) return;
    self.start = start;
    self.length = CGBitmapContextGetBytesPerRow(tile) * CGBitmapContextGetHeight(tile);
}
@end

// macOS 27.3 maps the tile with 8 bytes per pixel and unmaps it with 4, so half of it stays after each reset.
// Give its memory back while the tile still owns it. This stays harmless once macOS unmaps all of it.
static void drop_tile_pixels(void) {
    NSView *shown = NSApp.dockTile.contentView;
    if (!shown) return;
    ZonuTilePixels *pixels = [[ZonuTilePixels alloc] initWithFrame:shown.bounds];
    [shown addSubview:pixels];
    [NSApp.dockTile display];
    [pixels removeFromSuperview];
    // Whole pages only, or madvise would also take what lies next to them.
    const size_t page = (size_t)getpagesize();
    if (!pixels.start || (uintptr_t)pixels.start % page) return;
    madvise(pixels.start, pixels.length - pixels.length % page, MADV_FREE_REUSABLE);
}

void zonu_dock_icon(const uint8_t *rgba, size_t length) {
    @autoreleasepool {
        if (!length) {
            drop_tile_pixels();
            NSApp.applicationIconImage = nil;
            return;
        }
        const NSInteger side = 256;
        if (length != side * side * 4) return;
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
            pixelsWide:side pixelsHigh:side bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
            colorSpaceName:NSCalibratedRGBColorSpace bitmapFormat:NSBitmapFormatAlphaNonpremultiplied
            bytesPerRow:side * 4 bitsPerPixel:32];
        if (!rep.bitmapData) return;
        memcpy(rep.bitmapData, rgba, length);
        // Blood supplies straight sRGB pixels. Keep their values when assigning the profile.
        rep = [rep bitmapImageRepByRetaggingWithColorSpace:NSColorSpace.sRGBColorSpace];
        if (!rep) return;
        NSImage *icon = [[NSImage alloc] initWithSize:rep.size];
        [icon addRepresentation:rep];
        NSApp.applicationIconImage = icon;
    }
}
