// Local descriptors only. Never send an event or launch an app.
#import "script.m"
#include <assert.h>

void zonu_wake(void) {}
uint32_t zonu_language(void) { return 0; }

static AE *make(AE *record) {
    AE *event = [AE appleEventWithEventClass:'core' eventID:'crel' targetDescriptor:[AE nullDescriptor]
                                   returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [event setParamDescriptor:[AE descriptorWithTypeCode:'Ztdo'] forKeyword:'kocl'];
    [event setParamDescriptor:record forKeyword:'prdt'];
    return event;
}

int main(void) {
    @autoreleasepool {
        AE *record = [AE recordDescriptor];
        [record setDescriptor:[AE descriptorWithString:@"Keep"] forKeyword:'pnam'];
        assert([decode(make(record))[@"fields"][@"name"] isEqual:@"Keep"]);
        // An invalid field must reject the entire edit, even beside a valid title.
        const OSType keys[] = {'ID  ', 'Zdue', 'Zstr', 'Zsts', 'Zprj', 'xxxx', 0};
        for (const OSType *key = keys; *key; key++) {
            AE *bad = [record copy];
            [bad setDescriptor:[AE descriptorWithString:@"42"] forKeyword:*key];
            assert(!decode(make(bad)));
        }
        AE *extra = make(record);
        [extra setParamDescriptor:[AE nullDescriptor] forKeyword:'xxxx'];
        assert(!decode(extra));
        // A malformed text descriptor cannot become an empty value or a shorter ID.
        assert(!text([AE descriptorWithDescriptorType:typeUnicodeText bytes:"1\0x" length:3]));
        assert(!text([AE descriptorWithDescriptorType:typeUTF8Text bytes:"\xff" length:1]));
        assert(!text([AE descriptorWithInt32:42]));
        assert(!field([NSMutableDictionary new], 'Zstr', [AE descriptorWithDescriptorType:typeBoolean bytes:"\2" length:1]));
        NSString *large = [@"" stringByPaddingToLength:262145 withString:@"a" startingAtIndex:0];
        [record setDescriptor:[AE descriptorWithString:large] forKeyword:'Znts'];
        assert(!decode(make(record)));

        AE *ref = encode(@{@"type":@"ref", @"kind":@"todo", @"text":@"42"});
        assert([path(ref, nil).firstObject[@"key"] isEqual:@"42"]);
        for (int i = 0; i < 12; i++) {
            AE *outer = [ref copy];
            [outer setDescriptor:ref forKeyword:keyAEContainer];
            ref = outer;
        }
        assert(!path(ref, nil));

        // A command whose script gave up waiting is dropped, not done late.
        uint8_t out[1];
        pending = [NSData dataWithBytes:"x" length:1];
        arrived = NSProcessInfo.processInfo.systemUptime;
        patience = 60;
        assert(zonu_script_take(out, 0) == 1 && pending);
        arrived -= 61;
        assert(zonu_script_take(out, 1) == 0 && !pending);
    }
}
