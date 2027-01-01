// Tries mac/remind.m on a made-up Notification Center, so that nothing is asked and nothing rings: ./mac/remind_test.sh
#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>

@interface Settings : NSObject
@property UNAuthorizationStatus authorizationStatus;
@property UNNotificationSetting soundSetting;
@end
@implementation Settings
@end

@interface Shown : NSObject
@property UNNotificationRequest *request;
@end
@implementation Shown
@end

@interface Center : NSObject
@property (weak) id delegate;
@property Settings *settings;
@property NSMutableDictionary<NSString *, UNNotificationRequest *> *waiting, *shown;
@property int asked, added;
// Set while the question stands on the screen.
@property BOOL hold;
// Confirms what it is given and forgets it.
@property BOOL forgets;
@property (copy) void (^answer)(void);
@end
@implementation Center
- (void)setNotificationCategories:(NSSet *)all {}
- (void)getNotificationSettingsWithCompletionHandler:(void (^)(id))then { then(self.settings); }
- (void)requestAuthorizationWithOptions:(UNAuthorizationOptions)options completionHandler:(void (^)(BOOL, NSError *))then {
    self.asked++;
    Settings *now = self.settings;
    self.answer = ^{ now.authorizationStatus = UNAuthorizationStatusAuthorized; then(YES, nil); };
    if (!self.hold) self.answer();
}
- (void)getPendingNotificationRequestsWithCompletionHandler:(void (^)(id))then { then(self.waiting.allValues); }
- (void)getDeliveredNotificationsWithCompletionHandler:(void (^)(id))then {
    NSMutableArray *all = [NSMutableArray new];
    for (UNNotificationRequest *one in self.shown.allValues) { Shown *it = [Shown new]; it.request = one; [all addObject:it]; }
    then(all);
}
- (void)removePendingNotificationRequestsWithIdentifiers:(NSArray *)names { [self.waiting removeObjectsForKeys:names]; }
- (void)removeDeliveredNotificationsWithIdentifiers:(NSArray *)names { [self.shown removeObjectsForKeys:names]; }
- (void)addNotificationRequest:(UNNotificationRequest *)one withCompletionHandler:(void (^)(NSError *))then {
    self.added++;
    if (!self.forgets || !one.trigger) (one.trigger ? self.waiting : self.shown)[one.identifier] = one;
    then(nil);
}
@end

@interface Record : NSObject
@property NSMutableDictionary *all;
@end
@implementation Record
- (NSData *)dataForKey:(NSString *)key { return self.all[key]; }
- (NSArray *)arrayForKey:(NSString *)key { return self.all[key]; }
- (void)setObject:(id)it forKey:(NSString *)key { self.all[key] = it; }
@end

static Center *center;
static Record *record;
#define TESTING
#define CENTER center
#define RECORD record
#include "remind.m"

void zonu_wake(void) {}

static int bad;
static void same(NSString *what, id is, id should) {
    if ([is isEqual:should]) return;
    fprintf(stderr, "failed: %s is %s, not %s\n", what.UTF8String, [is description].UTF8String, [should description].UTF8String);
    bad = 1;
}

static NSString *names(NSDictionary *all) { return [[all.allKeys sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@" "]; }

// `next`, `late` and `due` as ID@MINUTE=TITLE.
static NSArray *list(NSString *line) {
    NSMutableArray *out = [NSMutableArray new];
    for (NSString *one in [line componentsSeparatedByString:@" "]) {
        if (!one.length) continue;
        NSArray<NSString *> *half = [one componentsSeparatedByString:@"="], *part = [half[0] componentsSeparatedByString:@"@"];
        [out addObject:@{@"id": @(part[0].longLongValue), @"created": @42, @"at": @(part[1].longLongValue), @"title": half.count > 1 ? half[1] : @"", @"note": @""}];
    }
    return out;
}

static void settle(void) {
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:5];
    while (busy && end.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    if (busy) { fprintf(stderr, "failed: the plan was never handed over\n"); exit(1); }
}

static void offer(NSString *next, NSString *late, NSString *due) {
    NSData *json = [NSJSONSerialization dataWithJSONObject:@{@"on": @YES, @"sound": @YES, @"next": list(next), @"late": list(late), @"due": list(due)} options:0 error:nil];
    zonu_remind_plan(json.bytes, json.length);
}

static void plan(NSString *next, NSString *late, NSString *due) {
    offer(next, late, due);
    settle();
}

static void start(void) {
    const char *buttons = "Complete\nIn 15 Minutes\nIn 1 Hour\nIn 3 Hours\nTomorrow";
    zonu_remind_start((const uint8_t *)"me", 2, (const uint8_t *)buttons, strlen(buttons));
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        center = [Center new];
        center.settings = [Settings new];
        center.settings.soundSetting = UNNotificationSettingEnabled;
        center.waiting = [NSMutableDictionary new];
        center.shown = [NSMutableDictionary new];
        record = [Record new];
        record.all = [NSMutableDictionary new];
        // 2100-01-01 09:00 on the wall.
        const long at = 68374620;
        NSString *(^of)(NSString *) = ^(NSString *line) { return [line stringByReplacingOccurrencesOfString:@"T" withString:@(at).stringValue]; };
        start();

        plan(@"", @"", @"");
        same(@"asking without a reminder", @(center.asked), @0);
        plan(of(@"1@T=Milk 2@T=Bread"), @"", @"");
        same(@"asking with the first", @(center.asked), @1);
        same(@"what waits", names(center.waiting), of(@"me.1.T.42 me.2.T.42"));
        NSDateComponents *when = [(UNCalendarNotificationTrigger *)center.waiting[of(@"me.1.T.42")].trigger dateComponents];
        same(@"the time on the wall", ([NSString stringWithFormat:@"%ld-%ld-%ld %ld:%ld", when.year, when.month, when.day, when.hour, when.minute]), @"2100-1-1 9:0");
        // It stays nine o'clock on a journey.
        UNCalendarNotificationTrigger *nine = (id)center.waiting[of(@"me.1.T.42")].trigger;
        NSTimeZone *home = NSTimeZone.defaultTimeZone;
        NSTimeInterval gap = 0;
        for (NSString *place in @[@"Europe/Berlin", @"America/New_York"]) {
            NSTimeZone.defaultTimeZone = [NSTimeZone timeZoneWithName:place];
            gap = nine.nextTriggerDate.timeIntervalSinceReferenceDate - gap;
        }
        NSTimeZone.defaultTimeZone = home;
        same(@"hours between nine in Berlin and in New York", @(gap / 3600), @6);

        // The same again costs nothing, another title replaces, a missing one goes. Those of another folder stay.
        int before = center.added;
        center.waiting[@"other.1.5"] = [UNNotificationRequest requestWithIdentifier:@"other.1.5" content:[UNNotificationContent new] trigger:center.waiting[of(@"me.1.T.42")].trigger];
        plan(of(@"1@T=Milk 2@T=Bread"), @"", @"");
        same(@"handed over twice", @(center.added), @(before));
        plan(of(@"1@T=Oat"), @"", @"");
        same(@"the new title", center.waiting[of(@"me.1.T.42")].content.title, @"Oat");
        same(@"what still waits", names(center.waiting), of(@"me.1.T.42 other.1.5"));

        // It came while Zonu wasn't running and was dismissed: not again. One macOS never had comes late, once.
        [center.waiting removeObjectForKey:of(@"me.1.T.42")];
        start();
        plan(@"", of(@"1@T=Oat 3@7=Tea"), of(@"1@T 3@7"));
        same(@"what is shown", names(center.shown), @"me.3.7.42");
        [center.shown removeAllObjects];
        start();
        plan(@"", of(@"1@T=Oat 3@7=Tea"), of(@"1@T 3@7"));
        same(@"what is shown again", names(center.shown), @"");

        // Done in Zonu: its notification goes, that of another folder doesn't.
        center.shown[@"me.3.7.42"] = [UNNotificationRequest requestWithIdentifier:@"me.3.7.42" content:[UNNotificationContent new] trigger:nil];
        center.shown[@"other.3.7"] = [UNNotificationRequest requestWithIdentifier:@"other.3.7" content:[UNNotificationContent new] trigger:nil];
        plan(@"", @"", @"");
        same(@"what is left", names(center.shown), @"other.3.7");

        // Not allowed: nothing is handed over, and nothing counts as shown.
        center.settings.authorizationStatus = UNAuthorizationStatusDenied;
        before = center.added;
        plan(of(@"4@T=Rice"), @"5@8=Late", @"5@8");
        same(@"handed over though denied", @(center.added), @(before));
        same(@"the record", record.all[@"ZonuReminders.me"], @[]);

        // Allowed in System Settings meanwhile: handed over when Zonu comes to the front.
        center.settings.authorizationStatus = UNAuthorizationStatusAuthorized;
        [NSNotificationCenter.defaultCenter postNotificationName:NSApplicationDidBecomeActiveNotification object:nil];
        settle();
        same(@"what waits once allowed", names(center.waiting), of(@"me.4.T.42 other.1.5"));

        // It comes due while macOS still asks: shown once that is allowed.
        center.settings.authorizationStatus = UNAuthorizationStatusNotDetermined;
        center.hold = YES;
        [center.shown removeAllObjects];
        offer(@"6@9=Soon", @"", @"");
        offer(@"", @"6@9=Soon", @"6@9");
        same(@"what is shown before the answer", names(center.shown), @"");
        center.answer();
        settle();
        same(@"what is shown after it", names(center.shown), @"me.6.9.42");
        // Its minute begins before macOS has it: not counted as handed over, so that it comes late.
        plan(@"7@9=Now", @"", @"");
        same(@"what never fires", @([record.all[@"ZonuReminders.me"] containsObject:@"me.7.9.42"]), @NO);
        plan(@"", @"7@9=Now", @"7@9");
        same(@"what is shown late", names(center.shown), @"me.7.9.42");

        // macOS confirms it and doesn't keep it: shown late instead.
        center.forgets = YES;
        plan(of(@"8@T=Lost"), @"", @"");
        center.forgets = NO;
        same(@"what macOS lost", @([record.all[@"ZonuReminders.me"] containsObject:of(@"me.8.T.42")]), @NO);
        plan(@"", of(@"8@T=Lost"), of(@"8@T"));
        same(@"what is shown instead", @([names(center.shown) containsString:of(@"me.8.T.42")]), @YES);

        // Quit immediately after a change, then reopen with the local snooze intact.
        const uint8_t snooze[] = "[1]";
        zonu_remind_save(snooze, sizeof snooze);
        offer(of(@"9@T=Eggs"), @"", @"");
        zonu_remind_finish();
        same(@"finished handing over before quitting", @(busy), @NO);
        [center.waiting removeAllObjects];
        start();
        uint8_t restored[sizeof snooze] = {};
        same(@"local record size", @(zonu_remind_load(NULL, 0)), @(sizeof snooze));
        zonu_remind_load(restored, sizeof restored);
        same(@"local record", @(memcmp(snooze, restored, sizeof snooze)), @0);
        plan(of(@"9@T=Eggs"), @"", @"");
        same(@"missing at restart", names(center.waiting), of(@"me.9.T.42"));

        // What was chosen, only for this folder.
        tell(DONE, @"other.9.9.42");
        tell(QUARTER, @"me.4.99.42");
        uint64_t id = 0; int64_t minute = 0, created = 0;
        same(@"the choice", @(zonu_remind_next(&id, &minute, &created)), @(QUARTER));
        same(@"its to-do", @(id), @4);
        same(@"its minute", @(minute), @99);
        same(@"when made", @(created), @42);
        same(@"the next choice", @(zonu_remind_next(&id, &minute, &created)), @(NOTHING));
        if (!bad) puts("ok: mac/remind.m");
        return bad;
    }
}
