// Tries mac/front.m on questions this process answers itself, so that nothing is asked of another app: ./mac/front_test.sh
#import "front.m"

void zonu_wake(void) {}

static NSMutableArray<NSString *> *heard;
static NSTimeInterval delay;
static NSAppleEventDescriptor *(^say)(NSString *);

// "pnam of acTa of cwin 1"
static NSString *words(NSAppleEventDescriptor *it) {
    it = [it coerceToDescriptorType:typeAERecord];
    if (!it.numberOfItems) return @"";
    NSAppleEventDescriptor *data = [it descriptorForKeyword:keyAEKeyData], *kind = [it descriptorForKeyword:keyAEDesiredClass];
    BOOL named = [it descriptorForKeyword:keyAEKeyForm].enumCodeValue == formPropertyID;
    NSString *(^code)(OSType) = ^(OSType c) { char s[] = { c >> 24, c >> 16, c >> 8, c, 0 }; return @(s); };
    NSString *me = named ? code(data.typeCodeValue) : [NSString stringWithFormat:@"%@ %d", code(kind.typeCodeValue), data.int32Value];
    NSString *in = words([it descriptorForKeyword:keyAEContainer]);
    return in.length ? [NSString stringWithFormat:@"%@ of %@", me, in] : me;
}

@interface Other : NSObject
@end
@implementation Other
- (void)get:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    NSString *what = words([event paramDescriptorForKeyword:keyDirectObject]);
    [heard addObject:what];
    if (delay) [NSThread sleepForTimeInterval:delay];
    NSAppleEventDescriptor *it = say(what);
    if (it) [reply setParamDescriptor:it forKeyword:keyDirectObject];
    else [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithInt32:errAENoSuchObject] forKeyword:keyErrorNumber];
}
@end

static NSArray *ask(NSDictionary *q) {
    __block NSArray *found;
    __block BOOL done = NO;
    heard = [NSMutableArray new];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSArray *all = look((Asked){ getpid(), NSProcessInfo.processInfo.systemUptime + patience }, q);
        dispatch_async(dispatch_get_main_queue(), ^{ found = all; done = YES; });
    });
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:5];
    while (!done && end.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
    if (!done) { puts("no answer after 5 s"); exit(1); }
    return found;
}

#define CHECK(x) do { if (!(x)) { printf("line %d: %s\n%s\n", __LINE__, #x, heard.description.UTF8String); return 1; } } while (0)

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        Other *other = [Other new];
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:other andSelector:@selector(get:reply:) forEventClass:kAECoreSuite andEventID:kAEGetData];
        NSAppleEventDescriptor *(^str)(NSString *) = ^(NSString *s) { return [NSAppleEventDescriptor descriptorWithString:s]; };

        NSDictionary *safari = @{@"root": @"docu", @"url": @"pURL", @"title": @"pnam", @"web": @YES};
        NSDictionary *chrome = @{@"root": @"cwin", @"via": @"acTa", @"url": @"URL ", @"title": @"pnam", @"mode": @"mode", @"web": @YES};
        NSDictionary *mail = @{@"kind": @"Mail"}, *finder = @{@"kind": @"Finder"}, *doc = @{@"kind": @"Document"};
        say = ^(NSString *what) { return [what hasPrefix:@"pURL"] ? str(@"https://zo.nu/") : str(@"Zonu"); };
        NSArray *zonu = @[@{@"url": @"https://zo.nu/", @"title": @"Zonu"}];
        CHECK([ask(safari) isEqual:zonu]);
        CHECK([heard isEqual:(@[@"pURL of docu 1", @"pnam of docu 1"])]);

        say = ^(NSString *what) { return [what hasPrefix:@"URL "] ? str(@"https://zo.nu/") : str(@"Zonu"); };
        CHECK([ask(chrome) isEqual:zonu]);
        CHECK([heard isEqual:(@[@"mode of cwin 1", @"URL  of acTa of cwin 1", @"pnam of acTa of cwin 1"])]);
        // Neither the address nor the title of an incognito page is asked for.
        say = ^(NSString *what) { return [what hasPrefix:@"mode"] ? str(@"incognito") : str(@"https://zo.nu/"); };
        CHECK(ask(chrome).count == 0 && [heard isEqual:@[@"mode of cwin 1"]]);

        say = ^(NSString *what) {
            if ([what isEqual:@"slct"]) {
                NSAppleEventDescriptor *all = [NSAppleEventDescriptor listDescriptor];
                [all insertDescriptor:first('mssg') atIndex:0];
                return all;
            }
            return [what hasPrefix:@"meid"] ? str(@"a+b/c%@zo.nu") : str(@"Bread");
        };
        CHECK([ask(mail) isEqual:(@[@{@"url": @"message://%3Ca%2Bb%2Fc%25%40zo.nu%3E", @"title": @"Bread"}])]);

        say = ^(NSString *what) {
            NSAppleEventDescriptor *all = [NSAppleEventDescriptor listDescriptor];
            for (int i = 0; i < 150; i++) [all insertDescriptor:[NSAppleEventDescriptor descriptorWithFileURL:[NSURL fileURLWithPath:@"/tmp/a b"]] atIndex:0];
            return all;
        };
        NSArray *some = ask(finder);
        CHECK(some.count == most && [some[0] isEqual:(@{@"url": @"file:///tmp/a%20b", @"title": @"a b"})] && [heard isEqual:@[@"sele"]]);
        // fileURLValue would turn a broken escape into %25, or hide a control in an escape.
        for (NSString *url in @[@"file:///tmp/a%zz", @"file:///tmp/a\nb", @"file:///tmp/a b"]) {
            say = ^(NSString *what) {
                return [NSAppleEventDescriptor descriptorWithDescriptorType:typeFileURL data:[url dataUsingEncoding:NSUTF8StringEncoding]];
            };
            CHECK(ask(finder).count == 0);
        }
        // Do not rewrite %00 into %2500. The note will refuse it as it stands.
        say = ^(NSString *what) {
            return [NSAppleEventDescriptor descriptorWithDescriptorType:typeFileURL data:[@"file:///tmp/a%00b" dataUsingEncoding:NSUTF8StringEncoding]];
        };
        NSArray *nul = ask(finder);
        CHECK(!nul.count || [nul.firstObject[@"url"] isEqual:@"file:///tmp/a%00b"]);

        say = ^(NSString *what) { return [what hasPrefix:@"ppth"] ? str(@"/tmp/a b") : nil; };
        CHECK([ask(doc) isEqual:(@[@{@"url": @"file:///tmp/a%20b", @"title": @"a b"}])]);
        // An unsaved document, and an app that doesn't know the words.
        say = ^(NSString *what) { return [what hasPrefix:@"ppth"] ? str(@"Untitled") : nil; };
        CHECK(ask(doc).count == 0);
        say = ^NSAppleEventDescriptor *(NSString *what) { return nil; };
        for (NSDictionary *q in @[safari, chrome, mail, finder, doc]) CHECK(ask(q).count == 0);

        // The clock runs for all questions together.
        delay = 0.3;
        say = ^(NSString *what) { return str(@"https://zo.nu/"); };
        NSTimeInterval start = NSProcessInfo.processInfo.systemUptime;
        ask(safari);
        CHECK(NSProcessInfo.processInfo.systemUptime - start < patience + 0.4);
        delay = 0;

        // Permission may be requested, the answer may follow once, and nothing comes for a panel that is gone.
        void (^turn)(void) = ^{ [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; };
        answers = [NSMutableArray new]; answered = NO; current = 7;
        answer(7, @"Asking", @"Safari", nil); answer(7, @"Found", @"Safari", zonu); answer(7, @"Nothing", @"Safari", nil); answer(6, @"Found", @"Old", zonu);
        for (int i = 0; i < 5; i++) turn();
        CHECK(answers.count == 2);
        uint8_t raw[4096];
        size_t n = zonu_front_take(raw, 0);
        CHECK(n > 0 && answers.count == 2 && zonu_front_take(raw, sizeof raw) == n && answers.count == 1);
        zonu_front_forget();
        CHECK(zonu_front_take(raw, sizeof raw) == 0);
        answer(7, @"Found", @"Safari", zonu); turn(); turn();
        CHECK(answers.count == 0);
        // A permission question already read stays pending until the actual reply.
        answers = [NSMutableArray new]; answered = NO; current = 9;
        answer(9, @"Asking", @"Safari", nil); turn(); turn();
        CHECK(zonu_front_take(raw, sizeof raw) > 0 && answers.count == 0 && !answered);
        answer(9, @"Found", @"Safari", zonu); turn(); turn();
        CHECK(answers.count == 1 && answered);
        puts("ok");
    }
    return 0;
}
