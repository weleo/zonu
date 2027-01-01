// The Metal view isn't an NSTextView. Ask AppKit about only the supplied slice,
// return UTF-8 offsets and never call back into an editing or drawing turn.
#import <AppKit/AppKit.h>
#import <AVFAudio/AVFAudio.h>

void zonu_wake(void);

static NSString *string(const uint8_t *p, size_t n) {
    // NSString treats a leading U+FEFF as a byte-order mark, even in the middle
    // of a document. Keep it as text so byte offsets and transformations agree.
    NSString *value = [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding];
    if (n >= 3 && !memcmp(p, "\xef\xbb\xbf", 3) && [value lengthOfBytesUsingEncoding:NSUTF8StringEncoding] != n)
        return [@"\uFEFF" stringByAppendingString:value];
    return value;
}

enum { Spelling = 1, Grammar = 2, Correction = 4, Quotes = 8, Dashes = 16, Replacements = 32 };
static const NSTextCheckingTypes checks[] = {
    NSTextCheckingTypeSpelling, NSTextCheckingTypeGrammar, NSTextCheckingTypeCorrection,
    NSTextCheckingTypeQuote, NSTextCheckingTypeDash, NSTextCheckingTypeReplacement
};

uint64_t zonu_spell_defaults(void) {
    return Spelling | (NSSpellChecker.automaticSpellingCorrectionEnabled ? Correction : 0)
        | (NSSpellChecker.automaticQuoteSubstitutionEnabled ? Quotes : 0)
        | (NSSpellChecker.automaticDashSubstitutionEnabled ? Dashes : 0)
        | (NSSpellChecker.automaticTextReplacementEnabled ? Replacements : 0);
}

uint64_t zonu_spell_document(void) { return NSSpellChecker.uniqueSpellDocumentTag; }

// AppKit may call the completion handler on any queue. Blood consumes one
// complete reply at a time on the main thread, first asking for the size.
static NSMutableArray<NSData *> *waiting;
static void sendReply(NSDictionary *reply) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:reply options:0 error:nil];
    if (!data) return;
    @synchronized (NSSpellChecker.class) {
        if (!waiting) waiting = [NSMutableArray new];
        [waiting addObject:data];
    }
    zonu_wake();
}

uint64_t zonu_spell_take(uint8_t *out, size_t room) {
    @synchronized (NSSpellChecker.class) {
        NSData *data = waiting.firstObject;
        if (data && data.length <= room) {
            [data getBytes:out length:data.length];
            [waiting removeObjectAtIndex:0];
        }
        return data.length;
    }
}

static BOOL fits(NSRange r, NSUInteger n) { return r.location <= n && r.length <= n - r.location; }

// One pass, including for a long pasted paragraph with many mistakes. An offset
// in the middle of a surrogate pair can never be an endpoint of an edit.
static NSArray *hits(NSArray<NSTextCheckingResult *> *results, NSData *source, NSUInteger length, NSString *language) {
    if (!results.count) return @[];
    const uint8_t *bytes = source.bytes;
    NSMutableData *map = [NSMutableData dataWithLength:(source.length + 1) * sizeof(NSUInteger)];
    NSUInteger *offset = map.mutableBytes;
    NSUInteger j = 0;
    for (NSUInteger i = 0; i < source.length; ++i) {
        if ((bytes[i] & 0xc0) == 0x80) continue;
        offset[j++] = i;
        if (bytes[i] >= 0xf0) offset[j++] = NSNotFound;
    }
    if (j != length) return @[];
    offset[length] = source.length;
    NSMutableArray *found = [NSMutableArray new];
    for (NSTextCheckingResult *result in results) {
        NSRange sentence = result.range;
        if (!fits(sentence, length)) continue;
        unsigned kind = 0;
        for (unsigned i = 0; i < sizeof checks / sizeof *checks; ++i)
            if (result.resultType == checks[i]) kind = 1u << i;
        if (!kind) continue;
        for (NSDictionary *detail in kind == Grammar ? result.grammarDetails : @[@{}]) {
            NSRange range = sentence;
            if (detail[NSGrammarRange]) {
                range = [detail[NSGrammarRange] rangeValue];
                if (!fits(range, sentence.length)) continue;
                range.location += sentence.location;
            }
            NSUInteger start = offset[range.location], end = offset[NSMaxRange(range)];
            if (start >= end || end == NSNotFound) continue;
            NSMutableDictionary *hit = [@{@"from": @(start), @"to": @(end), @"kind": @(kind)} mutableCopy];
            if (kind == Spelling) hit[@"language"] = language;
            else if (kind == Grammar) {
                hit[@"guesses"] = detail[NSGrammarCorrections];
                hit[@"description"] = detail[NSGrammarUserDescription];
            } else hit[@"replacement"] = result.replacementString;
            [found addObject:hit];
        }
    }
    return found;
}

void zonu_spell_request(uint64_t tag, uint64_t token, const uint8_t *p, size_t n, uint64_t flags,
                        const uint8_t *lang, size_t size) {
    @autoreleasepool {
        NSData *source = [NSData dataWithBytes:p length:n];
        NSString *text = string(p, n);
        NSSpellChecker *checker = NSSpellChecker.sharedSpellChecker;
        NSString *language = string(lang, size);
        NSMutableDictionary *options = [NSMutableDictionary new];
        NSTextCheckingTypes types = 0;
        for (unsigned i = 0; i < sizeof checks / sizeof *checks; ++i)
            if (flags & (1u << i)) types |= checks[i];
        if (language.length) {
            options[NSTextCheckingOrthographyKey] = [NSOrthography defaultOrthographyForLanguage:language];
            if (flags & Quotes) options[NSTextCheckingQuotesKey] = [checker userQuotesArrayForLanguage:language];
        } else types |= NSTextCheckingTypeOrthography;
        NSUInteger length = text.length;
        [checker requestCheckingOfString:text range:NSMakeRange(0, length) types:types options:options
            inSpellDocumentWithTag:tag completionHandler:^(NSInteger, NSArray *results, NSOrthography *ortho, NSInteger) {
                @autoreleasepool {
                    NSString *locale = language.length ? language : ortho.dominantLanguage;
                    sendReply(@{@"token": @(token), @"hits": hits(results, source, length, locale)});
                }
            }];
    }
}

// Only explicit menu actions ask for these answers, consumed synchronously.
static NSData *answer;
void zonu_spell_read(uint8_t *out, size_t room) {
    if (answer.length == room) [answer getBytes:out length:room];
    answer = nil;
}

uint64_t zonu_spell_guesses(const uint8_t *p, size_t n, const uint8_t *lang, size_t size, uint64_t tag) {
    @autoreleasepool {
        NSString *word = string(p, n);
        NSArray *items = [NSSpellChecker.sharedSpellChecker guessesForWordRange:NSMakeRange(0, word.length)
            inString:word language:size ? string(lang, size) : nil inSpellDocumentWithTag:tag];
        answer = [NSJSONSerialization dataWithJSONObject:items ?: @[] options:0 error:nil];
        return answer.length;
    }
}

uint64_t zonu_spell_transform(const uint8_t *p, size_t n, uint64_t mode) {
    @autoreleasepool {
        NSString *text = string(p, n);
        if (mode == 1) text = text.localizedUppercaseString;
        if (mode == 2) text = text.localizedLowercaseString;
        if (mode == 3) text = text.localizedCapitalizedString;
        answer = [text dataUsingEncoding:NSUTF8StringEncoding];
        return answer.length;
    }
}

void zonu_spell_word(uint64_t tag, const uint8_t *p, size_t n, uint32_t learn) {
    @autoreleasepool {
        if (learn) [NSSpellChecker.sharedSpellChecker learnWord:string(p, n)];
        else [NSSpellChecker.sharedSpellChecker ignoreWord:string(p, n) inSpellDocumentWithTag:tag];
    }
}

// The spelling panel sends actions down the main window's responder chain.
// Its selection may be out of date by the time Blood sees the action.
@interface ZonuSpelling : NSResponder <NSChangeSpelling, NSIgnoreMisspelledWords>
@property(weak) NSWindow *window;
@property uint64_t token, tag;
@end
@implementation ZonuSpelling
- (void)checkSpelling:(id)sender { sendReply(@{@"token": @(_token), @"action": @"next"}); }
- (void)ignoreSpelling:(id)sender { sendReply(@{@"token": @(_token), @"action": @"ignore", @"text": [sender stringValue]}); }
- (void)changeSpelling:(id)sender {
    NSString *word = [[sender selectedCell] stringValue];
    if (word.length) sendReply(@{@"token": @(_token), @"action": @"replace", @"text": word});
}
- (NSInteger)spellCheckerDocumentTag { return _tag; }
@end

static ZonuSpelling *target;
static BOOL panelOpened;
static void detach(void) {
    if (target && target.window.nextResponder == target) target.window.nextResponder = target.nextResponder;
    target = nil;
}

void zonu_spell_panel(uint64_t tag, uint64_t token, const uint8_t *p, size_t n, uint32_t show) {
    @autoreleasepool {
        if (!show && !target && !panelOpened) return;
        NSSpellChecker *checker = NSSpellChecker.sharedSpellChecker;
        if (!show && !checker.spellingPanel.visible) { panelOpened = NO; detach(); return; }
        NSWindow *window = NSApp.mainWindow;
        if (!window) return;
        if (window != target.window) {
            detach();
            target = [ZonuSpelling new];
            target.window = window;
            target.nextResponder = window.nextResponder;
            window.nextResponder = target;
        }
        target.tag = tag;
        target.token = token;
        [checker updateSpellingPanelWithMisspelledWord:string(p, n)];
        if (show) { panelOpened = YES; [checker.spellingPanel orderFront:nil]; }
    }
}

void zonu_spell_close(uint64_t tag) {
    @autoreleasepool {
        if (target && target.tag == tag) {
            detach();
            [NSSpellChecker.sharedSpellChecker setWordFieldStringValue:@""];
        }
        [NSSpellChecker.sharedSpellChecker closeSpellDocumentWithTag:tag];
    }
}

void zonu_spell_speak(const uint8_t *p, size_t n) {
    @autoreleasepool {
        static AVSpeechSynthesizer *speaker;
        [speaker stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
        if (!n) return;
        if (!speaker) speaker = [AVSpeechSynthesizer new];
        [speaker speakUtterance:[AVSpeechUtterance speechUtteranceWithString:string(p, n)]];
    }
}
