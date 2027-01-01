// Apple events only. Resolve nothing here (in particular, no Cocoa key paths).
// The main loop answers after Blood has validated the command and saved any edit.
#import <AppKit/AppKit.h>
#include <sys/stat.h>
#include <unistd.h>

void zonu_wake(void);
typedef NSAppleEventDescriptor AE;
typedef struct { OSType code; __unsafe_unretained NSString *name; } Term;

static const Term classes[] = {
    {'Ztdo', @"todo"}, {'list', @"list"}, {'Zprj', @"project"}, {'Zare', @"area"}, {'Ztag', @"tag"}, {0}
};
static const Term properties[] = {
    {'ID  ', @"id"}, {'pnam', @"name"}, {'vers', @"version"}, {'pALL', @"properties"}, {'pcls', @"class"},
    {'Znts', @"notes"}, {'Zsts', @"status"}, {'Zstr', @"starred"}, {'Zdue', @"due"}, {'Ztgn', @"tagNames"},
    {'Zact', @"start"}, {'asmo', @"changed"}, {'Zcan', @"canceled"}, {'Zpar', @"parent"},
    {'ascd', @"created"}, {'Zfin', @"finished"}, {'Zprj', @"project"}, {'Zare', @"area"}, {'Ztag', @"tags"}, {0}
};
static const Term core[] = {
    {'getd', @"get"}, {'setd', @"set"}, {'cnte', @"count"}, {'doex', @"exists"},
    {'crel', @"make"}, {'move', @"move"}, {'delo', @"delete"}, {0}
};
static const Term custom[] = {
    {'Zsch', @"schedule"}, {'Zlog', @"log"}, {'Zrst', @"restore"},
    {'Zdon', @"complete"}, {'Zshw', @"show"}, {'Zedt', @"edit"}, {'Zqck', @"quick"}, {'Zprs', @"parse"}, {0}
};

static NSString *nameOf(const Term *terms, OSType code) {
    for (; terms->code; terms++) if (terms->code == code) return terms->name;
    return nil;
}

static OSType codeOf(const Term *terms, NSString *name) {
    for (; terms->code; terms++) if ([terms->name isEqualToString:name]) return terms->code;
    return 0;
}

// Read just the expected representation. Never ask the system to coerce arbitrary
// input (e.g. an alias, URL or script) to text, an integer or an object.
static OSType code(AE *d, DescType type) {
    OSType value;
    if (d.descriptorType != type || AEGetDescDataSize(d.aeDesc) != sizeof value ||
        AEGetDescData(d.aeDesc, &value, sizeof value) != noErr) return 0;
    return value;
}

static NSString *text(AE *d) {
    switch (d.descriptorType) {
        case typeUnicodeText: case typeUTF16ExternalRepresentation:
            // stringValue silently drops a trailing byte, turning malformed
            // data into a different ID or even an instruction to clear a field.
            if (AEGetDescDataSize(d.aeDesc) % 2) return nil;
            break;
        case typeUTF8Text: case typeChar: break;
        default: return nil;
    }
    NSString *s = d.stringValue;
    return [s dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:NO] ? s : nil;
}

static NSDictionary *selector(NSString *kind, NSString *form, NSString *key) {
    return kind && form && key ? @{@"kind": kind, @"form": form, @"key": key} : nil;
}

static NSDictionary *element(NSString *kind, OSType form, AE *key) {
    if (form == formName) return selector(kind, @"name", text(key));
    if (form == formUniqueID) return selector(kind, @"id", text(key));
    if (form != formAbsolutePosition) return nil;
    if (key.descriptorType == typeSInt32 && AEGetDescDataSize(key.aeDesc) == 4) {
        int32_t i = key.int32Value;
        if (i == -1) return selector(kind, @"last", @"");
        if (i != 0) return selector(kind, @"index", @(i).stringValue);
    }
    switch (code(key, typeAbsoluteOrdinal)) {
        case kAEFirst: return selector(kind, @"first", @"");
        case kAELast: return selector(kind, @"last", @"");
        case kAEAll: return selector(kind, @"all", @"");
        default: return nil;
    }
}

// Walk from the leaf back to the application. Only a direct object can end in a property.
static NSMutableArray *path(AE *d, NSMutableDictionary *request) {
    NSMutableArray *steps = [NSMutableArray new];
    for (int depth = 0; depth < 8; depth++) {
        if (d.descriptorType == typeNull && !AEGetDescDataSize(d.aeDesc)) return steps;
        if (d.descriptorType != typeObjectSpecifier || d.numberOfItems != 4) return nil;
        OSType want = code([d descriptorForKeyword:keyAEDesiredClass], typeType);
        OSType form = code([d descriptorForKeyword:keyAEKeyForm], typeEnumerated);
        AE *key = [d descriptorForKeyword:keyAEKeyData];
        d = [d descriptorForKeyword:keyAEContainer];
        NSDictionary *step;
        if (want == typeProperty && form == formPropertyID) {
            OSType prop = code(key, typeType);
            if (prop == 'Zsel') step = selector(@"selected", @"all", @"");
            else if (depth == 0 && request) {
                NSString *property = nameOf(properties, prop);
                if (!property) return nil;
                request[@"property"] = property;
                continue;
            } else if (prop == 'Zprj' || prop == 'Zare') step = selector(nameOf(classes, prop), @"parent", @"");
            else if (prop == 'Zpar') step = selector(@"tag", @"parent", @"");
            else return nil;
        } else step = element(nameOf(classes, want), form, key);
        if (!step) return nil;
        [steps insertObject:step atIndex:0];
    }
    return nil;
}

static BOOL location(NSMutableDictionary *r, AE *d) {
    if (d.descriptorType == typeInsertionLoc) {
        if (d.numberOfItems != 2) return NO;
        switch (code([d descriptorForKeyword:'kpos'], typeEnumerated)) {
            case 'bgng': r[@"position"] = @"beginning"; break;
            case 'end ': r[@"position"] = @"end"; break;
            default: return NO;
        }
        d = [d descriptorForKeyword:'kobj'];
    }
    r[@"at"] = path(d, nil);
    return r[@"at"] != nil;
}

static NSCalendar *calendar(void) {
    return [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
}

static NSString *field(NSMutableDictionary *r, OSType prop, AE *d) {
    switch (prop) {
        case 'pnam': case 'Znts': case 'Ztgn': return text(d);
        case 'Zprj': case 'Zare': case 'Zpar':
            if (d.descriptorType == typeObjectSpecifier) {
                NSArray *parent = path(d, nil);
                if (!parent.count || r[@"value"]) return nil;
                r[@"value"] = parent;
                return @"";
            }
            return [text(d) isEqual:@""] || code(d, typeType) == 'msng' ? @"" : nil;
        case 'Zdue': case 'Zact': {
            if ([text(d) isEqual:@""] || code(d, typeType) == 'msng') return @"";
            if (d.descriptorType != typeLongDateTime || AEGetDescDataSize(d.aeDesc) != 8) return nil;
            NSDate *date = d.dateValue;
            if (!date || !isfinite(date.timeIntervalSince1970) || fabs(date.timeIntervalSince1970) > 254000000000.) return nil;
            NSInteger era, year, month, day;
            [calendar() getEra:&era year:&year month:&month day:&day fromDate:date];
            if (era != 1 || year < 1 || year > 9999) return nil;
            return [NSString stringWithFormat:@"%04ld-%02ld-%02ld", year, month, day];
        }
        case 'Zstr':
            if (d.descriptorType == typeBoolean && AEGetDescDataSize(d.aeDesc) == 1) {
                uint8_t b;
                if (AEGetDescData(d.aeDesc, &b, 1) != noErr || b > 1) return nil;
                return b ? @"true" : @"false";
            }
            if (!d || AEGetDescDataSize(d.aeDesc) != 0) return nil;
            if (d.descriptorType == typeTrue) return @"true";
            if (d.descriptorType == typeFalse) return @"false";
            return nil;
        case 'Zsts':
            switch (code(d, typeEnumerated)) {
                case 'Zopn': return @"open";
                case 'Zcmp': return @"completed";
                case 'Zcld': return @"canceled";
                default: return nil;
            }
        default: return nil;
    }
}

static BOOL fields(NSMutableDictionary *r, AE *record) {
    if (record.descriptorType != typeAERecord || record.numberOfItems > 12) return NO;
    NSMutableDictionary *out = [NSMutableDictionary new];
    for (NSInteger i = 1; i <= record.numberOfItems; ++i) {
        OSType prop = [record keywordForDescriptorAtIndex:i];
        NSString *key = nameOf(properties, prop);
        NSString *value = field(r, prop, [record descriptorAtIndex:i]);
        if (!key || !value || out[key]) return NO;
        out[key] = value;
    }
    // A reference belongs to exactly one parent field.
    if (out[@"project"] && out[@"area"]) return NO;
    r[@"fields"] = out;
    return YES;
}

static NSDictionary *decode(AE *event) {
    if (AEGetDescDataSize(event.aeDesc) > 262144) return nil;
    AEEventID op = event.eventID;
    NSString *verb = nameOf(event.eventClass == 'core' ? core : custom, op);
    if (!verb) return nil;
    NSMutableDictionary *r = [@{@"verb": verb} mutableCopy];
    AE *target = [event paramDescriptorForKeyword:keyDirectObject];
    AE *kind = [event paramDescriptorForKeyword:'kocl'];
    AE *at = [event paramDescriptorForKeyword:'insh'];
    AE *props = [event paramDescriptorForKeyword:'prdt'];
    // Count consumed parameters, including optional ones. Never discard a partial edit.
    NSInteger n = event.numberOfItems;
    if (op == 'Zlog') return n == 0 ? r : nil;
    if (op == 'crel' || op == 'Zqck') {
        if (op == 'crel') {
            r[@"kind"] = nameOf(classes, code(kind, typeType));
            if (!r[@"kind"]) return nil;
            --n;
            if (at) --n;
            else at = [event attributeDescriptorForKeyword:'subj'];
            if (at && !location(r, at)) return nil;
        }
        if (props && !fields(r, props)) return nil;
        return n == (props ? 1 : 0) ? r : nil;
    }
    if (op == 'Zprs') {
        NSString *line = text(target);
        if (!line || n != 1) return nil;
        r[@"fields"] = @{@"name": line};
        return r;
    }
    NSMutableArray *steps = path(target, r);
    if (!steps) return nil;
    r[@"path"] = steps;
    --n;
    if (op == 'cnte' && kind) {
        OSType type = code(kind, typeType);
        NSString *item = type == 'Zsel' ? @"selected" : nameOf(classes, type);
        if (!item || r[@"property"]) return nil;
        [steps addObject:selector(item, @"all", @"")];
        --n;
    } else if (op == 'Zsch') {
        NSString *date = field(r, 'Zact', [event paramDescriptorForKeyword:'Zfor']);
        if (!date.length) return nil;
        r[@"fields"] = @{@"start": date};
        --n;
    } else if (op == 'move') {
        if (!at || !location(r, at)) return nil;
        --n;
    } else if (op == 'setd') {
        AE *data = [event paramDescriptorForKeyword:'data'];
        NSString *key = r[@"property"];
        if (!key || !data) return nil;
        if ([key isEqual:@"properties"]) {
            if (!fields(r, data)) return nil;
        } else {
            NSString *value = field(r, codeOf(properties, key), data);
            if (!value) return nil;
            r[@"fields"] = @{key: value};
        }
        --n;
    }
    return n == 0 ? r : nil;
}

// Blood stores wall-clock days and minutes, not instants. Split as UTC and then
// rebuild the same components in the local zone, including the offset on that day.
static AE *dateReply(NSString *text, BOOL day) {
    NSTimeInterval seconds = text.longLongValue * (day ? 86400. : 60.);
    if (fabs(seconds) > 254000000000.) return nil;
    NSCalendar *utc = calendar();
    utc.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
    NSCalendarUnit units = NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute;
    NSDateComponents *parts = [utc components:units fromDate:[NSDate dateWithTimeIntervalSince1970:seconds]];
    NSDate *local = [calendar() dateFromComponents:parts];
    return local ? [AE descriptorWithDate:local] : nil;
}

static AE *encode(NSDictionary *value) {
    NSString *type = value[@"type"];
    NSString *s = value[@"text"] ?: @"";
    if ([type isEqual:@"missing"]) return [AE descriptorWithTypeCode:'msng'];
    if ([type isEqual:@"text"]) return [AE descriptorWithString:s];
    if ([type isEqual:@"bool"]) return [AE descriptorWithBoolean:[s isEqual:@"true"]];
    if ([type isEqual:@"number"]) return [AE descriptorWithInt32:s.intValue];
    if ([type isEqual:@"minute"] || [type isEqual:@"day"]) return dateReply(s, [type isEqual:@"day"]);
    if ([type isEqual:@"status"]) {
        if ([s isEqual:@"completed"]) return [AE descriptorWithEnumCode:'Zcmp'];
        if ([s isEqual:@"canceled"]) return [AE descriptorWithEnumCode:'Zcld'];
        return [s isEqual:@"open"] ? [AE descriptorWithEnumCode:'Zopn'] : nil;
    }
    if ([type isEqual:@"class"]) return [AE descriptorWithTypeCode:[s isEqual:@"application"] ? 'capp' : codeOf(classes, s)];
    if ([type isEqual:@"ref"]) {
        OSType kind = codeOf(classes, value[@"kind"]);
        if (!kind || !s.length) return nil;
        AE *ref = [AE recordDescriptor];
        [ref setDescriptor:[AE descriptorWithTypeCode:kind] forKeyword:keyAEDesiredClass];
        [ref setDescriptor:[AE descriptorWithEnumCode:formUniqueID] forKeyword:keyAEKeyForm];
        [ref setDescriptor:[AE descriptorWithString:s] forKeyword:keyAEKeyData];
        [ref setDescriptor:[AE nullDescriptor] forKeyword:keyAEContainer];
        return [ref coerceToDescriptorType:typeObjectSpecifier];
    }
    if ([type isEqual:@"record"]) {
        AE *record = [AE recordDescriptor];
        for (NSString *key in value[@"fields"]) {
            OSType prop = codeOf(properties, key);
            AE *item = encode(value[@"fields"][key]);
            if (!prop || !item) return nil;
            [record setDescriptor:item forKeyword:prop];
        }
        return record;
    }
    if ([type isEqual:@"list"]) {
        AE *list = [AE listDescriptor];
        for (NSDictionary *child in value[@"items"]) {
            @autoreleasepool {
                AE *item = encode(child);
                if (!item) return nil;
                [list insertDescriptor:item atIndex:0];
            }
        }
        return list;
    }
    return nil;
}

uint32_t zonu_language(void);

// One of nine texts, in the order of ALL_LANGS in core/lang.blood.
static NSString *said(NSString *const words[9]) { return words[MIN(zonu_language(), 8u)]; }
static NSString *busy(void) {
    return said((NSString *[]){@"Zonu is busy.", @"Zonu ist beschäftigt.", @"Zonu est occupé.", @"Zonu è occupato.", @"Zonu está ocupado.",
        @"Zonu занят.", @"Zonuは処理中です。", @"Zonu 正忙。", @"Zonu 正忙碌中。"});
}

static void reject(AE *reply, int32_t error, NSString *message) {
    if (reply.descriptorType == typeNull) return;
    if (!message) message = said((NSString *[]){@"Invalid AppleScript command.", @"Ungültiger AppleScript-Befehl.",
        @"Commande AppleScript non valide.", @"Comando AppleScript non valido.", @"Comando de AppleScript no válido.",
        @"Недопустимая команда AppleScript.", @"AppleScriptコマンドが無効です。", @"AppleScript 命令无效。", @"AppleScript 指令無效。"});
    [reply setParamDescriptor:[AE descriptorWithInt32:error] forKeyword:keyErrorNumber];
    [reply setParamDescriptor:[AE descriptorWithString:message] forKeyword:keyErrorString];
}

// Just one in flight, on the main thread. Never enter the model recursively
// from a nested event loop in a sheet, and never build a backlog of stale edits.
static NSData *pending;
static NSTimeInterval arrived, patience;
static NSAppleEventManagerSuspensionID suspended;

@interface ZonuScripts : NSObject
@end

@implementation ZonuScripts
- (void)receive:(AE *)event reply:(AE *)reply {
    if (![NSThread isMainThread] || suspended) {
        reject(reply, errAEEventNotHandled, busy());
        return;
    }
    NSData *bytes;
    @try {
        NSDictionary *command = decode(event);
        if (command) bytes = [NSJSONSerialization dataWithJSONObject:command options:0 error:nil];
    } @catch (NSException *exception) {
        bytes = nil;
    }
    if (!bytes.length || bytes.length > 262144) { reject(reply, errAEWrongDataType, nil); return; }
    suspended = [NSAppleEventManager.sharedAppleEventManager suspendCurrentAppleEvent];
    if (!suspended) { reject(reply, errAEEventNotHandled, nil); return; }
    pending = bytes;
    arrived = NSProcessInfo.processInfo.systemUptime;
    // In ticks. macOS waits two minutes unless the script says otherwise.
    int32_t ticks = [event attributeDescriptorForKeyword:keyTimeoutAttr].int32Value;
    patience = ticks > 0 ? MIN(ticks / 60., 60) : 60;
    // Wake after returning to AppKit. A synchronous send can consume an
    // immediate wake itself and leave the request waiting for the next tick.
    dispatch_async(dispatch_get_main_queue(), ^{ zonu_wake(); });
}
@end

void zonu_script_begin(void) {
    // Load the dictionary first, or Cocoa's lazy handlers could replace ours
    // after the first event. Only this explicit set of commands reaches Blood.
    [NSScriptSuiteRegistry sharedScriptSuiteRegistry];
    static ZonuScripts *handler;
    handler = [ZonuScripts new];
    for (const Term *t = core; t->code; t++)
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:handler andSelector:@selector(receive:reply:)
                                                      forEventClass:'core' andEventID:t->code];
    for (const Term *t = custom; t->code; t++)
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:handler andSelector:@selector(receive:reply:)
                                                      forEventClass:'Zonu' andEventID:t->code];
}

void zonu_script_reply(const uint8_t *bytes, size_t length, int32_t error) {
    if (!suspended) return;
    @autoreleasepool {
        NSAppleEventManager *manager = NSAppleEventManager.sharedAppleEventManager;
        AE *reply = [manager replyAppleEventForSuspensionID:suspended];
        @try {
            if (reply.descriptorType != typeNull) {
                if (error) reject(reply, error, [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding]);
                else {
                    NSData *data = [NSData dataWithBytesNoCopy:(void *)bytes length:length freeWhenDone:NO];
                    AE *result = encode([NSJSONSerialization JSONObjectWithData:data options:0 error:nil]);
                    if (result) [reply setParamDescriptor:result forKeyword:keyDirectObject];
                    else reject(reply, errAEWrongDataType, nil);
                }
            }
        } @catch (NSException *exception) {
            reject(reply, errAEWrongDataType, nil);
        }
        NSAppleEventManagerSuspensionID done = suspended;
        suspended = NULL;
        [manager resumeWithSuspensionID:done];
    }
}

uint64_t zonu_script_take(uint8_t *out, size_t room) {
    // It waited behind an open menu or dialog until the script gave up. Doing it now would surprise, or do it twice.
    if (pending && NSProcessInfo.processInfo.systemUptime - arrived > patience) {
        pending = nil;
        const char *words = busy().UTF8String;
        zonu_script_reply((const uint8_t *)words, strlen(words), errAEEventNotHandled);
    }
    size_t n = pending.length;
    if (n && n <= room) {
        [pending getBytes:out length:n];
        pending = nil;
    }
    return n;
}

// This menu is opt-in. Only a user action runs a script. Script paths are
// never supplied by Apple events, URLs or a restored book.
// TODO(sandbox): use NSApplicationScriptsDirectory for sandboxed builds.
static BOOL owned(NSURL *url, BOOL directory) {
    struct stat st;
    return lstat(url.fileSystemRepresentation, &st) == 0 && st.st_uid == getuid() &&
           !(st.st_mode & 0022) && (directory ? S_ISDIR(st.st_mode) : S_ISREG(st.st_mode) && st.st_nlink == 1);
}

@interface ZonuScriptMenu : NSObject
@end
@implementation ZonuScriptMenu
- (void)runScript:(NSMenuItem *)item {
    NSURL *url = item.representedObject;
    if (!owned(url.URLByDeletingLastPathComponent, YES) || !owned(url, NO)) { NSBeep(); return; }
    NSError *error = nil;
    NSUserAppleScriptTask *task = [[NSUserAppleScriptTask alloc] initWithURL:url error:&error];
    if (!task) { if (error) [NSApp presentError:error]; return; }
    [task executeWithCompletionHandler:^(NSError *failure) {
        if (failure) dispatch_async(dispatch_get_main_queue(), ^{ [NSApp presentError:failure]; });
    }];
}
@end

void zonu_script_menu(const uint8_t *home, size_t length) {
    NSString *path = [[NSString alloc] initWithBytes:home length:length encoding:NSUTF8StringEncoding];
    if (!path.length) return;
    NSURL *dir = [[NSURL fileURLWithPath:path isDirectory:YES] URLByAppendingPathComponent:@"Scripts" isDirectory:YES];
    if (!owned(dir, YES)) return;
    NSArray<NSString *> *files = [NSFileManager.defaultManager contentsOfDirectoryAtPath:dir.path error:nil];
    static ZonuScriptMenu *target;
    target = [ZonuScriptMenu new];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:said((NSString *[]){@"Scripts", @"Skripte", @"Scripts", @"Script", @"Scripts",
        @"Скрипты", @"スクリプト", @"脚本", @"工序指令"})];
    for (NSString *file in [files sortedArrayUsingSelector:@selector(localizedStandardCompare:)]) {
        if ([file hasPrefix:@"."] || ![file.pathExtension.lowercaseString isEqual:@"scpt"] ||
            [file rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound) continue;
        NSURL *url = [dir URLByAppendingPathComponent:file isDirectory:NO];
        if (!owned(url, NO)) continue;
        NSMenuItem *item = [menu addItemWithTitle:file.stringByDeletingPathExtension action:@selector(runScript:) keyEquivalent:@""];
        item.representedObject = url;
        item.target = target;
    }
    if (menu.numberOfItems) {
        NSMenuItem *top = [NSMenuItem new];
        top.submenu = menu;
        NSInteger help = [NSApp.mainMenu indexOfItemWithSubmenu:NSApp.helpMenu];
        [NSApp.mainMenu insertItem:top atIndex:help < 0 ? NSApp.mainMenu.numberOfItems : help];
    }
}
