// Local descriptors only. Never send an event or launch an app.
#import "script.m"
#include <assert.h>

void zonu_wake(void) {}
uint32_t zonu_language(void) { return 0; }

static NSDictionary *decode(AE *event) {
    int32_t error;
    return readCommand(event, &error);
}

static AE *command(OSType suite, OSType op) {
    return [AE appleEventWithEventClass:suite eventID:op targetDescriptor:[AE nullDescriptor]
                               returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
}

static AE *make(AE *record) {
    AE *event = command('core', 'crel');
    [event setParamDescriptor:[AE descriptorWithTypeCode:'Ztdo'] forKeyword:'kocl'];
    [event setParamDescriptor:record forKeyword:'prdt'];
    return event;
}

static AE *spec(OSType kind, OSType form, AE *key, AE *base) {
    AE *obj = [AE recordDescriptor];
    [obj setDescriptor:[AE descriptorWithTypeCode:kind] forKeyword:keyAEDesiredClass];
    [obj setDescriptor:[AE descriptorWithEnumCode:form] forKeyword:keyAEKeyForm];
    [obj setDescriptor:key forKeyword:keyAEKeyData];
    [obj setDescriptor:base forKeyword:keyAEContainer];
    return [obj coerceToDescriptorType:typeObjectSpecifier];
}

static void collections(void) {
    AE *root = [AE nullDescriptor];
    AE *examined = [AE descriptorWithDescriptorType:typeObjectBeingExamined bytes:NULL length:0];
    AE *left = spec(typeProperty, formPropertyID, [AE descriptorWithTypeCode:'Zsts'], examined);
    AE *comparison = [AE recordDescriptor];
    [comparison setDescriptor:[AE descriptorWithEnumCode:kAEEquals] forKeyword:keyAECompOperator];
    [comparison setDescriptor:left forKeyword:keyAEObject1];
    [comparison setDescriptor:[AE descriptorWithEnumCode:'Zcmp'] forKeyword:keyAEObject2];
    AE *equal = [comparison coerceToDescriptorType:typeCompDescriptor];
    AE *todos = spec('Ztdo', formTest, equal, root);
    AE *count = command('core', 'cnte');
    [count setParamDescriptor:todos forKeyword:keyDirectObject];
    [count setParamDescriptor:[AE descriptorWithTypeCode:'cobj'] forKeyword:keyAEObjectClass];
    NSDictionary *where = decode(count)[@"path"][0];
    // The two events of `repeat with x in to dos`, and the second with a test in between.
    AE *every = spec('Ztdo', formAbsolutePosition, [AE descriptorWithDescriptorType:typeAbsoluteOrdinal
        bytes:&(OSType){kAEAll} length:sizeof(OSType)], root);
    AE *each = command('core', 'cnte');
    [each setParamDescriptor:every forKeyword:keyDirectObject];
    [each setParamDescriptor:[AE descriptorWithTypeCode:cObject] forKeyword:keyAEObjectClass];
    assert([decode(each)[@"path"] isEqual:@[selector(@"todo", @"all", @"")]]);
    AE *second = [AE descriptorWithInt32:2];
    assert([path(spec(cObject, formAbsolutePosition, second, every), nil) isEqual:@[selector(@"todo", @"index", @"2")]]);
    NSArray *tested = path(spec(cObject, formAbsolutePosition, second, todos), nil);
    assert(tested.count == 2 && [tested[1] isEqual:selector(@"todo", @"index", @"2")]);
    assert(!path(spec(cObject, formAbsolutePosition, second, spec('Ztdo', formAbsolutePosition, second, root)), nil));
    assert([where[@"property"] isEqual:@"status"] && [where[@"key"] isEqual:@"completed"]);
    [comparison setDescriptor:[AE descriptorWithString:@"completed"] forKeyword:keyAEObject2];
    assert(!whose(@"todo", [comparison coerceToDescriptorType:typeCompDescriptor]));

    AE *terms = [AE listDescriptor];
    [terms insertDescriptor:equal atIndex:0];
    AE *logic = [AE recordDescriptor];
    [logic setDescriptor:terms forKeyword:keyAELogicalTerms];
    [logic setDescriptor:[AE descriptorWithEnumCode:kAENOT] forKeyword:keyAELogicalOperator];
    assert([whose(@"todo", [logic coerceToDescriptorType:typeLogicalDescriptor])[@"op"] isEqual:@"ne"]);
    [terms insertDescriptor:equal atIndex:0];
    [logic setDescriptor:terms forKeyword:keyAELogicalTerms];
    assert(!whose(@"todo", [logic coerceToDescriptorType:typeLogicalDescriptor]));
    [logic setDescriptor:[AE descriptorWithEnumCode:kAEAND] forKeyword:keyAELogicalOperator];
    assert(!whose(@"todo", [logic coerceToDescriptorType:typeLogicalDescriptor]));

    AE *remove = command('core', 'delo');
    [remove setParamDescriptor:todos forKeyword:keyDirectObject];
    assert(decode(remove));
    uint32_t sensitive = kAECaseConsiderMask;
    [remove setAttributeDescriptor:[AE descriptorWithDescriptorType:typeUInt32 bytes:&sensitive length:4] forKeyword:enumConsidsAndIgnores];
    assert(!decode(remove));

    AE *batch = [AE listDescriptor];
    AE *first = spec('Ztdo', formAbsolutePosition, [AE descriptorWithInt32:1], root);
    [batch insertDescriptor:first atIndex:0];
    [batch insertDescriptor:spec('Ztdo', formUniqueID, [AE descriptorWithString:@"2"], root) atIndex:0];
    remove = command('core', 'delo');
    [remove setParamDescriptor:batch forKeyword:keyDirectObject];
    assert([decode(remove)[@"paths"] count] == 2);
    [batch insertDescriptor:spec(typeProperty, formPropertyID, [AE descriptorWithTypeCode:'Zprj'], first) atIndex:0];
    [remove setParamDescriptor:batch forKeyword:keyDirectObject];
    assert(!decode(remove)); // never turn a request to detach a project into a deletion
    [batch insertDescriptor:root atIndex:1];
    [remove setParamDescriptor:batch forKeyword:keyDirectObject];
    assert(!decode(remove));
}

int main(void) {
    @autoreleasepool {
        collections();
        AE *empty = command('Zonu', 'Zemp');
        assert([decode(empty)[@"verb"] isEqual:@"empty"]);
        assert(!decode(command('xxxx', 'Zemp')));
        [empty setParamDescriptor:[AE nullDescriptor] forKeyword:keyDirectObject];
        assert(!decode(empty));
        empty = command('Zonu', 'Zemp');
        [empty setAttributeDescriptor:[AE descriptorWithString:@"Inbox"] forKeyword:'subj'];
        assert(!decode(empty));
        AE *quick = command('Zonu', 'Zqck');
        [quick setParamDescriptor:[AE descriptorWithEnumCode:kAEYes] forKeyword:'Zaut'];
        assert([decode(quick)[@"autofill"] isEqual:@YES]);
        [quick setParamDescriptor:[AE descriptorWithEnumCode:kAENo] forKeyword:'Zaut'];
        assert([decode(quick)[@"autofill"] isEqual:@NO]);
        [quick setParamDescriptor:[AE descriptorWithString:@"yes"] forKeyword:'Zaut'];
        assert(!decode(quick));
        NSString *minute = @"28928880";
        assert([field(nil, 'Zfin', dateReply(minute, NO)) isEqual:minute]);
        assert(!field(nil, 'Zfin', [AE descriptorWithInt32:42]));
        AE *record = [AE recordDescriptor];
        [record setDescriptor:[AE descriptorWithString:@"Keep"] forKeyword:'pnam'];
        assert([decode(make(record))[@"fields"][@"name"] isEqual:@"Keep"]);
        // An invalid field must reject the entire edit, even beside a valid title.
        const OSType keys[] = {'ID  ', 'Zdue', 'Zstr', 'Zsts', 'Zprj', 'xxxx', 0};
        for (const OSType *key = keys; *key; key++) {
            AE *bad = [record copy];
            [bad setDescriptor:[AE descriptorWithString:@"42"] forKeyword:*key];
            int32_t error;
            assert(!readCommand(make(bad), &error));
            assert(error == (*key == 'ID  ' ? errAENotModifiable : errAEWrongDataType));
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
