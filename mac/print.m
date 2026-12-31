// The Mac's print dialog for a page of RTF. Nothing else on macOS shows it.
#import <AppKit/AppKit.h>

static NSSize across(NSPrintInfo *info) { return NSMakeSize(info.paperSize.width - info.leftMargin - info.rightMargin, 1); }

@interface ZonuPage : NSTextView
@property(copy) NSString *name;
@property NSUInteger pages;
@end

@implementation ZonuPage
// As wide as the paper, also after another paper or direction was picked in the dialog. Whatever
// keeps away from the right edge, as notes do, gets two thirds of that.
- (BOOL)knowsPageRange:(NSRangePointer)range {
    NSPrintInfo *info = NSPrintOperation.currentOperation.printInfo;
    if (info) [self setFrameSize:across(info)];
    NSTextStorage *text = self.textStorage;
    [text beginEditing];
    [text enumerateAttribute:NSParagraphStyleAttributeName inRange:NSMakeRange(0, text.length) options:0
                  usingBlock:^(NSParagraphStyle *style, NSRange at, BOOL *stop) {
        if (style.tailIndent == 0) return;
        NSMutableParagraphStyle *narrow = [style mutableCopy];
        narrow.tailIndent = -self.frame.size.width / 3;
        [text addAttribute:NSParagraphStyleAttributeName value:narrow range:at];
    }];
    [text endEditing];
    [self.layoutManager ensureLayoutForTextContainer:self.textContainer];
    [self sizeToFit];
    BOOL known = [super knowsPageRange:range];
    if (known && range) self.pages = NSMaxRange(*range) - 1;
    return known;
}

static NSAttributedString *small(NSString *words) {
    NSMutableParagraphStyle *middle = [NSMutableParagraphStyle new];
    middle.alignment = NSTextAlignmentCenter;
    middle.lineBreakMode = NSLineBreakByTruncatingTail;
    return [[NSAttributedString alloc] initWithString:words attributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:9], NSForegroundColorAttributeName: NSColor.darkGrayColor, NSParagraphStyleAttributeName: middle}];
}

// The first page starts with the title itself.
- (NSAttributedString *)pageHeader {
    return small(NSPrintOperation.currentOperation.currentPage > 1 ? self.name : @"");
}
- (NSAttributedString *)pageFooter {
    NSPrintOperation *job = NSPrintOperation.currentOperation;
    return small([NSString stringWithFormat:@"%ld / %lu", (long)job.currentPage, (unsigned long)self.pages]);
}
@end

// With a `file` the pages go there as a PDF, without a dialog and without a printer.
// Returns 0 if `rtf` makes no sense or a file job fails. Main thread only.
uint32_t zonu_print(const uint8_t *rtf, size_t rtf_len, const uint8_t *title, size_t title_len, const uint8_t *file, size_t file_len) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSAttributedString *text = [[NSAttributedString alloc] initWithRTF:[NSData dataWithBytes:rtf length:rtf_len] documentAttributes:nil];
        if (!text.length) return 0;
        NSPrintInfo *info = [NSPrintInfo.sharedPrintInfo copy];
        info.topMargin = info.bottomMargin = info.leftMargin = info.rightMargin = 56;
        info.verticallyCentered = NO;
        info.horizontallyCentered = NO;
        info.dictionary[NSPrintHeaderAndFooter] = @YES;
        ZonuPage *page = [[ZonuPage alloc] initWithFrame:(NSRect){NSZeroPoint, across(info)}];
        page.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        page.textContainer.lineFragmentPadding = 0;
        page.textContainerInset = NSZeroSize;
        [page.textStorage setAttributedString:text];
        page.name = [[NSString alloc] initWithBytes:title length:title_len encoding:NSUTF8StringEncoding];
        if (file_len) {
            info.jobDisposition = NSPrintSaveJob;
            NSString *path = [[NSString alloc] initWithBytes:file length:file_len encoding:NSUTF8StringEncoding];
            info.dictionary[NSPrintJobSavingURL] = [NSURL fileURLWithPath:path];
        }
        NSPrintOperation *job = [NSPrintOperation printOperationWithView:page printInfo:info];
        job.jobTitle = page.name;
        job.showsPrintPanel = job.showsProgressPanel = !file_len;
        // The dialog handles its own errors. Cancel also returns NO, but a file job has no dialog.
        BOOL success = [job runOperation];
        return success || !file_len;
    }
}
