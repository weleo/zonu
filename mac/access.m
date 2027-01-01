// AppKit needs real NSAccessibility objects with stable identities for the controls
// drawn into a single Metal view. Queries never call into a drawing or editing turn.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>

void zonu_wake(void);

// The wire layout of ui.engine.A11yNode. Coordinates are in window points from the top.
typedef struct {
    uint64_t key, parent;
    float x, y, w, h;
    uint32_t label, length, value, size, index, count;
    uint8_t role, flags;
    uint16_t reserved;
    uint32_t amount;
} Node;
_Static_assert(sizeof(Node) == 64, "ui.engine.A11yNode");
enum { Group, Grid, Scroll, List, Row, Heading, Label, Button, Field, Check, Dialog,
       Embed, Radio, Image, Area, Toolbar, Menu, Search, Folder, Slider, Link };
enum { Checked = 1, Expanded = 2, Selected = 4, Disabled = 8, Context = 64 };
enum { FocusAction, PressAction, MenuAction, MoreAction, LessAction, LinkAction };

// Blood 0.0.26 creates this view itself (ui/mac/shell_mac.m).
@interface UiMetalView : NSView <NSTextInputClient>
@property(nonatomic, assign) uint64_t shellHandle;
@end

@class ZonuElement;
@interface ZonuSurface : NSAccessibilityElement <NSAccessibilityCustomRotorItemSearchDelegate>
@property(weak) NSView<NSTextInputClient> *input;
@property BOOL requested;
@property NSDictionary<NSNumber *, ZonuElement *> *elements;
@property NSArray *roots;
@property NSArray<ZonuElement *> *order;
@property(weak) ZonuElement *focused;
@property NSMutableArray<ZonuElement *> *queue;
@property NSMutableArray<NSNumber *> *actions;
@property(readonly) NSWindow *window;
@property CALayer *ring;
- (void)request;
- (void)refreshRing:(NSNotification *)note;
@end

@interface ZonuElement : NSAccessibilityElement
@property(weak) ZonuSurface *surface;
@property uint64_t key;
@property uint8_t kind;
@property BOOL context;
@property NSRect box;
@property NSRange selection; // Of a link: where it stands in the note.
@property NSData *stops;
@property CGFloat lineHeight;
- (BOOL)send:(uint8_t)action;
@end

static BOOL asked;
static NSMapTable<NSNumber *, ZonuSurface *> *surfaces;

// AppKit can start with the view under the pointer, the first responder or the
// window hierarchy. Route all three through the same lazy, non-drawing group.
@interface ZonuInput : UiMetalView
@end
@implementation ZonuInput
- (void)viewDidChangeEffectiveAppearance {
    [super viewDidChangeEffectiveAppearance];
    ZonuSurface *s = objc_getAssociatedObject(self, &surfaces);
    [s refreshRing:nil];
}
- (NSArray *)accessibilityChildren {
    ZonuSurface *s = [surfaces objectForKey:@(self.shellHandle)];
    return s ? @[s] : [super accessibilityChildren];
}
- (id)accessibilityHitTest:(NSPoint)p {
    return [[surfaces objectForKey:@(self.shellHandle)] accessibilityHitTest:p] ?: [super accessibilityHitTest:p];
}
- (id)accessibilityFocusedUIElement {
    return [[surfaces objectForKey:@(self.shellHandle)] accessibilityFocusedUIElement] ?: [super accessibilityFocusedUIElement];
}
@end

// Choose the edge with the higher contrast against the resolved system accent.
static CGFloat linearComponent(CGFloat c) {
    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

static CGFloat luminance(NSColor *c) {
    return 0.2126 * linearComponent(c.redComponent) + 0.7152 * linearComponent(c.greenComponent)
        + 0.0722 * linearComponent(c.blueComponent);
}

@implementation ZonuSurface
- (void)refreshRing:(NSNotification *)note {
    if (!_ring) return;
    // CGColor freezes the colour for the current drawing appearance. The loop
    // runs outside drawRect: and a window can differ from the application.
    [self.input.effectiveAppearance performAsCurrentDrawingAppearance:^{
        NSColor *ink = [NSColor.keyboardFocusIndicatorColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        NSColor *edge = luminance(ink) > 0.179 ? NSColor.blackColor : NSColor.whiteColor;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.ring.borderColor = [ink colorWithAlphaComponent:1].CGColor;
        self.ring.sublayers.firstObject.borderColor = edge.CGColor;
        [CATransaction commit];
    }];
}
- (NSWindow *)window { return self.input.window; }
- (id)accessibilityWindow { return self.window; }
- (id)accessibilityTopLevelUIElement { return self.window; }
- (NSRect)accessibilityFrame {
    return [self.window convertRectToScreen:[self.input convertRect:self.input.bounds toView:nil]];
}
- (void)reshow:(NSNotification *)note {
    if (_ring) _ring.hidden = !self.window.keyWindow;
    if (_requested) {
        if (self.window.keyWindow) NSApp.accessibilityApplicationFocusedUIElement = self.focused;
        else if (NSApp.accessibilityApplicationFocusedUIElement == self.focused)
            NSApp.accessibilityApplicationFocusedUIElement = nil;
    }
}
- (void)request {
    if (_requested) return;
    _requested = asked = YES;
    self.accessibilityCustomRotors = @[
        [[NSAccessibilityCustomRotor alloc] initWithRotorType:NSAccessibilityCustomRotorTypeList itemSearchDelegate:self],
        [[NSAccessibilityCustomRotor alloc] initWithRotorType:NSAccessibilityCustomRotorTypeTextField itemSearchDelegate:self],
        [[NSAccessibilityCustomRotor alloc] initWithRotorType:NSAccessibilityCustomRotorTypeLink itemSearchDelegate:self]
    ];
    _queue = [NSMutableArray new];
    _actions = [NSMutableArray new];
    zonu_wake();
}
- (NSArray *)accessibilityChildren {
    [self request];
    return _roots ?: @[];
}
// Use the system's localized names. Search in reading order, within the active dialog if any.
- (NSAccessibilityCustomRotorItemResult *)rotor:(NSAccessibilityCustomRotor *)rotor
                    resultForSearchParameters:(NSAccessibilityCustomRotorSearchParameters *)p {
    BOOL forward = p.searchDirection == NSAccessibilityCustomRotorSearchDirectionNext;
    id start = p.currentItem.targetElement;
    NSInteger at = start ? [self.order indexOfObjectIdenticalTo:start] : NSNotFound;
    if (at == NSNotFound) at = forward ? -1 : (NSInteger)self.order.count;
    while (true) {
        at += forward ? 1 : -1;
        if (at < 0 || at >= (NSInteger)self.order.count) return nil;
        ZonuElement *el = self.order[at];
        if (rotor.type == NSAccessibilityCustomRotorTypeList ? el.kind != List :
            rotor.type == NSAccessibilityCustomRotorTypeLink ? el.kind != Link :
            (el.kind != Field && el.kind != Search && el.kind != Area)) continue;
        if (p.filterString.length && ![el.accessibilityLabel localizedCaseInsensitiveContainsString:p.filterString]) continue;
        return [[NSAccessibilityCustomRotorItemResult alloc] initWithTargetElement:el];
    }
}
- (id)accessibilityFocusedUIElement { [self request]; return self.focused ?: self; }
- (id)accessibilityHitTest:(NSPoint)p {
    for (ZonuElement *el in self.accessibilityChildren.reverseObjectEnumerator)
        if (NSPointInRect(p, el.accessibilityFrame)) return [el accessibilityHitTest:p];
    return self;
}
@end

static BOOL noteQuery(SEL sel);

@implementation ZonuElement
- (BOOL)accessibilityNotifiesWhenDestroyed { return YES; }
- (id)accessibilityWindow { return self.surface.window; }
- (id)accessibilityTopLevelUIElement { return self.surface.window; }
- (NSRect)accessibilityFrame {
    return [self.surface.window convertRectToScreen:[self.surface.input convertRect:self.box toView:nil]];
}
- (id)accessibilityHitTest:(NSPoint)p {
    for (ZonuElement *el in self.accessibilityChildren.reverseObjectEnumerator)
        if (NSPointInRect(p, el.accessibilityFrame)) return [el accessibilityHitTest:p];
    return self;
}
- (BOOL)isAccessibilityFocused { return self.surface.window.keyWindow && self.surface.focused == self; }
- (void)setAccessibilityFocused:(BOOL)yes { if (yes && !self.isAccessibilityFocused) [self send:FocusAction]; }
- (BOOL)accessibilityPerformPress { return [self send:PressAction]; }
- (BOOL)accessibilityPerformShowMenu { return self.context ? [self send:MenuAction] : self.kind == Menu && [self send:PressAction]; }
- (BOOL)accessibilityPerformIncrement { return [self send:MoreAction]; }
- (BOOL)accessibilityPerformDecrement { return [self send:LessAction]; }
- (BOOL)isAccessibilitySelectorAllowed:(SEL)sel {
    if (noteQuery(sel)) return self.kind == Area;
    // Edits go through the focused text client. The snapshot itself is read-only.
    if (sel == @selector(setAccessibilityValue:) || sel == @selector(setAccessibilitySelectedTextRange:) ||
        sel == @selector(setAccessibilitySelectedText:) || sel == @selector(setAccessibilitySelected:) ||
        sel == @selector(setAccessibilityExpanded:) || sel == @selector(setAccessibilitySelectedChildren:)) return NO;
    if (sel == @selector(accessibilitySelectedTextRange) || sel == @selector(accessibilitySelectedText)
        || sel == @selector(accessibilityStringForRange:) || sel == @selector(accessibilityNumberOfCharacters))
        return self.kind == Field || self.kind == Search || self.kind == Area;
    if (sel == @selector(accessibilityPerformIncrement) || sel == @selector(accessibilityPerformDecrement)) return self.kind == Slider;
    if (sel == @selector(accessibilityPerformShowMenu)) return self.context || self.kind == Menu;
    if (sel == @selector(accessibilityPerformPress) || sel == @selector(setAccessibilityFocused:)) {
        switch (self.kind) {
            case Row: case Button: case Check: case Radio: case Menu: case Folder: return YES;
            case Link: return sel == @selector(accessibilityPerformPress);
            case Slider: return sel == @selector(setAccessibilityFocused:);
            case Field: case Search: case Area: return sel == @selector(setAccessibilityFocused:);
            default: return NO;
        }
    }
    return [super isAccessibilitySelectorAllowed:sel];
}
// Asked when an action comes in and again when its turn comes: much can happen in between.
- (BOOL)takes:(uint8_t)action {
    ZonuSurface *s = self.surface;
    NSWindow *modal = NSApp.modalWindow;
    if (!s || (modal && modal != s.window)) return NO;
    SEL selector = action == MoreAction ? @selector(accessibilityPerformIncrement) :
        action == LessAction ? @selector(accessibilityPerformDecrement) :
        action == MenuAction ? @selector(accessibilityPerformShowMenu) :
        action == PressAction ? @selector(accessibilityPerformPress) : @selector(setAccessibilityFocused:);
    return [self isAccessibilitySelectorAllowed:selector] && s.window.visible &&
        self.isAccessibilityEnabled && s.elements[@(self.key)] == self;
}
- (BOOL)send:(uint8_t)action {
    if (![self takes:action]) return NO;
    ZonuSurface *s = self.surface;
    [s.queue addObject:self];
    [s.actions addObject:@(action)];
    zonu_wake();
    return YES;
}
- (NSRange)accessibilitySelectedTextRange { return self.selection; }
- (NSInteger)accessibilityNumberOfCharacters { return [self.accessibilityValue isKindOfClass:NSString.class] ? [(NSString *)self.accessibilityValue length] : 0; }
- (NSString *)accessibilityStringForRange:(NSRange)range {
    NSString *text = self.accessibilityValue;
    if (![text isKindOfClass:NSString.class] || range.location > text.length || range.length > text.length - range.location) return nil;
    return [text substringWithRange:range];
}
- (NSString *)accessibilitySelectedText { return [self accessibilityStringForRange:self.selection]; }
@end

#include "access_text.m"

static void attach(uint64_t handle) {
    for (NSWindow *window in NSApp.windows) {
        for (NSView *view in window.contentView.subviews) {
            if (![view isKindOfClass:UiMetalView.class] || [(UiMetalView *)view shellHandle] != handle) continue;
            // Never replace a KVO or other subclass, or change the view's layout.
            if (object_getClass(view) != UiMetalView.class ||
                class_getInstanceSize(ZonuInput.class) != class_getInstanceSize(UiMetalView.class)) {
                NSLog(@"Zonu accessibility could not attach to %@", NSStringFromClass(object_getClass(view)));
                return;
            }
            ZonuSurface *s = [ZonuSurface new];
            s.input = (id)view;
            s.accessibilityRole = NSAccessibilityGroupRole;
            s.accessibilityParent = window;
            objc_setAssociatedObject(view, &surfaces, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (!surfaces) surfaces = [NSMapTable strongToWeakObjectsMapTable];
            [surfaces setObject:s forKey:@(handle)];
            object_setClass(view, ZonuInput.class);
            for (NSNotificationName name in @[NSWindowDidBecomeKeyNotification, NSWindowDidResignKeyNotification])
                [NSNotificationCenter.defaultCenter addObserver:s selector:@selector(reshow:) name:name object:window];
            return;
        }
    }
}

void zonu_ax_attach(uint64_t handle) {
    // Release the snapshot of NSApp.windows, including any Settings window, before returning to Blood.
    @autoreleasepool { attach(handle); }
}

bool zonu_ax_asked(void) { return asked; }
bool zonu_ax_wanted(uint64_t handle) { return [surfaces objectForKey:@(handle)].requested; }

// A border on the existing flipped Metal layer. No second window-sized backing
// store. The inside edge of the stroke is outside the caret and first glyph.
void zonu_ax_ring(uint64_t handle, float x, float y, float w, float h, float width, float edge, float radius) {
    ZonuSurface *s = [surfaces objectForKey:@(handle)];
    if (!s) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (w <= 0 || h <= 0) {
        [NSNotificationCenter.defaultCenter removeObserver:s name:NSSystemColorsDidChangeNotification object:nil];
        [s.ring removeFromSuperlayer];
        s.ring = nil;
    } else {
        if (!s.ring) {
            s.ring = [CALayer layer];
            [s.ring addSublayer:[CALayer layer]];
            [s.input.layer addSublayer:s.ring];
            [NSNotificationCenter.defaultCenter addObserver:s selector:@selector(refreshRing:)
                name:NSSystemColorsDidChangeNotification object:nil];
            [s refreshRing:nil];
        }
        s.ring.borderWidth = width;
        s.ring.cornerRadius = radius + width + edge;
        s.ring.frame = NSInsetRect(NSMakeRect(x, y, w, h), -width - edge, -width - edge);
        CALayer *line = s.ring.sublayers.firstObject;
        line.borderWidth = edge;
        line.cornerRadius = radius + edge;
        line.frame = NSInsetRect(s.ring.bounds, width, width);
        s.ring.hidden = !s.window.keyWindow;
    }
    [CATransaction commit];
}

uint64_t zonu_ax_action(uint64_t handle, uint8_t *action) {
    ZonuSurface *s = [surfaces objectForKey:@(handle)];
    while (s.queue.count) {
        ZonuElement *el = s.queue.firstObject;
        *action = s.actions.firstObject.unsignedCharValue;
        [s.queue removeObjectAtIndex:0];
        [s.actions removeObjectAtIndex:0];
        if ([el takes:*action]) {
            if (*action == PressAction && el.kind == Link) *action = LinkAction;
            return el.key;
        }
    }
    return 0;
}

static void leave(ZonuElement *el) {
    el.surface = nil;
    el.accessibilityParent = nil;
    el.accessibilityChildren = el.accessibilityVisibleChildren = el.accessibilitySelectedChildren = nil;
    el.accessibilityLabel = el.accessibilityValueDescription = nil;
    el.accessibilityValue = nil;
    el.stops = nil;
    NSAccessibilityPostNotification(el, NSAccessibilityUIElementDestroyedNotification);
}

// The restored book uses the same keys for other to-dos. Whoever still holds an element of
// the old one must not reach them with it, so the next tree starts from new elements.
void zonu_ax_forget(void) {
    @autoreleasepool {
        for (ZonuSurface *s in surfaces.objectEnumerator.allObjects) {
            [s.queue removeAllObjects];
            [s.actions removeAllObjects];
            NSArray<ZonuElement *> *old = s.order;
            if (s.focused && NSApp.accessibilityApplicationFocusedUIElement == s.focused)
                NSApp.accessibilityApplicationFocusedUIElement = nil;
            s.elements = nil;
            s.order = s.roots = nil;
            s.focused = nil;
            for (ZonuElement *el in old) leave(el);
        }
    }
}

static NSAccessibilityRole role(uint8_t kind) {
    switch (kind) {
        case List: return NSAccessibilityListRole;
        case Row: return NSAccessibilityRowRole;
        case Heading: if (@available(macOS 26, *)) return NSAccessibilityHeadingRole;
                      return NSAccessibilityStaticTextRole;
        case Label: return NSAccessibilityStaticTextRole;
        case Button: return NSAccessibilityButtonRole;
        case Field: case Search: return NSAccessibilityTextFieldRole;
        case Check: return NSAccessibilityCheckBoxRole;
        case Radio: return NSAccessibilityRadioButtonRole;
        case Area: return NSAccessibilityTextAreaRole;
        case Toolbar: return NSAccessibilityToolbarRole;
        case Menu: return NSAccessibilityPopUpButtonRole;
        case Folder: return NSAccessibilityDisclosureTriangleRole;
        case Image: return NSAccessibilityImageRole;
        case Slider: return NSAccessibilitySliderRole;
        case Link: return NSAccessibilityLinkRole;
        default: return NSAccessibilityGroupRole;
    }
}

static NSString *text(const uint8_t *bytes, size_t size, uint32_t at, uint32_t len) {
    if (!len || at > size || len > size - at) return @"";
    return [[NSString alloc] initWithBytes:bytes + at length:len encoding:NSUTF8StringEncoding] ?: @"";
}

void zonu_ax_show(uint64_t handle, const Node *nodes, size_t count, const uint8_t *bytes, size_t size,
                  uint64_t focus, uint64_t start, uint64_t end,
                  const AXStop *stops, size_t stopCount, float lineHeight) {
    ZonuSurface *s = [surfaces objectForKey:@(handle)];
    if (!s.requested) return;
    NSMutableArray *order = [NSMutableArray arrayWithCapacity:count];
    NSMutableDictionary *next = [NSMutableDictionary new];
    NSMutableDictionary<NSNumber *, NSMutableArray *> *children = [NSMutableDictionary new];
    NSMutableArray *changed = [NSMutableArray new], *selection = [NSMutableArray new];
    NSMutableArray *picks = [NSMutableArray new], *names = [NSMutableArray new];
    BOOL layout = count != s.elements.count;
    ZonuElement *previous = s.focused;
    for (size_t i = 0; i < count; i++) {
        Node n = nodes[i];
        NSNumber *key = @(n.key), *parent = @(n.parent);
        ZonuElement *el = s.elements[key];
        if (!el) {
            el = [ZonuElement new];
            el.key = n.key;
            el.surface = s;
            layout = YES;
        }
        next[key] = el;
        [order addObject:el];
        if (!children[parent]) children[parent] = [NSMutableArray new];
        [children[parent] addObject:el];
        NSString *name = text(bytes,size,n.label,n.length);
        NSString *value = text(bytes,size,n.value,n.size);
        BOOL label = n.role == Label || n.role == Heading;
        BOOL editor = n.role == Field || n.role == Area || n.role == Search;
        BOOL check = n.role == Check || n.role == Radio || n.role == Folder;
        id content = label ? name : check ? @((n.flags & (n.role == Folder ? Expanded : Checked)) != 0) :
                     n.role == Slider ? @(n.amount) : editor || value.length ? value : nil;
        NSRange range = NSMakeRange(NSNotFound, 0);
        if (editor && focus == n.key) {
            if (n.role == Area && start <= end && end <= n.size) {
                NSUInteger loc = text(bytes,size,n.value,(uint32_t)start).length;
                range = NSMakeRange(loc, text(bytes,size,n.value,(uint32_t)end).length - loc);
            } else range = s.input.selectedRange;
        }
        if (n.role == Link) range = NSMakeRange(n.index, n.count);
        NSRect box = NSMakeRect(n.x,n.y,n.w,n.h);
        if (!NSEqualRects(el.box, box) || el.kind != n.role) layout = YES;
        if (s.elements[key]) {
            if (content != el.accessibilityValue && ![content isEqual:el.accessibilityValue]) [changed addObject:el];
            if (!label && ![name isEqual:el.accessibilityLabel]) [names addObject:el];
            if (editor && !NSEqualRanges(el.selection, range)) [selection addObject:el];
        }
        el.kind = n.role;
        el.context = (n.flags & Context) != 0;
        el.box = box;
        el.selection = range;
        el.accessibilityParent = next[parent] ?: s;
        el.accessibilityRole = role(n.role);
        el.accessibilitySubrole = n.role == Search ? NSAccessibilitySearchFieldSubrole :
            n.role == Dialog ? NSAccessibilityDialogSubrole : nil;
        el.accessibilityLabel = label ? nil : name;
        el.accessibilityValue = content;
        if (n.role == Area) setNoteLines(el, stops, stopCount, lineHeight);
        el.accessibilityEnabled = !(n.flags & Disabled);
        el.accessibilitySelected = (n.flags & Selected) != 0;
        el.accessibilityExpanded = (n.flags & Expanded) != 0;
        if (n.role == Slider) {
            el.accessibilityMinValue = @(n.index);
            el.accessibilityMaxValue = @(n.count);
            el.accessibilityValueDescription = value;
        }
        el.accessibilityIndex = n.index && n.role != Slider && n.role != Link ? n.index - 1 : children[parent].count - 1;
    }
    for (NSNumber *key in next) {
        ZonuElement *el = next[key];
        el.accessibilityChildren = children[key] ?: @[];
        if (el.kind == List) {
            NSMutableArray *selected = [NSMutableArray new];
            NSMutableArray *visible = [NSMutableArray new];
            for (ZonuElement *child in children[key]) {
                if (child.isAccessibilitySelected) [selected addObject:child];
                if (NSIntersectsRect(el.box, child.box)) [visible addObject:child];
            }
            el.accessibilityVisibleChildren = visible;
            if (s.elements[key] && ![selected isEqual:el.accessibilitySelectedChildren]) [picks addObject:el];
            el.accessibilitySelectedChildren = selected;
        }
    }
    NSDictionary *old = s.elements;
    s.elements = next;
    s.order = order;
    s.roots = children[@0] ?: @[];
    s.focused = next[@(focus)];
    for (NSNumber *key in old) if (!next[key]) leave(old[key]);
    if (layout) NSAccessibilityPostNotification(s, NSAccessibilityLayoutChangedNotification);
    for (id el in picks) NSAccessibilityPostNotification(el, NSAccessibilitySelectedChildrenChangedNotification);
    for (id el in names) NSAccessibilityPostNotification(el, NSAccessibilityTitleChangedNotification);
    for (id el in changed) NSAccessibilityPostNotification(el, NSAccessibilityValueChangedNotification);
    for (id el in selection) NSAccessibilityPostNotification(el, NSAccessibilitySelectedTextChangedNotification);
    if (previous != s.focused && s.window.keyWindow) {
        NSApp.accessibilityApplicationFocusedUIElement = s.focused;
        NSAccessibilityPostNotification(s.focused ?: s, NSAccessibilityFocusedUIElementChangedNotification);
    }
}

// The panel has the same handle as its accessibility surface, even before it becomes key.
void zonu_bar_alpha(uint64_t handle, float alpha) {
    [surfaces objectForKey:@(handle)].window.alphaValue = alpha;
}
