// Blood exposes neither the Mac's display link nor the trackpad. One main-thread
// signal is enough even if a save or a menu kept us busy for several refreshes.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

void zonu_wake(void);

static CADisplayLink *linkToScreen;
static BOOL due;

@interface ZonuFrames : NSObject
@end
@implementation ZonuFrames
+ (void)refresh:(CADisplayLink *)sender {
    if (!due) {
        due = YES;
        zonu_wake();
    }
}
@end

uint32_t zonu_motion_frame(uint32_t running) {
    if (!running) {
        [linkToScreen invalidate];
        linkToScreen = nil;
        due = NO;
        return 0;
    }
    if (!linkToScreen) {
        // A window link stops while covered. A screen link also finishes
        // when Quick Add has just closed or the list is behind another app.
        linkToScreen = [NSScreen.mainScreen displayLinkWithTarget:ZonuFrames.class selector:@selector(refresh:)];
        if (!linkToScreen) return 2;
        [linkToScreen addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        return 1;
    }
    BOOL sample = due;
    due = NO;
    return sample;
}

void zonu_motion_tap(void) {
    [NSHapticFeedbackManager.defaultPerformer performFeedbackPattern:NSHapticFeedbackPatternAlignment
                                                   performanceTime:NSHapticFeedbackPerformanceTimeNow];
}
