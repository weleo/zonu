// Reads the calendars and one list of Reminders, deletes entries that Zonu has taken over, and shows a day in Calendar.
// What is shown and what may be taken is decided in core/events.blood. EventKit can be slow, so everything happens on a
// queue of its own; it is only loaded once someone has chosen something, which spares every other start about 1 ms.
#import <AppKit/AppKit.h>
#import <CommonCrypto/CommonDigest.h>
#import <EventKit/EventKit.h>
#import <dlfcn.h>

void zonu_wake(void);

// mac/events_test.m puts something else in their place.
#ifndef STORE
#define STORE [NSClassFromString(@"EKEventStore") new]
#define STATUS(type) [NSClassFromString(@"EKEventStore") authorizationStatusForEntityType:type]
#define RECORD NSUserDefaults.standardUserDefaults
#endif

enum { UNASKED, REFUSED, GRANTED };

static dispatch_queue_t line;
static NSString *scope;
// Main thread only.
static NSMutableArray<NSData *> *answers;
// The rest belongs to the queue.
static EKEventStore *store;
static NSDictionary *want;
static NSData *last;
static int seen[2] = { -1, -1 };
static BOOL waiting;
// Counts up with every look and every deletion. An answer to an older question is no longer true.
static uint64_t look, reading;
static dispatch_group_t deleting;

static NSString *sound(NSString *s) {
    if (!s) return @"";
    // Half a character would make the whole answer unreadable, and canBeConvertedToEncoding: doesn't mind it.
    if ([s dataUsingEncoding:NSUTF8StringEncoding]) return s;
    NSMutableString *whole = [s mutableCopy];
    for (NSUInteger i = 0; i < whole.length; i++) {
        unichar c = [whole characterAtIndex:i];
        if (CFStringIsSurrogateHighCharacter(c) && i + 1 < whole.length && CFStringIsSurrogateLowCharacter([whole characterAtIndex:i + 1])) i++;
        else if (CFStringIsSurrogateHighCharacter(c) || CFStringIsSurrogateLowCharacter(c)) [whole replaceCharactersInRange:NSMakeRange(i, 1) withString:@"\uFFFD"];
    }
    return whole;
}

// Bound the work even if an invitation has an enormous title or a long run of broken characters.
static NSString *shown(NSString *s) {
    if (s.length <= 400) return sound(s);
    return sound([s substringToIndex:[s rangeOfComposedCharacterSequenceAtIndex:400].location]);
}

static NSData *json(id it) { return [NSJSONSerialization dataWithJSONObject:it options:NSJSONWritingSortedKeys error:NULL]; }

static void tell(NSData *data) {
    if (!data) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [answers addObject:data];
        zonu_wake();
    });
}

// ---- Time: local days and minutes since 1970, as Zonu has them ----

static int64_t minute(NSDate *date) { return (int64_t)floor((date.timeIntervalSince1970 + [NSTimeZone.defaultTimeZone secondsFromGMTForDate:date]) / 60.0); }

static NSCalendar *gregorian(NSTimeZone *zone) {
    NSCalendar *it = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    it.timeZone = zone;
    return it;
}

static NSDate *date(int64_t day, NSInteger hour) {
    NSDateComponents *parts = [gregorian([NSTimeZone timeZoneForSecondsFromGMT:0]) components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay
        fromDate:[NSDate dateWithTimeIntervalSince1970:day * 86400.0]];
    parts.hour = hour;
    return [gregorian(NSTimeZone.defaultTimeZone) dateFromComponents:parts];
}

// A date without a time is the same day everywhere.
static NSNumber *moment(NSDateComponents *parts, BOOL *timed) {
    *timed = NO;
    if (!parts || parts.day == NSDateComponentUndefined) return nil;
    if (parts.hour == NSDateComponentUndefined) {
        NSDateComponents *day = [NSDateComponents new];
        day.year = parts.year; day.month = parts.month; day.day = parts.day;
        NSDate *at = [gregorian([NSTimeZone timeZoneForSecondsFromGMT:0]) dateFromComponents:day];
        return at ? @((int64_t)floor(at.timeIntervalSince1970 / 60.0)) : nil;
    }
    NSDate *at = [gregorian(parts.timeZone ?: NSTimeZone.defaultTimeZone) dateFromComponents:parts];
    if (!at) return nil;
    *timed = YES;
    return @(minute(at));
}

// ---- Permission ----

static int access_to(EKEntityType type) {
    EKAuthorizationStatus now = STATUS(type);
    // Writing alone is of no use here.
    return now == EKAuthorizationStatusFullAccess ? GRANTED : now == EKAuthorizationStatusNotDetermined ? UNASKED : REFUSED;
}

static void soon(void);

static void open_kit(void) {
    static BOOL loaded;
    if (loaded) return;
    loaded = YES;
    dlopen("/System/Library/Frameworks/EventKit.framework/EventKit", RTLD_LAZY);
    [NSNotificationCenter.defaultCenter addObserverForName:@"EKEventStoreChangedNotification" object:nil queue:nil usingBlock:^(NSNotification *note) {
        dispatch_async(line, ^{ soon(); });
    }];
}

// What was opened before the permission changed doesn't notice it.
static void look_again(int now[2]) {
    open_kit();
    now[0] = access_to(EKEntityTypeEvent);
    now[1] = access_to(EKEntityTypeReminder);
    if (now[0] != seen[0] || now[1] != seen[1]) store = nil;
    seen[0] = now[0];
    seen[1] = now[1];
    if (!store && (now[0] == GRANTED || now[1] == GRANTED)) store = STORE;
}

// ---- Reading ----

static uint32_t color(EKCalendar *from) {
    NSColor *it = from.CGColor ? [[NSColor colorWithCGColor:from.CGColor] colorUsingColorSpace:NSColorSpace.sRGBColorSpace] : nil;
    if (!it) return 0x8e8e93;
    uint32_t r = lround(255 * MIN(MAX(it.redComponent, 0), 1)), g = lround(255 * MIN(MAX(it.greenComponent, 0), 1)), b = lround(255 * MIN(MAX(it.blueComponent, 0), 1));
    return r << 16 | g << 8 | b;
}

static NSArray<NSDictionary *> *sources(NSArray<EKCalendar *> *from, NSMutableDictionary *answer) {
    NSMutableArray *all = [NSMutableArray new];
    for (EKCalendar *one in from) {
        if (all.count == 2000) { answer[@"too_many"] = @YES; break; }
        if (one.calendarIdentifier.length > 400 || one.title.length > 4096) { answer[@"too_many"] = @YES; continue; }
        [all addObject:@{@"id": sound(one.calendarIdentifier), @"title": sound(one.title), @"account": shown(one.source.title), @"color": @(color(one))}];
    }
    [all sortUsingComparator:^(NSDictionary *a, NSDictionary *b) {
        NSComparisonResult by = [a[@"account"] localizedStandardCompare:b[@"account"]];
        if (!by) by = [a[@"title"] localizedStandardCompare:b[@"title"]];
        return by ?: [a[@"id"] compare:b[@"id"]];
    }];
    return all;
}

static BOOL declined(EKEvent *it) {
    if (it.status == EKEventStatusCanceled) return YES;
    if (!it.hasAttendees) return NO;
    for (EKParticipant *one in it.attendees) if (one.currentUser) return one.participantStatus == EKParticipantStatusDeclined;
    return NO;
}

static NSArray<NSDictionary *> *events(NSArray<EKCalendar *> *in, int64_t from, int64_t days, NSMutableDictionary *answer) {
    NSMutableArray *all = [NSMutableArray new];
    if (!in.count) return all;
    NSPredicate *range = [store predicateForEventsWithStartDate:date(from, 0) endDate:date(from + days, 0) calendars:in];
    [store enumerateEventsMatchingPredicate:range usingBlock:^(EKEvent *one, BOOL *stop) {
        if (all.count == 10000) { answer[@"too_many"] = @YES; *stop = YES; return; }
        if (!one.startDate || !one.endDate) return;
        [all addObject:@{@"id": shown(one.calendarItemIdentifier), @"title": shown(one.title), @"source": shown(one.calendar.calendarIdentifier), @"color": @(color(one.calendar)),
                         @"from": @(minute(one.startDate)), @"to": @(minute(one.endDate)), @"all_day": @(one.allDay), @"declined": @(declined(one))}];
    }];
    return all;
}

// Keep the stamp independent of the Mac's current time zone, including for floating dates.
static NSArray *components(NSDateComponents *d) {
    return d ? @[@(d.year), @(d.month), @(d.day), @(d.hour), @(d.minute), @(d.second), @(d.nanosecond), d.timeZone.name ?: @""] : @[];
}

static NSDictionary *entry(EKReminder *it) {
    if (it.calendarItemIdentifier.length > 400 || it.calendar.calendarIdentifier.length > 400 ||
        it.title.length > 1024 * 1024 || it.notes.length > 1024 * 1024 || it.alarms.count > 500) return nil;
    BOOL timed = NO, other = NO, place = NO;
    NSMutableDictionary *out = [NSMutableDictionary new];
    out[@"id"] = sound(it.calendarItemIdentifier);
    out[@"list"] = sound(it.calendar.calendarIdentifier);
    out[@"title"] = sound(it.title);
    out[@"note"] = sound(it.notes);
    out[@"due"] = moment(it.dueDateComponents, &timed);
    out[@"start"] = moment(it.startDateComponents, &other);
    out[@"timed"] = @(timed);
    out[@"start_timed"] = @(other);
    NSDate *due = timed ? [gregorian(it.dueDateComponents.timeZone ?: NSTimeZone.defaultTimeZone) dateFromComponents:it.dueDateComponents] : nil;
    // A broken string may still be copied, but it must never be offered for deletion.
    BOOL safe = it.lastModifiedDate && [out[@"id"] isEqual:it.calendarItemIdentifier] && [out[@"list"] isEqual:it.calendar.calendarIdentifier] &&
        (!it.title || [out[@"title"] isEqual:it.title]) && (!it.notes || [out[@"note"] isEqual:it.notes]) &&
        ![it.title containsString:@"\0"] && ![it.notes containsString:@"\0"] &&
        (!it.dueDateComponents || out[@"due"]) && (!it.startDateComponents || out[@"start"]);
    NSMutableSet<NSNumber *> *alarms = [NSMutableSet new];
    NSMutableArray *absolute = [NSMutableArray new], *relative = [NSMutableArray new];
    for (EKAlarm *one in it.alarms) {
        if (one.type == EKAlarmTypeProcedure || one.type == EKAlarmTypeEmail) safe = NO;
        if (one.structuredLocation || one.proximity != EKAlarmProximityNone) place = YES;
        else if (one.absoluteDate) {
            [alarms addObject:@(minute(one.absoluteDate))];
            [absolute addObject:@(one.absoluteDate.timeIntervalSince1970)];
        } else if (due && isfinite(one.relativeOffset) && fabs(one.relativeOffset) < 1e10) {
            [alarms addObject:@(minute([due dateByAddingTimeInterval:one.relativeOffset]))];
            [relative addObject:@(one.relativeOffset)];
        } else safe = NO;
    }
    out[@"alarms"] = [alarms.allObjects sortedArrayUsingSelector:@selector(compare:)];
    if (it.creationDate) out[@"created"] = @(minute(it.creationDate));
    if (it.completed) out[@"done"] = @(minute(it.completionDate ?: it.lastModifiedDate ?: NSDate.date));
    out[@"place"] = @(place || it.location.length > 0);
    out[@"repeats"] = @(it.hasRecurrenceRules);
    out[@"people"] = @(it.hasAttendees);
    out[@"link"] = @(it.URL != nil);
    out[@"priority"] = @(it.priority);
    // Whatever is changed also changes this date, even what can't be read.
    [absolute sortUsingSelector:@selector(compare:)];
    [relative sortUsingSelector:@selector(compare:)];
    NSData *whole = safe && !place && !it.location.length && !it.hasRecurrenceRules && !it.hasAttendees && !it.URL ?
        json(@[out[@"id"], out[@"list"], out[@"title"], out[@"note"], out[@"priority"], components(it.dueDateComponents),
               components(it.startDateComponents), absolute, relative, @(it.completed), @(it.creationDate.timeIntervalSince1970), @(it.lastModifiedDate.timeIntervalSince1970)]) : nil;
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(whole.bytes, (CC_LONG)whole.length, digest);
    out[@"stamp"] = whole ? [[NSData dataWithBytes:digest length:sizeof digest] base64EncodedStringWithOptions:0] : @"";
    return out;
}

// Match core/import.blood before handing a large reply to the main thread. Never offer half a list for Import All.
static NSArray<NSDictionary *> *entries(NSArray<EKReminder *> *from, NSMutableDictionary *answer) {
    if (from.count > 50000) { answer[@"too_many"] = @YES; return @[]; }
    NSUInteger bytes = json(answer[@"lists"] ?: @[]).length;
    NSMutableArray *all = [NSMutableArray new];
    for (EKReminder *one in from) @autoreleasepool {
        NSDictionary *it = entry(one);
        if (!it || (bytes += json(it).length + 1) > 32 * 1024 * 1024) { answer[@"too_many"] = @YES; return @[]; }
        [all addObject:it];
    }
    // As they came, whatever order EventKit has today.
    [all sortUsingComparator:^(NSDictionary *a, NSDictionary *b) {
        NSComparisonResult by = [a[@"created"] ?: @0 compare:b[@"created"] ?: @0];
        return by ?: [a[@"id"] compare:b[@"id"]];
    }];
    return all;
}

static void read_all(void) {
    waiting = NO;
    if (!want) return;
    uint64_t turn = ++look;
    int may[2];
    look_again(may);
    NSMutableDictionary *now = [@{@"kind": @"now", @"calendar_access": @(may[0]), @"reminder_access": @(may[1]), @"from": want[@"from"]} mutableCopy];
    NSSet *chosen = [NSSet setWithArray:want[@"calendars"]];
    if (may[0] == GRANTED && (chosen.count || [want[@"all_calendars"] boolValue])) {
        NSArray<EKCalendar *> *all = [store calendarsForEntityType:EKEntityTypeEvent];
        now[@"calendars"] = sources(all, now);
        NSMutableArray *in = [NSMutableArray new];
        for (EKCalendar *one in all) if ([chosen containsObject:one.calendarIdentifier]) [in addObject:one];
        now[@"events"] = events(in, [want[@"from"] longLongValue], [want[@"days"] longLongValue], now);
    }
    void (^done)(void) = ^{
        if (access_to(EKEntityTypeEvent) != [now[@"calendar_access"] intValue] || access_to(EKEntityTypeReminder) != [now[@"reminder_access"] intValue]) {
            soon();
            return;
        }
        NSData *data = json(now);
        if ([data isEqual:last]) return;
        last = data;
        tell(data);
    };
    NSString *list = want[@"list"];
    if (may[1] != GRANTED || (!list.length && ![want[@"all_lists"] boolValue])) { done(); return; }
    // Nothing could be taken from a list that can't be changed.
    NSMutableArray<EKCalendar *> *lists = [NSMutableArray new];
    EKCalendar *from = nil;
    for (EKCalendar *one in [store calendarsForEntityType:EKEntityTypeReminder]) {
        if (!one.allowsContentModifications) continue;
        [lists addObject:one];
        if ([one.calendarIdentifier isEqualToString:list]) from = one;
    }
    now[@"lists"] = sources(lists, now);
    if (!from) { done(); return; }
    __weak EKEventStore *used = store;
    [store fetchRemindersMatchingPredicate:[store predicateForIncompleteRemindersWithDueDateStarting:nil ending:nil calendars:@[from]] completion:^(NSArray<EKReminder *> *found) {
        dispatch_async(line, ^{
            // The entries only live as long as the store they are from.
            if (turn != look || !used || used != store) return;
            if (access_to(EKEntityTypeReminder) == GRANTED) now[@"entries"] = entries(found, now);
            done();
        });
    }];
}

// Changes come in bursts.
static void soon(void) {
    if (waiting || !want) return;
    waiting = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 200 * NSEC_PER_MSEC), line, ^{ @autoreleasepool { read_all(); } });
}

// ---- From Blood, on the main thread ----

uint32_t zonu_events_start(const uint8_t *folder, size_t length) {
#ifndef TESTING
    // Asking without these words would end Zonu.
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    if (![NSBundle.mainBundle.bundlePath.pathExtension isEqualToString:@"app"] || !info[@"NSCalendarsFullAccessUsageDescription"] || !info[@"NSRemindersFullAccessUsageDescription"]) return 0;
#endif
    scope = [[NSString alloc] initWithBytes:folder length:length encoding:NSUTF8StringEncoding];
    answers = [NSMutableArray new];
    line = dispatch_queue_create("nu.zo.events", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0));
    deleting = dispatch_group_create();
    // It may have been allowed or taken back in System Settings, and Calendar may have fetched something.
    [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        dispatch_async(line, ^{ soon(); });
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:NSSystemTimeZoneDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        [NSTimeZone resetSystemTimeZone];
        dispatch_async(line, ^{ soon(); });
    }];
    return 1;
}

void zonu_events_want(const uint8_t *bytes, size_t length) {
    NSDictionary *it = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:bytes length:length] options:0 error:NULL];
    if (![it isKindOfClass:NSDictionary.class]) return;
    dispatch_async(line, ^{ @autoreleasepool {
        want = it;
        last = nil;
        read_all();
    } });
}

uint64_t zonu_events_take(uint8_t *out, size_t room) {
    NSData *next = answers.firstObject;
    if (!next || room < next.length) return next.length;
    [next getBytes:out length:next.length];
    [answers removeObjectAtIndex:0];
    return next.length;
}

// Asks if nobody has yet, and goes on with `then` once there is an answer.
static void ask(EKEntityType type, void (^then)(void)) {
    static EKEventStore *asking[2];
    int which = type == EKEntityTypeReminder;
    if (asking[which]) return;
    int now[2];
    look_again(now);
    if (now[which] != UNASKED) { then(); return; }
    asking[which] = STORE;
    void (^answered)(BOOL, NSError *) = ^(BOOL yes, NSError *error) { dispatch_async(line, ^{ @autoreleasepool { asking[which] = nil; then(); } }); };
    if (type == EKEntityTypeEvent) [asking[which] requestFullAccessToEventsWithCompletion:answered];
    else [asking[which] requestFullAccessToRemindersWithCompletion:answered];
}

void zonu_events_allow(uint32_t which) {
    dispatch_async(line, ^{ @autoreleasepool {
        ask(which ? EKEntityTypeReminder : EKEntityTypeEvent, ^{
            last = nil;
            read_all();
        });
    } });
}

// The words for what became of one entry.
static NSString *delete_one(NSString *id, NSString *stamp) {
    EKCalendarItem *it = [store calendarItemWithIdentifier:id];
    // Read anew: someone may have changed it a second ago, on this Mac or on a phone.
    if (!it) return access_to(EKEntityTypeReminder) == GRANTED ? @"gone" : @"failed";
    if (![it refresh]) return @"failed";
    if (![it isKindOfClass:NSClassFromString(@"EKReminder")]) return @"failed";
    if (!stamp.length || [(EKReminder *)it isCompleted] || ![entry((EKReminder *)it)[@"stamp"] isEqualToString:stamp]) return @"changed";
    if (!it.calendar.allowsContentModifications || access_to(EKEntityTypeReminder) != GRANTED) return @"failed";
    if ([store removeReminder:(EKReminder *)it commit:YES error:NULL]) return @"gone";
    [store reset];
    return @"failed";
}

void zonu_events_delete(const uint8_t *bytes, size_t length) {
    NSArray<NSDictionary *> *all = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:bytes length:length] options:0 error:NULL];
    if (![all isKindOfClass:NSArray.class]) return;
    dispatch_group_async(deleting, line, ^{ @autoreleasepool {
        int may[2];
        look_again(may);
        // What is being read at the moment would still have them.
        look++;
        NSMutableDictionary *answer = [@{@"kind": @"removed", @"gone": [NSMutableArray new], @"changed": [NSMutableArray new], @"failed": [NSMutableArray new]} mutableCopy];
        for (NSDictionary *one in all) [answer[may[1] == GRANTED ? delete_one(one[@"entry"], one[@"stamp"]) : @"failed"] addObject:one[@"entry"]];
        tell(json(answer));
        last = nil;
        read_all();
    } });
}

// Everything in Reminders, to be copied.
void zonu_events_library(uint32_t done) {
    dispatch_async(line, ^{ @autoreleasepool {
        uint64_t turn = ++reading;
        int may[2];
        look_again(may);
        NSMutableDictionary *answer = [@{@"kind": @"library", @"reminder_access": @(may[1])} mutableCopy];
        // Refresh the Inbox too, but only Settings can ask for permission.
        last = nil;
        read_all();
        if (may[1] != GRANTED) { tell(json(answer)); return; }
        answer[@"lists"] = sources([store calendarsForEntityType:EKEntityTypeReminder], answer);
        NSPredicate *which = done ? [store predicateForRemindersInCalendars:nil] : [store predicateForIncompleteRemindersWithDueDateStarting:nil ending:nil calendars:nil];
        __weak EKEventStore *used = store;
        [used fetchRemindersMatchingPredicate:which completion:^(NSArray<EKReminder *> *found) {
            dispatch_async(line, ^{ @autoreleasepool {
                if (turn != reading) return;
                if (used && used == store && access_to(EKEntityTypeReminder) == GRANTED) answer[@"entries"] = entries(found, answer);
                if (!answer[@"entries"] || access_to(EKEntityTypeReminder) != GRANTED)
                    tell(json(@{@"kind": @"library", @"reminder_access": @(REFUSED)}));
                else tell(json(answer));
            } });
        }];
    } });
}

// ---- A day in Calendar ----

// Its own words for it: "view calendar at" a date. Neither a title nor an address of an event ever goes into a command.
static OSStatus go_to(pid_t pid, NSDate *when) {
    NSAppleEventDescriptor *who = [NSAppleEventDescriptor descriptorWithProcessIdentifier:pid];
    // The first time macOS asks here, and this waits for the person.
    OSStatus may = AEDeterminePermissionToAutomateTarget(who.aeDesc, typeWildCard, typeWildCard, true);
    if (may != noErr) return may;
    NSAppleEventDescriptor *event = [NSAppleEventDescriptor appleEventWithEventClass:'wrbt' eventID:'aec9' targetDescriptor:who
        returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [event setParamDescriptor:[NSAppleEventDescriptor descriptorWithDate:when] forKeyword:'wtdt'];
    // While Calendar is still starting it answers late, but goes there all the same.
    [event sendEventWithOptions:NSAppleEventSendWaitForReply | NSAppleEventSendNeverInteract | NSAppleEventSendDontRecord timeout:0.5 error:NULL];
    return noErr;
}

void zonu_events_show(int64_t day) {
    NSURL *app = [NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:@"com.apple.iCal"];
    if (!app) { tell(json(@{@"kind": @"calendar"})); return; }
    [NSWorkspace.sharedWorkspace openApplicationAtURL:app configuration:NSWorkspaceOpenConfiguration.configuration completionHandler:^(NSRunningApplication *it, NSError *error) {
        if (!it) { tell(json(@{@"kind": @"calendar"})); return; }
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ @autoreleasepool {
            if (go_to(it.processIdentifier, date(day, 12)) != noErr) tell(json(@{@"kind": @"day"}));
        } });
    }];
}

// ---- What is remembered on this Mac ----

static NSString *record_name(void) { return [@"ZonuEvents." stringByAppendingString:scope]; }

uint64_t zonu_events_load(uint8_t *out, size_t room) {
    NSData *data = [RECORD dataForKey:record_name()];
    if (data.length && room >= data.length) [data getBytes:out length:data.length];
    return data.length;
}

uint32_t zonu_events_save(const uint8_t *bytes, size_t length) {
    [RECORD setObject:[NSData dataWithBytes:bytes length:length] forKey:record_name()];
    // It has to be out of this process before the book is saved.
    return [RECORD synchronize] ? 1 : 0;
}

// Whatever isn't done by then is done at the next start.
void zonu_events_finish(void) {
    if (deleting) dispatch_group_wait(deleting, dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC));
}
