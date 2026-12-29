// Makes a photo small the way macOS does. Only this reads HEIC, turns a photo upright and keeps to its
// colours. Any thread may call it.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>

// Covers `out`, w by h pixels of RGBA, with the middle of the picture in `bytes`. Returns 0 for a picture
// that can't be read, has more than `most` pixels or would have to grow more than `stretch` times.
uint32_t ding_shrink(const uint8_t *bytes, size_t length, uint32_t w, uint32_t h, uint64_t most, float stretch, uint8_t *out, size_t room) {
    if (room < (size_t)w * h * 4) return 0;
    @autoreleasepool {
        NSData *data = [NSData dataWithBytesNoCopy:(void *)bytes length:length freeWhenDone:NO];
        id source = CFBridgingRelease(CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL));
        if (!source) return 0;
        CGImageSourceRef from = (__bridge CGImageSourceRef)source;
        size_t main = CGImageSourceGetPrimaryImageIndex(from);
        NSDictionary *about = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(from, main, NULL));
        double wide = [about[(id)kCGImagePropertyPixelWidth] doubleValue], tall = [about[(id)kCGImagePropertyPixelHeight] doubleValue];
        if (wide < 1 || tall < 1 || wide * tall > most) return 0;
        // From 5 on, the photo lies on its side.
        if ([about[(id)kCGImagePropertyOrientation] intValue] > 4) { double t = wide; wide = tall; tall = t; }
        double grow = MAX(w / wide, h / tall);
        if (grow > stretch) return 0;
        id small = CFBridgingRelease(CGImageSourceCreateThumbnailAtIndex(from, main, (__bridge CFDictionaryRef)@{
            (id)kCGImageSourceCreateThumbnailFromImageAlways: @YES,
            (id)kCGImageSourceCreateThumbnailWithTransform: @YES,
            (id)kCGImageSourceThumbnailMaxPixelSize: @(ceil(MAX(wide, tall) * MIN(grow, 1))),
        }));
        if (!small) return 0;
        id space = CFBridgingRelease(CGColorSpaceCreateWithName(kCGColorSpaceSRGB));
        CGContextRef page = CGBitmapContextCreate(out, w, h, 8, (size_t)w * 4, (__bridge CGColorSpaceRef)space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        if (!page) return 0;
        // On white paper, for pictures one can see through.
        CGContextSetRGBFillColor(page, 1, 1, 1, 1);
        CGContextFillRect(page, CGRectMake(0, 0, w, h));
        CGContextSetInterpolationQuality(page, kCGInterpolationHigh);
        wide *= grow;
        tall *= grow;
        CGContextDrawImage(page, CGRectMake((w - wide) / 2, (h - tall) / 2, wide, tall), (__bridge CGImageRef)small);
        CGContextRelease(page);
        return 1;
    }
}
