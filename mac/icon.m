// Main thread only. The empty slice restores the icon macOS supplied.
#import <AppKit/AppKit.h>

void zonu_dock_icon(const uint8_t *rgba, size_t length) {
    if (!length) {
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
    NSImage *icon = [[NSImage alloc] initWithSize:rep.size];
    [icon addRepresentation:rep];
    NSApp.applicationIconImage = icon;
}
