// Tries mac/events.m on made-up calendars and Reminders, so that nothing is asked and nothing real is deleted: ./mac/events_test.sh
#import <EventKit/EventKit.h>

@interface Thing : NSObject
@property NSString *calendarIdentifier, *calendarItemIdentifier, *title, *notes, *location;
@property id source, calendar;
@property CGColorRef CGColor;
@property BOOL allowsContentModifications, hasAttendees, hasRecurrenceRules, stays;
@property (getter=isAllDay) BOOL allDay;
@property (getter=isCompleted) BOOL completed;
@property NSArray *attendees, *alarms;
@property NSDate *startDate, *endDate, *creationDate, *completionDate, *lastModifiedDate;
@property NSDateComponents *dueDateComponents, *startDateComponents;
@property EKEventStatus status;
@property NSURL *URL;
@property NSInteger priority;
@end
@implementation Thing
- (BOOL)isKindOfClass:(Class)it { return it == NSClassFromString(@"EKReminder") || [super isKindOfClass:it]; }
- (BOOL)refresh { return YES; }
@end

static EKAuthorizationStatus may[2];
static int opened, asked, read_events;
static BOOL yes;
static NSMutableDictionary<NSString *, Thing *> *reminders;
static NSArray<Thing *> *calendars, *lists, *dates;

@interface Store : NSObject
@end
@implementation Store
- (instancetype)init { opened++; return [super init]; }
- (NSArray *)calendarsForEntityType:(EKEntityType)type { return type == EKEntityTypeEvent ? calendars : lists; }
- (NSPredicate *)predicateForEventsWithStartDate:(NSDate *)a endDate:(NSDate *)b calendars:(NSArray *)in { return [NSPredicate predicateWithBlock:^(Thing *it, id _) { return [in containsObject:it.calendar]; }]; }
- (NSArray *)eventsMatchingPredicate:(NSPredicate *)which { read_events++; return [dates filteredArrayUsingPredicate:which]; }
- (NSPredicate *)predicateForIncompleteRemindersWithDueDateStarting:(NSDate *)a ending:(NSDate *)b calendars:(NSArray *)in { return [NSPredicate predicateWithBlock:^(Thing *it, id _) { return (BOOL)(!it.completed && (!in || [in containsObject:it.calendar])); }]; }
- (NSPredicate *)predicateForRemindersInCalendars:(NSArray *)in { return [NSPredicate predicateWithValue:YES]; }
- (id)fetchRemindersMatchingPredicate:(NSPredicate *)which completion:(void (^)(NSArray *))then {
    NSArray *found = [reminders.allValues filteredArrayUsingPredicate:which];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{ then(found); });
    return nil;
}
- (id)calendarItemWithIdentifier:(NSString *)id { return reminders[id]; }
- (BOOL)removeReminder:(Thing *)it commit:(BOOL)now error:(NSError **)error {
    if (it.stays) { *error = [NSError errorWithDomain:@"EKErrorDomain" code:6 userInfo:nil]; return NO; }
    [reminders removeObjectForKey:it.calendarItemIdentifier];
    return YES;
}
- (void)reset {}
- (void)answer:(int)which then:(void (^)(BOOL, NSError *))then {
    asked++;
    may[which] = yes ? EKAuthorizationStatusFullAccess : EKAuthorizationStatusDenied;
    then(yes, nil);
}
- (void)requestFullAccessToEventsWithCompletion:(void (^)(BOOL, NSError *))then { [self answer:0 then:then]; }
- (void)requestFullAccessToRemindersWithCompletion:(void (^)(BOOL, NSError *))then { [self answer:1 then:then]; }
@end

@interface Record : NSObject
@property NSMutableDictionary *all;
@end
@implementation Record
- (NSData *)dataForKey:(NSString *)key { return self.all[key]; }
- (void)setObject:(id)it forKey:(NSString *)key { self.all[key] = it; }
- (BOOL)synchronize { return YES; }
@end

static Record *record;
static int woken;

#define TESTING
#define STORE ((EKEventStore *)[Store new])
#define STATUS(type) may[type == EKEntityTypeReminder]
#define RECORD record
#import "events.m"

void zonu_wake(void) { woken++; }

static int broken;
#define CHECK(it) do { if (!(it)) { fprintf(stderr, "line %d: %s\n", __LINE__, #it); broken = 1; } } while (0)

// The next answer, or nil after half a second without one.
static NSDictionary *next(void) {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:0.5];
    while (!answers.count && until.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    NSUInteger n = zonu_events_take(NULL, 0);
    if (!n) return nil;
    NSMutableData *data = [NSMutableData dataWithLength:n];
    CHECK(zonu_events_take(data.mutableBytes, n) == n);
    return [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
}

static void pass(void (*to)(const uint8_t *, size_t), id it) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:it options:0 error:NULL];
    to(data.bytes, data.length);
}

static Thing *source(NSString *id, NSString *title, BOOL open) {
    Thing *it = [Thing new];
    it.calendarIdentifier = id; it.title = title; it.allowsContentModifications = open;
    return it;
}

static Thing *reminder(NSString *id, NSString *title, Thing *list) {
    Thing *it = [Thing new];
    it.calendarItemIdentifier = id; it.title = title; it.calendar = list;
    it.creationDate = it.lastModifiedDate = [NSDate dateWithTimeIntervalSince1970:1700000000];
    reminders[id] = it;
    return it;
}

int main(void) { @autoreleasepool {
    record = [Record new];
    record.all = [NSMutableDictionary new];
    reminders = [NSMutableDictionary new];
    Thing *work = source(@"work", @"Work", YES), *home = source(@"home", @"Home", YES), *shop = source(@"shop", @"Shopping", YES), *shut = source(@"shut", @"Birthdays", NO);
    calendars = @[work, home];
    lists = @[shop, shut];
    Thing *meeting = [Thing new], *party = [Thing new];
    meeting.calendarItemIdentifier = @"m"; meeting.calendar = work;
    // Half a character, and more than any row shows.
    meeting.title = [[NSString stringWithCharacters:(unichar[]){ 0xD800 } length:1] stringByPaddingToLength:900 withString:@"x" startingAtIndex:0];
    meeting.startDate = NSDate.date; meeting.endDate = [NSDate dateWithTimeIntervalSinceNow:3600];
    party.calendarItemIdentifier = @"p"; party.calendar = home; party.title = @"Party"; party.startDate = meeting.startDate; party.endDate = meeting.endDate;
    dates = @[meeting, party];
    reminder(@"a", @"Milk", shop); reminder(@"b", @"Bread", shop); reminder(@"c", @"Eggs", shop).stays = YES; reminder(@"z", @"Cake", shut);

    CHECK(zonu_events_start((const uint8_t *)"test", 4) == 1);
    CHECK(next() == nil && opened == 0);
    // Refused or not asked yet: an answer, no store, and no question unless someone wants it.
    NSDictionary *wanted = @{@"calendars": @[@"work"], @"list": @"shop", @"from": @20000, @"days": @8, @"all_calendars": @YES, @"all_lists": @YES};
    may[0] = EKAuthorizationStatusDenied;
    pass(zonu_events_want, wanted);
    NSDictionary *it = next();
    CHECK([it[@"calendar_access"] intValue] == REFUSED && [it[@"reminder_access"] intValue] == UNASKED && !it[@"events"] && !it[@"entries"]);
    CHECK(opened == 0 && asked == 0);
    yes = NO;
    zonu_events_allow(1);
    CHECK([next()[@"reminder_access"] intValue] == REFUSED && asked == 1);
    zonu_events_library(0);
    CHECK([next()[@"kind"] isEqual:@"now"]);
    it = next();
    CHECK([it[@"kind"] isEqual:@"library"] && !it[@"entries"] && asked == 1);

    // Allowed in System Settings meanwhile.
    may[0] = may[1] = EKAuthorizationStatusFullAccess;
    pass(zonu_events_want, wanted);
    it = next();
    CHECK([it[@"calendars"] count] == 2 && [it[@"events"] count] == 1 && [it[@"events"][0][@"title"] length] <= 400);
    // A list that can't be changed is not offered.
    CHECK([it[@"lists"] count] == 1 && [it[@"entries"] count] == 3);
    NSMutableDictionary *stamps = [NSMutableDictionary new];
    for (NSDictionary *one in it[@"entries"]) stamps[one[@"id"]] = one[@"stamp"];
    // Nothing changed, so nothing is said.
    int before = read_events;
    for (int n = 0; n < 50; n++) [NSNotificationCenter.defaultCenter postNotificationName:@"EKEventStoreChangedNotification" object:nil];
    CHECK(next() == nil && read_events <= before + 2);

    // Changed on a phone a moment ago, already gone, not to be deleted, and as it was taken.
    reminders[@"b"].notes = @"Rye";
    pass(zonu_events_delete, @[@{@"entry": @"a", @"stamp": stamps[@"a"]}, @{@"entry": @"b", @"stamp": stamps[@"b"]}, @{@"entry": @"c", @"stamp": stamps[@"c"]}, @{@"entry": @"gone", @"stamp": @"x"}]);
    it = next();
    CHECK([it[@"kind"] isEqual:@"removed"]);
    CHECK([it[@"gone"] isEqual:(@[@"a", @"gone"])] && [it[@"changed"] isEqual:@[@"b"]] && [it[@"failed"] isEqual:@[@"c"]]);
    CHECK(!reminders[@"a"] && reminders[@"b"] && reminders[@"c"] && reminders[@"z"]);
    CHECK([next()[@"entries"] count] == 2);

    // Everything, also what is done and what can't be changed. Nothing goes.
    reminders[@"b"].completed = YES;
    zonu_events_library(1);
    it = next();
    if ([it[@"kind"] isEqual:@"now"]) it = next();
    CHECK([it[@"entries"] count] == 3 && reminders.count == 3);
    while (next()) {}

    // Taken back while Zonu runs: nothing is shown any more, and nothing deleted.
    may[0] = may[1] = EKAuthorizationStatusDenied;
    pass(zonu_events_delete, @[@{@"entry": @"c", @"stamp": stamps[@"c"]}]);
    CHECK([next()[@"failed"] isEqual:@[@"c"]] && reminders.count == 3);
    it = next();
    CHECK([it[@"calendar_access"] intValue] == REFUSED && !it[@"events"] && !it[@"entries"]);

    // What isn't JSON is no reason to stop.
    zonu_events_want((const uint8_t *)"{", 1);
    zonu_events_delete((const uint8_t *)"{", 1);
    zonu_events_save((const uint8_t *)"abc", 3);
    uint8_t kept[3];
    CHECK(zonu_events_load(kept, 3) == 3 && !memcmp(kept, "abc", 3));
    zonu_events_finish();
    CHECK(next() == nil && woken > 0);
    if (!broken) puts("ok");
    return broken;
} }
