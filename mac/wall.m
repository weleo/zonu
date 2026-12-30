// Keep one shared shader-readable texture. Only a few scanlines at a time cross from Blood.
#import <Metal/Metal.h>

uint64_t zonu_wall_new(uint64_t w, uint64_t h) {
    if (!w || !h || w > 16384 || h > 16384) return 0;
    @autoreleasepool {
        MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm_sRGB
            width:w height:h mipmapped:NO];
        d.usage = MTLTextureUsageShaderRead;
        d.storageMode = MTLStorageModeShared;
        return (uint64_t)CFBridgingRetain([MTLCreateSystemDefaultDevice() newTextureWithDescriptor:d]);
    }
}

uint32_t zonu_wall_rows(uint64_t texture, uint64_t y, const uint8_t *rgba, size_t length) {
    id<MTLTexture> dst = (__bridge id)(void *)texture;
    size_t stride = dst.width * 4;
    if (!stride || dst.storageMode != MTLStorageModeShared || !rgba || !length || length % stride) return 0;
    size_t rows = length / stride;
    if (y >= dst.height || rows > dst.height - y) return 0;
    [dst replaceRegion:MTLRegionMake2D(0, y, dst.width, rows) mipmapLevel:0 withBytes:rgba bytesPerRow:stride];
    return 1;
}

void zonu_wall_release(uint64_t texture) {
    if (texture) CFRelease((CFTypeRef)texture);
}
