// Included by access.m. The note is drawn by Blood, without an NSTextView.
// Each stop marks the start of a whole grapheme at a UTF-16 offset. The last
// one is the caret at the end, on its own line after a final newline.
typedef struct { uint32_t at; float x, y, width; } AXStop;
_Static_assert(sizeof(AXStop) == 16, "zonu.note.AXStop");

static BOOL noteQuery(SEL sel) {
    return sel == @selector(accessibilityLineForIndex:) || sel == @selector(accessibilityRangeForLine:) ||
           sel == @selector(accessibilityRangeForPosition:) || sel == @selector(accessibilityRangeForIndex:) ||
           sel == @selector(accessibilityFrameForRange:) || sel == @selector(accessibilityInsertionPointLineNumber) ||
           sel == @selector(accessibilityVisibleCharacterRange) || sel == @selector(accessibilityAttributedStringForRange:);
}

static void setNoteLines(ZonuElement *el, const AXStop *stops, size_t count, float height) {
    el.lineHeight = height;
    el.stops = count && height > 0 && stops[count - 1].at == el.accessibilityNumberOfCharacters
        ? [NSData dataWithBytes:stops length:count * sizeof(AXStop)] : nil;
}

// Binary search for the grapheme containing the index, or the start of a line.
// Work in the document even when only part of the paper is on screen.
static NSUInteger stopAt(ZonuElement *el, NSInteger index) {
    const AXStop *s = el.stops.bytes;
    NSUInteger lo = 0, hi = el.stops.length / sizeof(AXStop);
    if (!hi || index < 0 || index > s[hi - 1].at) return NSNotFound;
    while (lo + 1 < hi) {
        NSUInteger mid = lo + (hi - lo) / 2;
        if (s[mid].at <= index) lo = mid;
        else hi = mid;
    }
    return lo;
}

static NSUInteger firstAtY(ZonuElement *el, CGFloat y) {
    const AXStop *s = el.stops.bytes;
    NSUInteger lo = 0, hi = el.stops.length / sizeof(AXStop);
    while (lo < hi) {
        NSUInteger mid = lo + (hi - lo) / 2;
        if (s[mid].y < y) lo = mid + 1;
        else hi = mid;
    }
    return lo;
}

@implementation ZonuElement (Note)
// So that reading a line says which words are a link.
- (NSAttributedString *)accessibilityAttributedStringForRange:(NSRange)range {
    NSString *part = [self accessibilityStringForRange:range];
    if (!part) return nil;
    NSMutableAttributedString *text = [[NSMutableAttributedString alloc] initWithString:part];
    for (ZonuElement *link in self.accessibilityChildren) {
        NSRange r = NSIntersectionRange(link.selection, range);
        if (link.kind != Link || !r.length) continue;
        [text addAttribute:NSAccessibilityLinkTextAttribute value:link range:NSMakeRange(r.location - range.location, r.length)];
    }
    return text;
}
- (NSInteger)accessibilityLineForIndex:(NSInteger)index {
    NSUInteger i = stopAt(self, index);
    if (i == NSNotFound) return NSNotFound;
    const AXStop *s = self.stops.bytes;
    return lround((s[i].y - s[0].y) / self.lineHeight);
}
- (NSInteger)accessibilityInsertionPointLineNumber {
    return [self accessibilityLineForIndex:self.selection.location];
}
- (NSRange)accessibilityRangeForLine:(NSInteger)line {
    if (line < 0 || !self.stops.length) return NSMakeRange(NSNotFound, 0);
    const AXStop *s = self.stops.bytes;
    // Look halfway between adjacent rows to tolerate fractional scroll offsets.
    CGFloat y = s[0].y + (line - 0.5) * self.lineHeight;
    NSUInteger start = firstAtY(self, y), end = firstAtY(self, y + self.lineHeight);
    if (start == end) return NSMakeRange(NSNotFound, 0);
    NSUInteger last = self.stops.length / sizeof(AXStop) - 1;
    return NSMakeRange(s[start].at, s[MIN(end, last)].at - s[start].at);
}
- (NSRange)accessibilityRangeForIndex:(NSInteger)index {
    NSUInteger i = stopAt(self, index);
    if (i == NSNotFound) return NSMakeRange(NSNotFound, 0);
    const AXStop *s = self.stops.bytes;
    return NSMakeRange(s[i].at, i + 1 < self.stops.length / sizeof(AXStop) ? s[i+1].at - s[i].at : 0);
}
- (NSRange)accessibilityVisibleCharacterRange {
    if (!self.stops.length) return NSMakeRange(NSNotFound, 0);
    const AXStop *s = self.stops.bytes;
    NSUInteger last = self.stops.length / sizeof(AXStop) - 1;
    NSUInteger start = MIN(last, firstAtY(self, nextafter(NSMinY(self.box) - self.lineHeight, INFINITY)));
    NSUInteger end = MIN(last, firstAtY(self, NSMaxY(self.box)));
    return NSMakeRange(s[start].at, s[end].at - s[start].at);
}
- (NSRange)accessibilityRangeForPosition:(NSPoint)point {
    NSPoint p = [self.surface.input convertPoint:[self.surface.window convertPointFromScreen:point] fromView:nil];
    const AXStop *s = self.stops.bytes;
    NSUInteger n = self.stops.length / sizeof(AXStop);
    if (!n || !NSPointInRect(p, self.box)) return NSMakeRange(NSNotFound, 0);
    NSInteger row = MAX(0, (NSInteger)floor((p.y - s[0].y) / self.lineHeight));
    NSUInteger i = firstAtY(self, s[0].y + (row - 0.5) * self.lineHeight);
    if (i == n) return NSMakeRange(s[n - 1].at, 0);
    while (i + 1 < n && s[i + 1].y == s[i].y && p.x >= s[i + 1].x) i++;
    return [self accessibilityRangeForIndex:s[i].at];
}
- (NSRect)accessibilityFrameForRange:(NSRange)range {
    NSUInteger i = stopAt(self, range.location);
    if (i == NSNotFound || range.length > self.accessibilityNumberOfCharacters - range.location) return NSZeroRect;
    const AXStop *s = self.stops.bytes;
    NSRect frame = NSZeroRect;
    do {
        CGFloat width = range.length ? MAX(1, s[i].width) : 1;
        frame = NSUnionRect(frame, NSMakeRect(s[i].x, s[i].y, width, self.lineHeight));
        i++;
    } while (i < self.stops.length / sizeof(AXStop) && s[i].at < NSMaxRange(range));
    return [self.surface.window convertRectToScreen:[self.surface.input convertRect:frame toView:nil]];
}
@end
