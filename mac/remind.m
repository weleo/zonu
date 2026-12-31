// Hands reminders to macOS ahead of time, so that they come at their minute even when Zonu isn't running, and keeps what
// was chosen in a notification until Blood asks. The toolkit can only show one at once, without buttons.
// Which reminders there are is worked out in core/remind.blood. Main thread only, except where a block says otherwise.
#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>

void zonu_wake(void);

// mac/remind_test.m puts something else in their place.
#ifndef CENTER
#define CENTER UNUserNotificationCenter.currentNotificationCenter
#define RECORD NSUserDefaults.standardUserDefaults
#endif

enum { NOTHING, SHOW, DONE, QUARTER, HOUR, THREE_HOURS, TOMORROW, FIRED };

// Identifiers are SCOPE.ID.MINUTE.CREATED. The scope stands for the folder with the to-dos: a trial copy with another folder
// leaves the reminders of the real one alone.
static NSString *scope;
static NSMutableArray<NSArray<NSNumber *> *> *chosen;
static NSDictionary *wanted;
// Due ones that wait for the next hand-over.
static NSMutableArray<NSDictionary *> *overdue;
static BOOL busy, stale, rings, refused;

static void on_main(void (^block)(void)) {
    if (NSThread.isMainThread) block(); else dispatch_async(dispatch_get_main_queue(), block);
}

static void hand_over(void);

static NSString *name_of(NSDictionary *alarm) { return [NSString stringWithFormat:@"%@.%@.%@.%@", scope, alarm[@"id"], alarm[@"at"], alarm[@"created"]]; }

static void tell(uint32_t what, NSString *name) {
    NSArray<NSString *> *part = [name componentsSeparatedByString:@"."];
    if (part.count != 4 || ![part[0] isEqualToString:scope]) return;
    on_main(^{
        [chosen addObject:@[@(what), @(strtoull(part[1].UTF8String, NULL, 10)), @(part[2].longLongValue), @(part[3].longLongValue)]];
        zonu_wake();
    });
}

@interface ZonuNotices : NSObject <UNUserNotificationCenterDelegate>
@end

@implementation ZonuNotices
- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))done {
    NSDictionary<NSString *, NSNumber *> *acts = @{UNNotificationDefaultActionIdentifier: @(SHOW), @"done": @(DONE), @"quarter": @(QUARTER),
                                                   @"hour": @(HOUR), @"hours": @(THREE_HOURS), @"tomorrow": @(TOMORROW)};
    NSNumber *what = acts[response.actionIdentifier];
    if (what) tell(what.unsignedIntValue, response.notification.request.identifier);
    done();
}
// Only asked while Zonu is in front. It rings by itself then, and at once instead of with its next look at the clock.
- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notice
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done {
    tell(FIRED, notice.request.identifier);
    done(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList);
}
@end

// Before the first window: what was clicked while Zonu wasn't running is only told to who listens when it has started.
// `labels` are those of the buttons, a line each. Returns 0 without a bundle, where macOS has no notifications.
uint32_t zonu_remind_start(const uint8_t *folder, size_t folder_length, const uint8_t *labels, size_t length) {
#ifndef TESTING
    if (!NSBundle.mainBundle.bundleIdentifier || ![NSBundle.mainBundle.bundlePath.pathExtension isEqualToString:@"app"]) return 0;
#endif
    @autoreleasepool {
        static ZonuNotices *listener;
        scope = [[NSString alloc] initWithBytes:folder length:folder_length encoding:NSUTF8StringEncoding];
        chosen = [NSMutableArray new];
        overdue = [NSMutableArray new];
        listener = [ZonuNotices new];
        CENTER.delegate = listener;
        NSArray<NSString *> *label = [[[NSString alloc] initWithBytes:labels length:length encoding:NSUTF8StringEncoding] componentsSeparatedByString:@"\n"];
        NSMutableArray<UNNotificationAction *> *buttons = [NSMutableArray new];
        for (NSString *name in @[@"done", @"quarter", @"hour", @"hours", @"tomorrow"])
            [buttons addObject:[UNNotificationAction actionWithIdentifier:name title:label[buttons.count] options:UNNotificationActionOptionNone]];
        [CENTER setNotificationCategories:[NSSet setWithObject:[UNNotificationCategory categoryWithIdentifier:@"reminder" actions:buttons
            intentIdentifiers:@[] options:UNNotificationCategoryOptionNone]]];
        // It may have been allowed in System Settings meanwhile.
        [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (refused && wanted && !busy) hand_over();
        }];
        return 1;
    }
}

// The next minute at which the clock on the wall shows `at`. In spring an hour is missing; what is set in it comes after it.
static NSDateComponents *moment(int64_t at) {
    NSCalendarUnit units = NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute;
    NSCalendar *plain = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    plain.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
    NSDateComponents *parts = [plain components:units fromDate:[NSDate dateWithTimeIntervalSince1970:at * 60.0]];
    NSCalendar *here = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    NSDate *date = [here dateFromComponents:parts];
    if (!date) return parts;
    // Without a calendar of its own, which would tie it to the time zone of today, the trigger goes by the user's calendar.
    NSCalendar *theirs = NSCalendar.currentCalendar;
    if (![theirs.calendarIdentifier isEqualToString:NSCalendarIdentifierGregorian]) units |= NSCalendarUnitEra;
    return [theirs components:units fromDate:date];
}

static UNNotificationRequest *request(NSDictionary *alarm, BOOL now, BOOL sound) {
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = alarm[@"title"];
    content.body = alarm[@"note"];
    content.categoryIdentifier = @"reminder";
    // The bell of the app itself, which mac/bundle.sh puts beside its icon.
    if (sound) content.sound = [NSBundle.mainBundle pathForResource:@"Reminder" ofType:@"wav"] ? [UNNotificationSound soundNamed:@"Reminder.wav"] : UNNotificationSound.defaultSound;
    UNNotificationTrigger *when = now ? nil : [UNCalendarNotificationTrigger triggerWithDateMatchingComponents:moment([alarm[@"at"] longLongValue]) repeats:NO];
    return [UNNotificationRequest requestWithIdentifier:name_of(alarm) content:content trigger:when];
}

static BOOL ours(NSString *name) { return [name hasPrefix:[scope stringByAppendingString:@"."]]; }

// The reminders macOS has taken, so that none is shown again that was dismissed while Zonu wasn't running.
static NSString *record_name(void) { return [@"ZonuReminders." stringByAppendingString:scope]; }

// The time of a snoozed occurrence belongs to this Mac, alongside its list of handed-over reminders.
static NSString *snooze_name(void) { return [@"ZonuSnoozes." stringByAppendingString:scope]; }

uint64_t zonu_remind_load(uint8_t *out, size_t room) {
    NSData *data = [RECORD dataForKey:snooze_name()];
    if (data.length && room >= data.length) [data getBytes:out length:data.length];
    return data.length;
}

void zonu_remind_save(const uint8_t *json, size_t length) {
    [RECORD setObject:[NSData dataWithBytes:json length:length] forKey:snooze_name()];
}

// Let a final hand-over finish when quitting right after an edit. Never wait indefinitely for permission.
void zonu_remind_finish(void) {
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:0.5];
    while (busy && end.timeIntervalSinceNow > 0)
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
}

static void finish(void) {
    busy = NO;
    if (stale) hand_over();
}

static void compare(NSArray<UNNotificationRequest *> *waiting, NSArray<UNNotification *> *shown) {
    // The newest plan: macOS may have asked for a long time, and reminders came due meanwhile.
    NSDictionary *plan = wanted;
    stale = NO;
    NSArray<NSString *> *before = [RECORD arrayForKey:record_name()] ?: @[];
    NSMutableDictionary<NSString *, UNNotificationRequest *> *old = [NSMutableDictionary new];
    for (UNNotificationRequest *one in waiting) if (ours(one.identifier)) old[one.identifier] = one;
    NSMutableArray<UNNotificationRequest *> *fresh = [NSMutableArray new];
    NSMutableSet<NSString *> *taken = [NSMutableSet new], *keep = [NSMutableSet new];
    BOOL sound = [plan[@"sound"] boolValue];
    for (NSDictionary *alarm in plan[@"next"]) {
        UNNotificationRequest *new = request(alarm, NO, sound), *was = old[new.identifier];
        [keep addObject:new.identifier];
        // Its minute has just begun, so macOS would never show it. The next plan has it among the late ones.
        if (![(UNCalendarNotificationTrigger *)new.trigger nextTriggerDate]) {
            if (was || [before containsObject:new.identifier]) [taken addObject:new.identifier];
            continue;
        }
        // The minute is in the identifier. A clock that was changed since can't be: the trigger follows it by itself.
        if (was && [was.content.title isEqualToString:new.content.title] && [was.content.body ?: @"" isEqualToString:new.content.body]
            && !was.content.sound == !new.content.sound) [taken addObject:new.identifier];
        else [fresh addObject:new];
    }
    NSMutableSet<NSString *> *seen = [NSMutableSet setWithArray:before], *due = [NSMutableSet new];
    for (UNNotification *one in shown) [seen addObject:one.request.identifier];
    [seen addObjectsFromArray:old.allKeys];
    for (NSDictionary *one in plan[@"due"]) {
        [due addObject:name_of(one)];
        if ([seen containsObject:name_of(one)]) [taken addObject:name_of(one)];
    }
    for (NSDictionary *alarm in overdue) if ([due containsObject:name_of(alarm)] && ![seen containsObject:name_of(alarm)]) [fresh addObject:request(alarm, YES, sound)];
    [overdue removeAllObjects];

    NSMutableArray<NSString *> *gone = [NSMutableArray new], *old_news = [NSMutableArray new];
    // One that is due this very minute may still be on its way.
    for (NSString *name in old) if (![keep containsObject:name] && ![due containsObject:name]) [gone addObject:name];
    for (UNNotification *one in shown) if (ours(one.request.identifier) && ![due containsObject:one.request.identifier]) [old_news addObject:one.request.identifier];
    if (gone.count) [CENTER removePendingNotificationRequestsWithIdentifiers:gone];
    if (old_news.count) [CENTER removeDeliveredNotificationsWithIdentifiers:old_news];

    dispatch_group_t all = dispatch_group_create();
    for (UNNotificationRequest *one in fresh) {
        dispatch_group_enter(all);
        [CENTER addNotificationRequest:one withCompletionHandler:^(NSError *error) {
            on_main(^{
                if (!error && !one.trigger) [taken addObject:one.identifier];
                dispatch_group_leave(all);
            });
        }];
    }
    dispatch_group_notify(all, dispatch_get_main_queue(), ^{
        // macOS may confirm one and still not keep it. Only what it lists counts, so that Zonu shows the others itself.
        [CENTER getPendingNotificationRequestsWithCompletionHandler:^(NSArray<UNNotificationRequest *> *kept) {
            on_main(^{
                for (UNNotificationRequest *one in kept) if ([keep containsObject:one.identifier]) [taken addObject:one.identifier];
                NSArray<NSString *> *after = [taken.allObjects sortedArrayUsingSelector:@selector(compare:)];
                if (![after isEqualToArray:before]) [RECORD setObject:after forKey:record_name()];
                finish();
            });
        }];
    });
}

static void allowed(UNNotificationSettings *now) {
    BOOL yes = now.authorizationStatus == UNAuthorizationStatusAuthorized || now.authorizationStatus == UNAuthorizationStatusProvisional;
    rings = now.authorizationStatus == UNAuthorizationStatusAuthorized && now.soundSetting == UNNotificationSettingEnabled && [wanted[@"sound"] boolValue];
    refused = !yes;
    if (!yes) {
        // Nothing waits any more. If it is allowed again, what is due then is shown late rather than never.
        if ([RECORD arrayForKey:record_name()].count) [RECORD setObject:@[] forKey:record_name()];
        [overdue removeAllObjects];
        finish();
        return;
    }
    [CENTER getPendingNotificationRequestsWithCompletionHandler:^(NSArray<UNNotificationRequest *> *waiting) {
        [CENTER getDeliveredNotificationsWithCompletionHandler:^(NSArray<UNNotification *> *shown) {
            on_main(^{ compare(waiting, shown); });
        }];
    }];
}

// One at a time. A plan that comes meanwhile takes its turn afterwards, and only the newest does.
static void hand_over(void) {
    busy = YES;
    stale = NO;
    BOOL any = [wanted[@"next"] count] || overdue.count;
    [CENTER getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *now) {
        // macOS asks the first time there is something to remind of, not at the start.
        if (now.authorizationStatus != UNAuthorizationStatusNotDetermined || !any) {
            on_main(^{ allowed(now); });
            return;
        }
        [CENTER requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound completionHandler:^(BOOL yes, NSError *error) {
            [CENTER getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *then) { on_main(^{ allowed(then); }); }];
        }];
    }];
}

// Takes `Alarms` of core/remind.blood as JSON.
void zonu_remind_plan(const uint8_t *json, size_t length) {
    @autoreleasepool {
        NSDictionary *plan = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:json length:length] options:0 error:nil];
        if (!scope || ![plan isKindOfClass:NSDictionary.class]) return;
        wanted = plan;
        [overdue addObjectsFromArray:plan[@"late"]];
        stale = YES;
        if (!busy) hand_over();
    }
}

// What was chosen longest ago, and for which reminder. NOTHING if there is no more.
uint32_t zonu_remind_next(uint64_t *id, int64_t *at, int64_t *created) {
    NSArray<NSNumber *> *first = chosen.firstObject;
    if (!first) return NOTHING;
    [chosen removeObjectAtIndex:0];
    *id = first[1].unsignedLongLongValue;
    *at = first[2].longLongValue;
    *created = first[3].longLongValue;
    return first[0].unsignedIntValue;
}

// Whether macOS plays the sound of a reminder now, so that Zonu doesn't as well.
uint32_t zonu_remind_rings(void) { return rings && !NSApp.active; }
