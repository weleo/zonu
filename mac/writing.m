// AppKit owns the Writing Tools panel. The Metal view is shared by every field, so attach
// a coordinator only for the selection whose menu called it. No clipboard or hidden text view.
#import <AppKit/AppKit.h>

void zonu_wake(void);
@interface UiMetalView : NSView <NSTextInputClient>
@property(nonatomic, assign) uint64_t shellHandle;
@end

typedef struct { uint32_t at; float x, y, width; } Stop;
_Static_assert(sizeof(Stop) == 16, "zonu.note.AXStop");

API_AVAILABLE(macos(15.2))
@interface ZonuWriting : NSObject <NSWritingToolsCoordinatorDelegate>
@property NSWritingToolsCoordinator *tools;
@property NSWritingToolsCoordinatorContext *context;
@property NSString *selection;
@property NSData *stops;
@property NSUInteger start;
@property CGFloat height;
@property BOOL finished;
@property NSRange range;
@property NSData *bytes;
@property(copy) void (^answer)(BOOL);
@end

static ZonuWriting *panel API_AVAILABLE(macos(15.2));

@implementation ZonuWriting
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools requestsContextsForScope:(NSWritingToolsCoordinatorContextScope)scope
                     completion:(void (^)(NSArray<NSWritingToolsCoordinatorContext *> *))complete {
    if (self != panel || self.finished || self.answer) { complete(@[]); return; }
    // Even a request for the entire document sees only the words explicitly selected.
    NSAttributedString *text = [[NSAttributedString alloc] initWithString:self.selection];
    self.context = [[NSWritingToolsCoordinatorContext alloc] initWithAttributedString:text range:NSMakeRange(0, text.length)];
    complete(@[self.context]);
}

- (BOOL)accepts:(NSWritingToolsCoordinatorContext *)context range:(NSRange)range {
    return self == panel && !self.finished && !self.answer && [self.context.identifier isEqual:context.identifier] &&
        range.location <= self.selection.length && range.length <= self.selection.length - range.location;
}

// The completion is held until the book confirms that exactly this change got in. Another edit,
// a different to-do or a word under composition while the panel was open cancels the request.
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools replaceRange:(NSRange)range
                      inContext:(NSWritingToolsCoordinatorContext *)context proposedText:(NSAttributedString *)text
                         reason:(NSWritingToolsCoordinatorTextReplacementReason)reason
            animationParameters:(NSWritingToolsCoordinatorAnimationParameters *)animation
                     completion:(void (^)(NSAttributedString *))complete {
    if (reason != NSWritingToolsCoordinatorTextReplacementReasonNoninteractive || ![self accepts:context range:range]) {
        complete(nil);
        return;
    }
    NSString *plain = text.string.copy;
    NSData *bytes = [plain dataUsingEncoding:NSUTF8StringEncoding];
    if (!bytes) { complete(nil); return; }
    self.range = range;
    self.bytes = bytes;
    __weak ZonuWriting *weak = self;
    self.answer = ^(BOOL ok) {
        if (ok) weak.selection = [weak.selection stringByReplacingCharactersInRange:range withString:plain];
        complete(ok ? [[NSAttributedString alloc] initWithString:plain] : nil);
    };
    zonu_wake();
}

- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools selectRanges:(NSArray<NSValue *> *)ranges
                      inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(void))complete {
    if (!ranges.count || ![self accepts:context range:ranges.firstObject.rangeValue]) { complete(); return; }
    self.range = ranges.firstObject.rangeValue;
    self.answer = ^(BOOL ok) { complete(); };
    zonu_wake();
}

- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools willChangeToState:(NSWritingToolsCoordinatorState)state
                     completion:(void (^)(void))complete {
    if (state == NSWritingToolsCoordinatorStateInactive) { self.finished = YES; zonu_wake(); }
    complete();
}

// The same UTF-16 grapheme positions that VoiceOver sees. The input view is flipped.
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools requestsBoundingBezierPathsForRange:(NSRange)range
                      inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(NSArray<NSBezierPath *> *))complete {
    if (![self accepts:context range:range]) { complete(@[]); return; }
    NSMutableArray *paths = [NSMutableArray new];
    NSRect line = NSZeroRect;
    const Stop *points = self.stops.bytes;
    for (NSUInteger i = 0; i < self.stops.length / sizeof(Stop); i++) {
        Stop p = points[i];
        if (p.at < self.start + range.location) continue;
        if (p.at >= self.start + NSMaxRange(range) && (range.length || p.at != self.start + range.location)) break;
        if (!NSIsEmptyRect(line) && NSMinY(line) != p.y) {
            [paths addObject:[NSBezierPath bezierPathWithRect:line]];
            line = NSZeroRect;
        }
        line = NSUnionRect(line, NSMakeRect(p.x, p.y, MAX(p.width, 1), self.height));
    }
    if (!NSIsEmptyRect(line)) [paths addObject:[NSBezierPath bezierPathWithRect:line]];
    complete(paths);
}

// Limited behavior shows suggestions inside Apple's panel. No inline animations or underlines.
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools requestsUnderlinePathsForRange:(NSRange)range
                      inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(NSArray<NSBezierPath *> *))complete { complete(@[]); }
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools prepareForTextAnimation:(NSWritingToolsCoordinatorTextAnimation)animation
                       forRange:(NSRange)range inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(void))complete { complete(); }
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools requestsPreviewForTextAnimation:(NSWritingToolsCoordinatorTextAnimation)animation
                        ofRange:(NSRange)range inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(NSArray<NSTextPreview *> *))complete { complete(nil); }
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools requestsPreviewForRect:(NSRect)rect
                      inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(NSTextPreview *))complete { complete(nil); }
- (void)writingToolsCoordinator:(NSWritingToolsCoordinator *)tools finishTextAnimation:(NSWritingToolsCoordinatorTextAnimation)animation
                       forRange:(NSRange)range inContext:(NSWritingToolsCoordinatorContext *)context completion:(void (^)(void))complete { complete(); }
@end

bool zonu_writing_available(void) {
    if (@available(macOS 15.2, *)) return NSWritingToolsCoordinator.isWritingToolsAvailable;
    return false;
}

void zonu_writing_stop(void) {
    if (@available(macOS 15.2, *)) {
        ZonuWriting *old = panel;
        panel = nil;
        if (old.answer) old.answer(NO);
        old.answer = nil;
        NSView *view = old.tools.view;
        [old.tools stopWritingTools];
        if (view.writingToolsCoordinator == old.tools) view.writingToolsCoordinator = nil;
    }
}

bool zonu_writing_begin(uint64_t handle, const uint8_t *text, size_t length, uint32_t start, const Stop *points, size_t count, float height) {
    if (@available(macOS 15.2, *)) {
        UiMetalView *view = (id)NSApp.keyWindow.firstResponder;
        if (![view isKindOfClass:UiMetalView.class] || view.shellHandle != handle || view.hasMarkedText ||
            !count || !length || view.writingToolsCoordinator || !zonu_writing_available()) return false;
        ZonuWriting *p = [ZonuWriting new];
        p.selection = [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding];
        // A leading byte-order mark can disappear during conversion. The delegate
        // must account for every byte or its ranges would edit different text.
        if (!p.selection.length || [p.selection lengthOfBytesUsingEncoding:NSUTF8StringEncoding] != length ||
            start + p.selection.length > points[count - 1].at) return false;
        p.start = start;
        p.height = height;
        p.stops = [NSData dataWithBytes:points length:count * sizeof(Stop)];
        p.tools = [[NSWritingToolsCoordinator alloc] initWithDelegate:p];
        p.tools.preferredBehavior = NSWritingToolsBehaviorLimited;
        p.tools.preferredResultOptions = NSWritingToolsResultPlainText;
        view.writingToolsCoordinator = p.tools;
        panel = p;
        if (p.tools.behavior != NSWritingToolsBehaviorLimited) { zonu_writing_stop(); return false; }
        // NSApplication implements the action. An NSView with a coordinator need not implement it.
        if (![NSApp sendAction:@selector(showWritingTools:) to:nil from:view]) { zonu_writing_stop(); return false; }
        return true;
    }
    return false;
}

void zonu_writing_layout(const Stop *points, size_t count, float height) {
    if (@available(macOS 15.2, *)) {
        panel.height = height;
        panel.stops = [NSData dataWithBytes:points length:count * sizeof(Stop)];
        if (panel.context && !panel.finished) [panel.tools updateForReflowedTextInContextWithIdentifier:panel.context.identifier];
    }
}

// 0 waiting, 1 ended, 2 select, 3 + byte count replace. A split surrogate fails UTF-8 conversion.
uint64_t zonu_writing_take(uint64_t *from, uint64_t *to, uint8_t *out, size_t size) {
    if (@available(macOS 15.2, *)) {
        ZonuWriting *p = panel;
        UiMetalView *view = (id)p.tools.view;
        // Closing the panel can overtake the change that was accepted in it. That one still counts.
        if (!view.window.visible || view.hasMarkedText || (p.finished && !p.answer) || view.writingToolsCoordinator != p.tools) return 1;
        if (!p.answer) return 0;
        NSData *before = [[p.selection substringToIndex:p.range.location] dataUsingEncoding:NSUTF8StringEncoding];
        NSData *inside = [[p.selection substringWithRange:p.range] dataUsingEncoding:NSUTF8StringEncoding];
        if (!before || !inside) return 1;
        *from = before.length;
        *to = before.length + inside.length;
        if (!p.bytes) return 2;
        if (size && size == p.bytes.length) [p.bytes getBytes:out length:size];
        return 3 + p.bytes.length;
    }
    return 1;
}

void zonu_writing_done(void) {
    if (@available(macOS 15.2, *)) {
        void (^reply)(BOOL) = panel.answer;
        panel.answer = nil;
        panel.bytes = nil;
        if (reply) reply(YES);
    }
}
