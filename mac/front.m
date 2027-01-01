// What the app in front shows, for Quick Add with a link: a page, messages or files. core/capture.blood decides what of
// it may stand in a note. The questions go out from a thread of their own, so a slow app or macOS asking for permission
// never holds up the window. A build with the hardened runtime needs the entitlement for Apple events before macOS asks
// at all. Until then every question ends as refused, and Quick Add opens without a link.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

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

static NSAppleEventDescriptor *request(Asked who, OSType suite, OSType verb, NSAppleEventDescriptor *what, OSType as) {
    NSTimeInterval left = who.end - NSProcessInfo.processInfo.systemUptime;
    if (left < 0.001) return nil;
    NSAppleEventDescriptor *event = [NSAppleEventDescriptor appleEventWithEventClass:suite eventID:verb
        targetDescriptor:[NSAppleEventDescriptor descriptorWithProcessIdentifier:who.pid] returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    if (what) [event setParamDescriptor:what forKeyword:keyDirectObject];
    if (as) [event setParamDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:as] forKeyword:keyAERequestedType];
    NSAppleEventDescriptor *reply = [event sendEventWithOptions:NSAppleEventSendWaitForReply | NSAppleEventSendNeverInteract | NSAppleEventSendDontRecord timeout:left error:NULL];
    if ([reply paramDescriptorForKeyword:keyErrorNumber].int32Value) return nil;
    return [reply paramDescriptorForKeyword:keyDirectObject];
}

static NSAppleEventDescriptor *get(Asked who, NSAppleEventDescriptor *what, OSType as) {
    return what ? request(who, kAECoreSuite, kAEGetData, what, as) : nil;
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

static NSArray *quoted(NSDictionary *one, NSString *selection) {
    if (!selection.length) return @[one];
    NSMutableDictionary *out = one.mutableCopy;
    out[@"selected"] = selection.length <= longest ? selection : [selection substringToIndex:[selection rangeOfComposedCharacterSequenceAtIndex:longest].location];
    return @[out];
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

// Only read Accessibility attributes when access is already granted. Each call shares
// the deadline for this one PID, including the optional quotation.
static id attribute(Asked who, id element, NSString *key) {
    AXUIElementRef ref = (__bridge AXUIElementRef)element;
    float left = who.end - NSProcessInfo.processInfo.systemUptime;
    pid_t pid;
    if (left < 0.001 || !ref || CFGetTypeID(ref) != AXUIElementGetTypeID() ||
        AXUIElementGetPid(ref, &pid) || pid != who.pid || AXUIElementSetMessagingTimeout(ref, left)) return nil;
    CFTypeRef value = NULL;
    if (AXUIElementCopyAttributeValue(ref, (__bridge CFStringRef)key, &value)) return nil;
    return CFBridgingRelease(value);
}

static NSString *string(id value) {
    if ([value isKindOfClass:NSURL.class]) return [value absoluteString];
    return [value isKindOfClass:NSString.class] ? value : nil;
}

// When focus is in browser chrome, the page isn't an ancestor. Look only inside
// this window, never through the document content or a list of background tabs.
static id page(Asked who, id window) {
    if (!window) return nil;
    NSMutableArray *nodes = [NSMutableArray arrayWithObject:window];
    for (NSUInteger i = 0; i < nodes.count && NSProcessInfo.processInfo.systemUptime < who.end; i++) {
        id node = nodes[i];
        id role = attribute(who, node, NSAccessibilityRoleAttribute);
        if ([role isEqual:@"AXWebArea"]) return node;
        if (![role isEqual:NSAccessibilityGroupRole] && ![role isEqual:NSAccessibilityScrollAreaRole] &&
            ![role isEqual:NSAccessibilitySplitGroupRole] && ![role isEqual:NSAccessibilityWindowRole]) continue;
        NSArray *children = attribute(who, node, NSAccessibilityChildrenAttribute);
        if (![children isKindOfClass:NSArray.class]) continue;
        for (id child in children) {
            if (nodes.count >= 96) break;
            [nodes addObject:child];
        }
    }
    return nil;
}

static NSArray *accessible(Asked who, NSDictionary *one, BOOL web) {
    if (NSProcessInfo.processInfo.systemUptime >= who.end || !AXIsProcessTrusted()) return one ? @[one] : @[];
    id app = CFBridgingRelease(AXUIElementCreateApplication(who.pid));
    id focus = attribute(who, app, NSAccessibilityFocusedUIElementAttribute);
    id area = nil;
    // Prefer the outer page over an embedded frame. Never read the address field,
    // passwords, or a focused link as though it were the current page.
    id node = focus;
    for (int i = 0; node && i < 48; i++) {
        if ([attribute(who, node, NSAccessibilityRoleAttribute) isEqual:@"AXWebArea"]) area = node;
        if ([node isEqual:app] || NSProcessInfo.processInfo.systemUptime >= who.end) break;
        node = attribute(who, node, NSAccessibilityParentAttribute);
    }
    BOOL inPage = area != nil;
    if (!one) {
        id window = attribute(who, app, NSAccessibilityFocusedWindowAttribute);
        if (!area) area = page(who, window);
        NSString *url = string(attribute(who, window, NSAccessibilityDocumentAttribute)) ?: string(attribute(who, area, NSAccessibilityURLAttribute));
        NSString *title = string(attribute(who, window, NSAccessibilityTitleAttribute)) ?: string(attribute(who, area, NSAccessibilityTitleAttribute));
        one = url.length ? item(url, title) : title.length && title.length <= 1000 ? @{@"url": @"", @"title": title} : nil;
    }
    if (!one) return @[];
    if ([attribute(who, focus, NSAccessibilitySubroleAttribute) isEqual:NSAccessibilitySecureTextFieldSubrole]) return @[one];
    NSString *selection = string(attribute(who, area, NSAccessibilitySelectedTextAttribute));
    if (!selection.length && (!web || inPage))
        selection = string(attribute(who, focus, NSAccessibilitySelectedTextAttribute));
    return quoted(one, selection);
}

static OSType code(NSString *word) {
    return word.length == 4 ? NSHFSTypeCodeFromFileType([NSString stringWithFormat:@"'%@'", word]) : 0;
}

// Resolve the few named properties against the installed version of the dictionary.
// Never evaluate code or follow external entities.
static NSDictionary *terms(NSURL *bundle, NSDictionary *q) {
    CFDataRef definition = NULL;
    if (!bundle.isFileURL || OSACopyScriptingDefinitionFromURL((__bridge CFURLRef)bundle, 0, &definition)) return nil;
    NSData *data = CFBridgingRelease(definition);
    if (data.length > 2000000) return nil;
    NSXMLDocument *xml = [[NSXMLDocument alloc] initWithData:data options:NSXMLNodeLoadExternalEntitiesNever error:NULL];
    NSMutableDictionary *out = q.mutableCopy;
    for (NSString *key in @[@"via", @"list", @"url", @"title"]) {
        NSString *word = q[key];
        if (![word hasPrefix:@"@"]) continue;
        word = [word substringFromIndex:1];
        for (NSXMLElement *prop in [xml nodesForXPath:@"//property" error:NULL]) {
            if (![[prop attributeForName:@"name"].stringValue isEqual:word]) continue;
            out[key] = [prop attributeForName:@"code"].stringValue;
            break;
        }
        if (!code(out[key])) return nil;
    }
    return out;
}

static NSArray *look(Asked who, NSDictionary *q) {
    NSString *kind = q[@"kind"];
    if ([kind isEqual:@"Mail"]) return messages(who);
    if ([kind isEqual:@"Finder"]) return files(who);
    if ([kind isEqual:@"Document"]) return document(who);
    if ([kind isEqual:@"Accessible"]) return accessible(who, nil, YES);
    OSType root = code(q[@"root"]), via = code(q[@"via"]), list = code(q[@"list"]), subject = code(q[@"subject"]);
    OSType address = code(q[@"url"]), title = code(q[@"title"]), selected = code(q[@"selection"]);
    OSType mode = code(q[@"mode"]);
    if (mode && [text(get(who, property(first(root), mode), 0)) isEqual:@"incognito"]) return @[];
    NSString *url, *name;
    if ([kind isEqual:@"Record"]) {
        NSAppleEventDescriptor *record = each(request(who, root, via, nil, 0)).firstObject;
        url = text([record descriptorForKeyword:address]);
        name = text([record descriptorForKeyword:title]);
    } else {
        NSAppleEventDescriptor *it = root ? first(root) : nil;
        if (via) it = property(it, via);
        if (list) {
            it = each(get(who, property(it, list), 0)).firstObject;
            if (it.descriptorType != typeObjectSpecifier) return @[];
        }
        url = text(get(who, property(it, address), 0));
        if ([kind isEqual:@"Path"]) {
            if (![url hasPrefix:@"/"] || url.length > longest) return @[];
            NSURL *file = [NSURL fileURLWithPath:url isDirectory:NO];
            name = file.lastPathComponent;
            url = file.absoluteString;
        } else if (url.length) {
            name = text(get(who, property(subject ? property(it, subject) : it, title), 0));
        }
    }
    NSDictionary *one = item(url, name);
    if (!one) return @[];
    if (selected) {
        NSString *selection = text(get(who, property(first(cWindow), selected), typeUnicodeText));
        if (selection.length) return quoted(one, selection);
    }
    return accessible(who, one, [q[@"web"] boolValue]);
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

// Snapshot the target before the panel takes focus. Blood chooses the questions
// from its bundle ID. Neither a lookup by name nor a launch is needed.
static NSRunningApplication *target;
uint64_t zonu_front_identify(uint8_t *out, size_t room) {
    target = NSWorkspace.sharedWorkspace.frontmostApplication;
    NSData *id = [target.bundleIdentifier dataUsingEncoding:NSUTF8StringEncoding];
    if (!id.length || id.length > room) { target = nil; return 0; }
    [id getBytes:out length:id.length];
    return id.length;
}

void zonu_front_ask(const uint8_t *bytes, size_t size) {
    answers = [NSMutableArray new];
    answered = NO;
    uint64_t turn = ++current;
    NSRunningApplication *app = target;
    target = nil;
    pid_t pid = app.processIdentifier;
    if (!app || pid <= 0 || pid == getpid() || busy >= 4) { answer(turn, @"Nothing", nil, nil); return; }
    NSData *data = [NSData dataWithBytes:bytes length:size];
    busy++;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            @try {
                NSArray *questions = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
                NSString *name = app.localizedName;
                NSString *kind = questions.firstObject[@"kind"];
                BOOL ax = [kind isEqual:@"Accessible"];
                OSStatus may = ax ? noErr : scriptable(app) ? allowed(pid, NO) : errAENoSuchObject;
                if (may == errAEEventWouldRequireUserConsent) {
                    answer(turn, @"Asking", name, nil);
                    may = allowed(pid, YES);
                }
                if (may == errAEEventNotPermitted) answer(turn, @"Denied", name, nil);
                else {
                    Asked who = { pid, NSProcessInfo.processInfo.systemUptime + patience };
                    NSArray *found = nil;
                    for (NSDictionary *q in questions) {
                        if (may != noErr || app.terminated || NSProcessInfo.processInfo.systemUptime >= who.end) break;
                        NSDictionary *query = [q[@"url"] hasPrefix:@"@"] ? terms(app.bundleURL, q) : q;
                        if (query) found = look(who, query);
                        if (found.count) break;
                    }
                    answer(turn, found.count ? @"Found" : @"Nothing", name, found);
                }
            } @catch (NSException *exception) {
                answer(turn, @"Nothing", nil, nil);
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
