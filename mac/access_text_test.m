// Exercise the real window's coordinate conversion and the bridge's UTF-16 ranges.
static void testNoteLines(ZonuElement *area) {
    require(area && area.stops.length && [area isAccessibilitySelectorAllowed:@selector(accessibilityLineForIndex:)]);
    require([area accessibilityLineForIndex:0] == 0);
    require(!NSIsEmptyRect([area accessibilityFrameForRange:NSMakeRange(0, 0)]));

    // Use a separate element for a hard break, a soft wrap and an empty last line.
    ZonuElement *note = [ZonuElement new];
    note.kind = Area;
    note.surface = area.surface;
    note.box = NSMakeRect(30, 30, 100, 100);
    note.accessibilityValue = @"😀\ne\u0301x\n";
    note.selection = NSMakeRange(5, 0);
    AXStop stops[] = {{0, 33, 31, 12}, {2, 45, 31, 0}, {3, 33, 55, 7},
                      {5, 33, 79, 7}, {6, 40, 79, 0}, {7, 33, 103, 0}};
    setNoteLines(note, stops, sizeof(stops) / sizeof(*stops), 24);
    require([note accessibilityLineForIndex:1] == 0 && [note accessibilityLineForIndex:3] == 1);
    require(note.accessibilityInsertionPointLineNumber == 2);
    require(NSEqualRanges([note accessibilityRangeForIndex:1], NSMakeRange(0, 2)));
    require(NSEqualRanges([note accessibilityRangeForLine:0], NSMakeRange(0, 3)));
    require(NSEqualRanges([note accessibilityRangeForLine:1], NSMakeRange(3, 2)));
    require(NSEqualRanges([note accessibilityRangeForLine:2], NSMakeRange(5, 2)));
    require(NSEqualRanges([note accessibilityRangeForLine:3], NSMakeRange(7, 0)));
    require([note accessibilityRangeForLine:4].location == NSNotFound);
    require([note accessibilityLineForIndex:-1] == NSNotFound);
    require([note accessibilityLineForIndex:8] == NSNotFound);
    require(NSIsEmptyRect([note accessibilityFrameForRange:NSMakeRange(1, NSUIntegerMax)]));
    NSRect f = [note accessibilityFrameForRange:NSMakeRange(3, 2)];
    require(NSHeight(f) == 24 && NSWidth(f) == 7);
    require(NSEqualRanges([note accessibilityRangeForPosition:NSMakePoint(NSMidX(f), NSMidY(f))], NSMakeRange(3, 2)));
    require(NSHeight([note accessibilityFrameForRange:NSMakeRange(0, 7)]) == 72);
    note.box = NSMakeRect(30, 55, 100, 24);
    require(NSEqualRanges(note.accessibilityVisibleCharacterRange, NSMakeRange(3, 2)));

    // Reading the note says which words are a link, also in a part of them.
    ZonuElement *link = [ZonuElement new];
    link.kind = Link;
    link.selection = NSMakeRange(3, 3);
    note.accessibilityChildren = @[link];
    NSRange at;
    NSAttributedString *read = [note accessibilityAttributedStringForRange:NSMakeRange(0, 5)];
    require([read attribute:NSAccessibilityLinkTextAttribute atIndex:4 effectiveRange:&at] == link && NSEqualRanges(at, NSMakeRange(3, 2)));
    require(![read attribute:NSAccessibilityLinkTextAttribute atIndex:0 effectiveRange:NULL]);
    require(![note accessibilityAttributedStringForRange:NSMakeRange(6, 9)]);
    require([link isAccessibilitySelectorAllowed:@selector(accessibilityPerformPress)]);
}
