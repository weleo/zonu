#include <CoreGraphics/CoreGraphics.h>
#include <unistd.h>
#include <time.h>

uint64_t visible(int pid) {
    uint64_t start = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    while (clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - start < 5000000000ULL) {
        CFArrayRef list = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID);
        if (!list) return 0;
        for (CFIndex i = 0; i < CFArrayGetCount(list); ++i) {
            CFDictionaryRef w = CFArrayGetValueAtIndex(list, i);
            int owner;
            CGRect r;
            if (CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowOwnerPID), kCFNumberIntType, &owner)
                && owner == pid && CGRectMakeWithDictionaryRepresentation(CFDictionaryGetValue(w, kCGWindowBounds), &r)
                && r.size.width > 400 && r.size.height > 300) {
                CFRelease(list);
                return clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
            }
        }
        CFRelease(list);
        usleep(3000);
    }
    return 0;
}
