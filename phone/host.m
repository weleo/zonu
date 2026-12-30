// Ding on an iPhone: Blood's own host, and what it doesn't do yet. It has no pictures, no sounds, no autocorrect, and
// no text of more than one line, so the note is written in a text view of the system.
//
// Included and not copied, because its insides are needed here. `phone/build.sh` puts them in build/phone/ui.
#import <Foundation/Foundation.h>
// Blood's host complains in the log about pictures on every frame, which would slow down scrolling. It is wrong anyway:
// `blood_ui_image` below uploads them.
static void hostSays(NSString *format, ...) {
    if ([format hasPrefix:@"Blood iOS: image uploads"]) return;
    va_list more;
    va_start(more, format);
    NSLogv(format, more);
    va_end(more);
}
#define NSLog hostSays
#include "ui/ios/BloodViewController.m"
#undef NSLog
#import <AVFAudio/AVFAudio.h>

// ---- What phone/bridge.blood asks for ----

int64_t ding_phone_minute(void) {
    NSDate *now = NSDate.date;
    return (int64_t)floor((now.timeIntervalSince1970 + [NSTimeZone.localTimeZone secondsFromGMTForDate:now]) / 60);
}

// Only asked while a surface is at work.
uint32_t ding_phone_dark(void) {
    return [activeSurfaces().objectEnumerator.nextObject traitCollection].userInterfaceStyle == UIUserInterfaceStyleDark;
}

// ---- What Blood's host leaves out ----

uint64_t blood_ui_image(uint64_t h, uint64_t image, const uint8_t *rgba, uint64_t n, uint64_t wide, uint64_t tall) {
    BloodSurface *s = surface(h);
    return s && s.renderer ? ui_metal_upload_image(s.renderer, (uint32_t)image, rgba, n, (uint32_t)wide, (uint32_t)tall) : 0;
}

// ---- The note ----

@interface DingNote : UIViewController <UITextViewDelegate>
@property(nonatomic) UITextView *paper;
@property(nonatomic, copy) void (^written)(NSString *text, BOOL done);
@end

static UIColor *noteColor(uint32_t which) {
    return [UIColor colorWithDynamicProvider:^(UITraitCollection *traits) {
        float c[4] = { 0 };
        ding_phone_color(which, traits.userInterfaceStyle == UIUserInterfaceStyleDark, c, 4);
        CGFloat rgba[] = { c[0], c[1], c[2], c[3] };
        CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceLinearSRGB);
        CGColorRef color = CGColorCreate(space, rgba);
        UIColor *made = [UIColor colorWithCGColor:color];
        CGColorRelease(color);
        CGColorSpaceRelease(space);
        return made;
    }];
}

@implementation DingNote
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Note";
    self.view.backgroundColor = _paper.backgroundColor = noteColor(0);
    _paper.textColor = noteColor(1);
    _paper.tintColor = noteColor(2);
    _paper.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _paper.adjustsFontForContentSizeCategory = YES;
    _paper.textContainerInset = UIEdgeInsetsMake(16, 16, 16, 16);
    _paper.alwaysBounceVertical = YES;
    _paper.delegate = self;
    _paper.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_paper];
    [NSLayoutConstraint activateConstraints:@[
        [_paper.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [_paper.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_paper.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_paper.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor]
    ]];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(done)];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [_paper becomeFirstResponder];
}
- (void)done { [self dismissViewControllerAnimated:YES completion:nil]; }
// Also after swiping it away.
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (self.navigationController.isBeingDismissed) _written(_paper.text, YES);
}
- (void)textViewDidChange:(UITextView *)view { _written(view.text, NO); }
@end

// ---- The window ----

@interface DingSurface : BloodSurface
@property(nonatomic, weak) DingNote *note;
@end

@implementation DingSurface
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.input.autocorrectionType = UITextAutocorrectionTypeYes;
    // Would be written in the hidden field, where nobody sees it.
    self.input.inlinePredictionType = UITextInlinePredictionTypeNo;
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    // Without this an iPhone with 120 pictures a second shows only 60 of them.
    self.link.preferredFrameRateRange = CAFrameRateRangeMake(80, 120, 120);
}

- (void)save { [self send:Tick mods:0 a:fixed(self.size.width) b:fixed(self.size.height) text:nil]; }

- (void)suspend:(NSNotification *)notification {
    if (self.handle && !self.suspended) {
        ding_phone_leave(self.handle);
        [self save];
    }
    [super suspend:notification];
}

- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b text:(NSData *)text atNs:(uint64_t)now {
    if (![super send:kind mods:mods a:a b:b text:text atNs:now]) return NO;
    if (!_note && ding_phone_note(self.handle, NULL, 0)) [self openNote];
    return YES;
}

- (void)openNote {
    uint64_t n = ding_phone_note(self.handle, NULL, 0) - 1;
    NSMutableData *text = [NSMutableData dataWithLength:n];
    ding_phone_note(self.handle, text.mutableBytes, n);
    DingNote *note = [DingNote new];
    note.paper = [UITextView new];
    note.paper.text = [[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding];
    __weak DingSurface *me = self;
    note.written = ^(NSString *words, BOOL done) {
        DingSurface *s = me;
        if (!s.handle) return;
        NSData *utf8 = [words dataUsingEncoding:NSUTF8StringEncoding];
        ding_phone_write(s.handle, utf8.bytes, utf8.length, done);
        [NSObject cancelPreviousPerformRequestsWithTarget:s selector:@selector(save) object:nil];
        // Not after every letter: that would only slow the keyboard down.
        if (done) [s save]; else [s performSelector:@selector(save) withObject:nil afterDelay:0.5];
    };
    _note = note;
    [self.window.rootViewController presentViewController:[[UINavigationController alloc] initWithRootViewController:note] animated:YES completion:nil];
}
@end

@interface DingController : UIViewController
@end

@implementation DingController {
    DingSurface *_surface;
}
// Like Blood's own controller, which only makes surfaces of its own kind.
- (void)viewDidLoad {
    [super viewDidLoad];
    _surface = [[DingSurface alloc] initWithFrame:CGRectZero];
    _surface.snapshotURL = [self book];
    _surface.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_surface];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_surface.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [_surface.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [_surface.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [_surface.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor]
    ]];
}
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

// Where the to-dos are kept. A file that can't be read is put aside and never written over.
- (NSURL *)book {
    NSFileManager *files = NSFileManager.defaultManager;
#if TARGET_OS_MACCATALYST
    // On the Mac this would be next to the real to-dos.
    NSString *home = NSProcessInfo.processInfo.environment[@"DING_HOME"];
    if (!home.length) { NSLog(@"ding: DING_HOME isn't set"); exit(1); }
    NSURL *folder = [NSURL fileURLWithPath:home isDirectory:YES];
#else
    NSURL *folder = [files URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
#endif
    [files createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:NULL];
    NSURL *book = [folder URLByAppendingPathComponent:@"ding-phone.json"];
    NSData *saved = [NSData dataWithContentsOfURL:book];
    if (saved && !ding_phone_reads(saved.bytes, saved.length)) {
        NSURL *aside = [folder URLByAppendingPathComponent:[NSString stringWithFormat:@"damaged-%lld.json", ding_phone_minute()]];
        [files moveItemAtURL:book toURL:aside error:NULL];
    }
    return book;
}
@end

@interface DingScene : UIResponder <UIWindowSceneDelegate>
@property(nonatomic) UIWindow *window;
@end

@implementation DingScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = [DingController new];
    [self.window makeKeyAndVisible];
}
@end

@interface DingApp : UIResponder <UIApplicationDelegate>
@end

@implementation DingApp
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    // Music goes on, and the switch for silence silences Ding.
    [AVAudioSession.sharedInstance setCategory:AVAudioSessionCategoryAmbient error:NULL];
    return YES;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"DingApp"); }
}
