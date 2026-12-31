// What the app in front shows, for Quick Add with a link: a page, messages or files. core/capture.blood decides what of
// it may stand in a note. The questions go out from a thread of their own, so a slow app or macOS asking for permission
// never holds up the window. A build with the hardened runtime needs the entitlement for Apple events before macOS asks
// at all. Until then every question ends as refused, and Quick Add opens without a link.
#import <AppKit/AppKit.h>

void zonu_wake(void);

// All questions to one app together. The panel opens without waiting for them.
static const NSTimeInterval patience = 0.5;
static const NSUInteger most = 100, longest = 8192;

// Main thread only.
static NSMutableArray<NSData *> *answers;
static uint64_t current;
static BOOL answered;
static int busy;

static void answer(uint64_t turn, NSString *status, NSString *app, NSArray *items) {
    if (app.length > 1000) app = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"status": status, @"app": app ?: @"", @"items": items ?: @[]} options:0 error:NULL];
    // Malformed Unicode must end the request too.
    if (!data) data = [@"{}" dataUsingEncoding:NSUTF8StringEncoding];
    dispatch_async(dispatch_get_main_queue(), ^{
        // Called again since, or the last word about this one has been said.
        if (turn != current || answered) return;
        answered = ![status isEqualToString:@"Asking"];
        [answers addObject:data];
        zonu_wake();
    });
}

// `code` of what `from` names, or of the app itself.
static NSAppleEventDescriptor *property(NSAppleEventDescriptor *from, OSType code) {
    NSAppleEventDescriptor *it = [NSAppleEventDescriptor recordDescriptor];
    [it setDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:cProperty] forKeyword:keyAEDesiredClass];
    [it setDescriptor:from ?: NSAppleEventDescriptor.nullDescriptor forKeyword:keyAEContainer];
    [it setDescriptor:[NSAppleEventDescriptor descriptorWithEnumCode:formPropertyID] forKeyword:keyAEKeyForm];
    [it setDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:code] forKeyword:keyAEKeyData];
    return [it coerceToDescriptorType:typeObjectSpecifier];
}

// The foremost window or document.
static NSAppleEventDescriptor *first(OSType kind) {
    NSAppleEventDescriptor *it = [NSAppleEventDescriptor recordDescriptor];
    [it setDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:kind] forKeyword:keyAEDesiredClass];
    [it setDescriptor:NSAppleEventDescriptor.nullDescriptor forKeyword:keyAEContainer];
    [it setDescriptor:[NSAppleEventDescriptor descriptorWithEnumCode:formAbsolutePosition] forKeyword:keyAEKeyForm];
    [it setDescriptor:[NSAppleEventDescriptor descriptorWithInt32:1] forKeyword:keyAEKeyData];
    return [it coerceToDescriptorType:typeObjectSpecifier];
}

typedef struct { pid_t pid; NSTimeInterval end; } Asked;

static NSAppleEventDescriptor *get(Asked who, NSAppleEventDescriptor *what, OSType as) {
    NSTimeInterval left = who.end - NSProcessInfo.processInfo.systemUptime;
    if (left <= 0 || !what) return nil;
    NSAppleEventDescriptor *event = [NSAppleEventDescriptor appleEventWithEventClass:kAECoreSuite eventID:kAEGetData
        targetDescriptor:[NSAppleEventDescriptor descriptorWithProcessIdentifier:who.pid] returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [event setParamDescriptor:what forKeyword:keyDirectObject];
    if (as) [event setParamDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:as] forKeyword:keyAERequestedType];
    NSAppleEventDescriptor *reply = [event sendEventWithOptions:NSAppleEventSendWaitForReply | NSAppleEventSendNeverInteract | NSAppleEventSendDontRecord timeout:left error:NULL];
    if ([reply paramDescriptorForKeyword:keyErrorNumber].int32Value) return nil;
    return [reply paramDescriptorForKeyword:keyDirectObject];
}

// Text of any length comes back. A title is cut here and an address that long is none.
static NSString *text(NSAppleEventDescriptor *it) {
    NSString *s = it.stringValue;
    return s.length ? s : nil;
}

static NSDictionary *item(NSString *url, NSString *title) {
    if (!url.length || url.length > longest) return nil;
    if (title.length > 1000) title = [title substringToIndex:[title rangeOfComposedCharacterSequenceAtIndex:1000].location];
    return @{@"url": url, @"title": title ?: @""};
}

// An answer is one thing or a list of them.
static NSArray<NSAppleEventDescriptor *> *each(NSAppleEventDescriptor *it) {
    if (!it || it.descriptorType == typeNull) return @[];
    if (it.descriptorType != typeAEList) return @[it];
    NSMutableArray *all = [NSMutableArray new];
    for (NSInteger i = 1; i <= it.numberOfItems && all.count < most; i++) {
        NSAppleEventDescriptor *one = [it descriptorAtIndex:i];
        if (one) [all addObject:one];
    }
    return all;
}

static void add(NSMutableArray *to, NSDictionary *one) { if (one) [to addObject:one]; }

// NSURL can silently fix malformed escapes, controls and spaces. Never give the note a repaired address.
static NSURL *file_url(NSAppleEventDescriptor *one) {
    if (one.descriptorType == typeFileURL && one.data.length > longest) return nil;
    NSURL *file = one.fileURLValue;
    if (!file.isFileURL) return nil;
    if (one.descriptorType == typeFileURL && ![one.data isEqual:[file.absoluteString dataUsingEncoding:NSUTF8StringEncoding]]) return nil;
    return file;
}

static void add_file(NSMutableArray *to, NSURL *file) {
    // The Finder's stand-ins for files by number lead nowhere tomorrow.
    if (file.isFileReferenceURL) file = file.filePathURL;
    add(to, item(file.absoluteString, file.lastPathComponent));
}

static NSArray *page(Asked who, NSAppleEventDescriptor *tab, OSType address) {
    NSMutableArray *found = [NSMutableArray new];
    NSString *url = text(get(who, property(tab, address), 0));
    if (url) add(found, item(url, text(get(who, property(tab, pName), 0))));
    return found;
}

static NSArray *messages(Asked who) {
    NSMutableArray *found = [NSMutableArray new];
    NSMutableCharacterSet *plain = [NSMutableCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~"];
    for (NSAppleEventDescriptor *one in each(get(who, property(nil, 'slct'), 0))) {
        if (one.descriptorType != typeObjectSpecifier) continue;
        NSString *message = text(get(who, property(one, 'meid'), 0));
        if (message.length > longest) continue;
        NSString *name = [message stringByAddingPercentEncodingWithAllowedCharacters:plain];
        if (name) add(found, item([NSString stringWithFormat:@"message://%%3C%@%%3E", name], text(get(who, property(one, 'subj'), 0))));
    }
    return found;
}

static NSArray *files(Asked who) {
    NSMutableArray *found = [NSMutableArray new];
    for (NSAppleEventDescriptor *one in each(get(who, property(nil, 'sele'), 'alst'))) add_file(found, file_url(one));
    return found;
}

// What Apple's own scripting for documents has: a file, or the path to it.
static NSArray *document(Asked who) {
    NSMutableArray *found = [NSMutableArray new];
    NSAppleEventDescriptor *it = first(cDocument);
    NSURL *file = file_url(get(who, property(it, 'file'), 0));
    if (!file) {
        NSString *path = text(get(who, property(it, 'ppth'), 0));
        if (path.length <= longest && [path hasPrefix:@"/"]) file = [NSURL fileURLWithPath:path isDirectory:NO];
    }
    if (file.isFileURL) add_file(found, file);
    return found;
}

static NSArray *look(Asked who, NSString *app) {
    NSString *id = app.lowercaseString;
    if ([id hasPrefix:@"com.apple.safari"]) return page(who, first(cDocument), 'pURL');
    // Chrome and everything built on it understand the same words.
    for (NSString *one in @[@"com.google.chrome", @"org.chromium.", @"com.brave.browser", @"com.microsoft.edgemac", @"com.vivaldi.",
                            @"com.operasoftware.", @"company.thebrowser.", @"ai.perplexity.comet"])
        if ([id hasPrefix:one]) return page(who, property(first(cWindow), 'acTa'), 'URL ');
    if ([id isEqualToString:@"com.apple.mail"]) return messages(who);
    if ([id isEqualToString:@"com.apple.finder"]) return files(who);
    return document(who);
}

static BOOL scriptable(NSRunningApplication *app) {
    NSURL *url = app.bundleURL;
    if (!url) return NO;
    NSDictionary *info = [NSBundle bundleWithURL:url].infoDictionary;
    id on = info[@"NSAppleScriptEnabled"];
    // Some write it as a word.
    return info[@"OSAScriptingDefinition"] || ([on respondsToSelector:@selector(boolValue)] && [on boolValue]);
}

// macOS remembers the answer for each app. While it asks, this waits for the person.
static OSStatus allowed(pid_t pid, BOOL ask) {
    NSAppleEventDescriptor *who = [NSAppleEventDescriptor descriptorWithProcessIdentifier:pid];
    return AEDeterminePermissionToAutomateTarget(who.aeDesc, typeWildCard, typeWildCard, ask);
}

// Asks the app that is in front at this moment.
void zonu_front_ask(void) {
    answers = [NSMutableArray new];
    answered = NO;
    uint64_t turn = ++current;
    NSRunningApplication *app = NSWorkspace.sharedWorkspace.frontmostApplication;
    NSString *name = app.localizedName, *id = app.bundleIdentifier;
    pid_t pid = app.processIdentifier;
    // Questions that macOS or a stuck app still holds on to don't pile up.
    if (!app || !id || pid <= 0 || pid == getpid() || busy >= 4) { answer(turn, @"Nothing", name, nil); return; }
    busy++;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            OSStatus may = scriptable(app) ? allowed(pid, NO) : errAENoSuchObject;
            if (may == errAEEventWouldRequireUserConsent) {
                answer(turn, @"Asking", name, nil);
                may = allowed(pid, YES);
            }
            if (may == errAEEventNotPermitted) answer(turn, @"Denied", name, nil);
            else {
                Asked who = { pid, NSProcessInfo.processInfo.systemUptime + patience };
                NSArray *found = may == noErr ? look(who, id) : nil;
                answer(turn, found.count ? @"Found" : @"Nothing", name, found);
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{ busy--; });
    });
}

// Quick Add was put away. Whatever still comes is of no use.
void zonu_front_forget(void) {
    current++;
    answers = nil;
}

// Copies the next answer and forgets it. Without enough room it only says how much it needs.
uint64_t zonu_front_take(uint8_t *out, size_t room) {
    NSData *next = answers.firstObject;
    if (!next || room < next.length) return next.length;
    [next getBytes:out length:next.length];
    [answers removeObjectAtIndex:0];
    return next.length;
}
