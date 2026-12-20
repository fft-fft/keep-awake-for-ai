#import "PanelController.h"
#import "AppModel.h"
#import "KACopy.h"
#import <QuartzCore/QuartzCore.h>

// Geometry. Everything sits on one grid so badges, titles and rules line up
// between the status header, the action rows, the settings list and the footer.
static const CGFloat kPanelWidth = 320;
static const CGFloat kInset = 12;
static const CGFloat kContentWidth = kPanelWidth - 2 * kInset;
static const CGFloat kRowPad = 8;
static const CGFloat kBadge = 26;
static const CGFloat kHeroBadge = 30;
static const CGFloat kTextColumn = kRowPad + kBadge + 10;
static const CGFloat kInnerWidth = kContentWidth - 2 * kRowPad;
static const CGFloat kTextWidth = kContentWidth - kTextColumn - kRowPad;

static NSColor *KAByAppearance(NSColor *light, NSColor *dark) {
    return [NSColor colorWithName:nil dynamicProvider:^NSColor *(NSAppearance *appearance) {
        NSAppearanceName match = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        return [match isEqualToString:NSAppearanceNameDarkAqua] ? dark : light;
    }];
}

static NSColor *KAWhite(CGFloat alpha) { return [NSColor colorWithWhite:1 alpha:alpha]; }
static NSColor *KABlack(CGFloat alpha) { return [NSColor colorWithWhite:0 alpha:alpha]; }

// The panel follows the system accent colour, like the menu bar's own panels.
// Custom controls keep it even when the popover is not the key window, which is
// the normal state for a menu bar panel.
static NSColor *KAAccent(void) {
    return [NSColor.controlAccentColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace] ?: NSColor.systemBlueColor;
}

static NSColor *KAAccentShade(CGFloat amount) {
    return [KAAccent() blendedColorWithFraction:amount ofColor:NSColor.blackColor] ?: KAAccent();
}

static NSColor *KAAccentLift(CGFloat amount) {
    return [KAAccent() blendedColorWithFraction:amount ofColor:NSColor.whiteColor] ?: KAAccent();
}

static NSColor *KATile(void) { return KAByAppearance(KAWhite(0.62), KAWhite(0.09)); }
static NSColor *KATileHover(void) { return KAByAppearance(KAWhite(0.86), KAWhite(0.14)); }
static NSColor *KATilePressed(void) { return KAByAppearance(KAWhite(0.4), KAWhite(0.2)); }
static NSColor *KATileEdge(void) { return KAByAppearance(KABlack(0.05), KAWhite(0.06)); }
static NSColor *KARowHover(void) { return KAByAppearance(KABlack(0.06), KAWhite(0.08)); }
static NSColor *KARowPressed(void) { return KAByAppearance(KABlack(0.1), KAWhite(0.13)); }
static NSColor *KABadgeFill(void) { return KAByAppearance(KABlack(0.075), KAWhite(0.13)); }
static NSColor *KAWell(void) { return KAByAppearance(KAWhite(0.7), KAWhite(0.08)); }
static NSColor *KAWellEdge(void) { return KAByAppearance(KABlack(0.08), KAWhite(0.1)); }
static NSColor *KAKeycap(void) { return KAByAppearance(KABlack(0.06), KAWhite(0.08)); }
static NSColor *KARule(void) { return KAByAppearance(KABlack(0.1), KAWhite(0.1)); }
static NSColor *KAButton(void) { return KAByAppearance(KAWhite(0.85), KAWhite(0.16)); }
static NSColor *KAButtonHover(void) { return KAByAppearance(KAWhite(1), KAWhite(0.2)); }
static NSColor *KAButtonPressed(void) { return KAByAppearance(KABlack(0.06), KAWhite(0.26)); }
static NSColor *KAButtonEdge(void) { return KAByAppearance(KABlack(0.1), KAWhite(0.06)); }
static NSColor *KATrack(void) { return KAByAppearance(KABlack(0.11), KAWhite(0.17)); }

static CGFloat KAHairline(void) {
    CGFloat scale = NSScreen.mainScreen.backingScaleFactor;
    return 1.0 / (scale > 1 ? scale : 1);
}

static NSFont *KARoundedFont(CGFloat size, NSFontWeight weight) {
    NSFont *base = [NSFont systemFontOfSize:size weight:weight];
    NSFontDescriptor *descriptor = [base.fontDescriptor fontDescriptorWithDesign:NSFontDescriptorSystemDesignRounded];
    NSFont *rounded = descriptor ? [NSFont fontWithDescriptor:descriptor size:size] : nil;
    return rounded ?: base;
}

static void KARedisplay(NSView *view) {
    view.needsDisplay = YES;
    for (NSView *child in view.subviews) KARedisplay(child);
}

#pragma mark - Surfaces

typedef NS_ENUM(NSInteger, KASurfaceStyle) {
    KASurfaceStyleWell,
    KASurfaceStyleKeycap,
    KASurfaceStyleRule,
};

@interface KASurface : NSView
@property (nonatomic) KASurfaceStyle style;
@property (nonatomic) BOOL focused;
@property (nonatomic, weak) NSView *clickTarget;
- (instancetype)initWithStyle:(KASurfaceStyle)style;
@end

@implementation KASurface

- (instancetype)initWithStyle:(KASurfaceStyle)style {
    self = [super initWithFrame:NSZeroRect];
    if (!self) return nil;
    _style = style;
    self.wantsLayer = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    return self;
}

- (BOOL)wantsUpdateLayer {
    return YES;
}

- (void)setFocused:(BOOL)focused {
    if (_focused == focused) return;
    _focused = focused;
    self.needsDisplay = YES;
}

- (NSView *)hitTest:(NSPoint)point {
    NSView *hit = [super hitTest:point];
    if (hit == self && self.clickTarget) return self.clickTarget;
    return hit;
}

- (void)updateLayer {
    CALayer *layer = self.layer;
    layer.cornerCurve = kCACornerCurveContinuous;
    switch (self.style) {
        case KASurfaceStyleWell:
            layer.cornerRadius = 7;
            layer.backgroundColor = KAWell().CGColor;
            layer.borderWidth = self.focused ? 2 : 0.5;
            layer.borderColor = (self.focused ? [KAAccent() colorWithAlphaComponent:0.75] : KAWellEdge()).CGColor;
            break;
        case KASurfaceStyleKeycap:
            // Recessed, so the current shortcut reads as a value next to the
            // raised 录制 / 清除 buttons rather than as a third button.
            layer.cornerRadius = 6;
            layer.backgroundColor = KAKeycap().CGColor;
            break;
        case KASurfaceStyleRule:
            layer.backgroundColor = KARule().CGColor;
            break;
    }
}

@end

#pragma mark - Badge

typedef NS_ENUM(NSInteger, KATone) {
    KAToneQuiet,
    KAToneAccent,
    KAToneWarning,
};

// A filled circle with a symbol, the way the menu bar's own panels mark rows.
// Quiet is a soft neutral disc; accent and warning are solid with a white glyph.
@interface KABadge : NSView
@property (nonatomic) KATone tone;
@property (nonatomic, readonly) NSImageView *glyph;
- (instancetype)initWithSymbol:(NSString *)symbol diameter:(CGFloat)diameter pointSize:(CGFloat)pointSize;
- (void)setSymbol:(NSString *)symbol;
@end

@implementation KABadge {
    CGFloat _diameter;
    NSString *_symbol;
}

- (instancetype)initWithSymbol:(NSString *)symbol diameter:(CGFloat)diameter pointSize:(CGFloat)pointSize {
    self = [super initWithFrame:NSMakeRect(0, 0, diameter, diameter)];
    if (!self) return nil;
    _diameter = diameter;
    self.wantsLayer = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    _glyph = [NSImageView new];
    _glyph.translatesAutoresizingMaskIntoConstraints = NO;
    _glyph.imageScaling = NSImageScaleNone;
    _glyph.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:pointSize weight:NSFontWeightSemibold];
    [self addSubview:_glyph];
    [NSLayoutConstraint activateConstraints:@[
        [self.widthAnchor constraintEqualToConstant:diameter],
        [self.heightAnchor constraintEqualToConstant:diameter],
        [_glyph.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [_glyph.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    ]];
    [self setSymbol:symbol];
    _tone = -1;
    self.tone = KAToneQuiet;
    return self;
}

- (void)setSymbol:(NSString *)symbol {
    if ([_symbol isEqualToString:symbol]) return;
    _symbol = [symbol copy];
    self.glyph.image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:nil];
}

- (void)setTone:(KATone)tone {
    if (_tone == tone) return;
    _tone = tone;
    self.glyph.contentTintColor = tone == KAToneQuiet ? NSColor.labelColor : NSColor.whiteColor;
    self.needsDisplay = YES;
}

- (BOOL)wantsUpdateLayer {
    return YES;
}

- (void)updateLayer {
    self.layer.cornerRadius = _diameter / 2;
    NSColor *fill = KABadgeFill();
    if (self.tone == KAToneAccent) fill = KAAccent();
    if (self.tone == KAToneWarning) fill = NSColor.systemOrangeColor;
    self.layer.backgroundColor = fill.CGColor;
}

@end

#pragma mark - Pressable

typedef NS_ENUM(NSInteger, KAPressStyle) {
    KAPressStyleTile,
    KAPressStyleRow,
    KAPressStylePrimary,
    KAPressStyleSecondary,
    KAPressStyleSegment,
};

@interface KAPressable : NSView
@property (nonatomic) KAPressStyle style;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic) BOOL hovered;
@property (nonatomic) BOOL pressed;
@property (nonatomic) BOOL selected;
@property (nonatomic, weak) NSTextField *label;
- (instancetype)initWithStyle:(KAPressStyle)style title:(NSString *)title target:(id)target action:(SEL)action;
- (void)setTag:(NSInteger)tag;
@end

@implementation KAPressable {
    NSTrackingArea *_tracking;
    NSInteger _tag;
}

- (instancetype)initWithStyle:(KAPressStyle)style title:(NSString *)title target:(id)target action:(SEL)action {
    self = [super initWithFrame:NSZeroRect];
    if (!self) return nil;
    _style = style;
    _title = [title copy];
    _target = target;
    _action = action;
    _enabled = YES;
    self.wantsLayer = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    return self;
}

- (NSInteger)tag {
    return _tag;
}

- (void)setTag:(NSInteger)tag {
    _tag = tag;
}

- (BOOL)wantsUpdateLayer {
    return YES;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    (void)event;
    return YES;
}

- (NSView *)hitTest:(NSPoint)point {
    return [super hitTest:point] ? self : nil;
}

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_tracking) [self removeTrackingArea:_tracking];
    _tracking = [[NSTrackingArea alloc] initWithRect:NSZeroRect
                                             options:NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect
                                               owner:self
                                            userInfo:nil];
    [self addTrackingArea:_tracking];
}

- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    self.hovered = self.enabled;
}

- (void)mouseExited:(NSEvent *)event {
    (void)event;
    self.hovered = NO;
}

- (void)viewDidHide {
    [super viewDidHide];
    self.hovered = NO;
    self.pressed = NO;
}

- (void)setHovered:(BOOL)hovered {
    if (_hovered == hovered) return;
    _hovered = hovered;
    self.needsDisplay = YES;
}

- (void)setPressed:(BOOL)pressed {
    if (_pressed == pressed) return;
    _pressed = pressed;
    self.needsDisplay = YES;
}

- (void)setSelected:(BOOL)selected {
    if (_selected == selected) return;
    _selected = selected;
    if (self.style == KAPressStyleSecondary) {
        self.label.textColor = selected ? NSColor.whiteColor : NSColor.labelColor;
    }
    self.needsDisplay = YES;
}

- (void)setEnabled:(BOOL)enabled {
    if (_enabled == enabled) return;
    _enabled = enabled;
    if (!enabled) self.hovered = NO;
    self.alphaValue = enabled ? 1 : 0.4;
    self.needsDisplay = YES;
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    if (!self.enabled) return;
    self.pressed = YES;
    BOOL inside = YES;
    while (YES) {
        NSEvent *next = [self.window nextEventMatchingMask:NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged];
        NSPoint point = [self convertPoint:next.locationInWindow fromView:nil];
        inside = [self mouse:point inRect:self.bounds];
        self.pressed = inside;
        if (next.type == NSEventTypeLeftMouseUp) break;
    }
    self.pressed = NO;
    if (inside) [self fire];
}

- (void)fire {
    if (self.action) [NSApp sendAction:self.action to:self.target from:self];
}

- (void)updateLayer {
    CALayer *layer = self.layer;
    layer.cornerCurve = kCACornerCurveContinuous;
    switch (self.style) {
        case KAPressStyleTile:
            layer.cornerRadius = 10;
            layer.backgroundColor = (self.pressed ? KATilePressed() : self.hovered ? KATileHover() : KATile()).CGColor;
            layer.borderWidth = 0.5;
            layer.borderColor = KATileEdge().CGColor;
            break;
        case KAPressStyleRow:
            layer.cornerRadius = 7;
            layer.backgroundColor = (self.pressed ? KARowPressed() : self.hovered ? KARowHover() : NSColor.clearColor).CGColor;
            break;
        case KAPressStylePrimary:
            layer.cornerRadius = 7;
            layer.backgroundColor = (self.pressed ? KAAccentShade(0.18) : self.hovered ? KAAccentLift(0.08) : KAAccent()).CGColor;
            layer.masksToBounds = NO;
            layer.shadowColor = NSColor.blackColor.CGColor;
            layer.shadowOpacity = 0.12;
            layer.shadowRadius = 1;
            layer.shadowOffset = CGSizeMake(0, -0.5);
            break;
        case KAPressStyleSecondary:
            layer.cornerRadius = 6;
            layer.masksToBounds = NO;
            if (self.selected) {
                layer.backgroundColor = (self.pressed ? KAAccentShade(0.18) : KAAccent()).CGColor;
                layer.borderWidth = 0;
            } else {
                layer.backgroundColor = (self.pressed ? KAButtonPressed() : self.hovered ? KAButtonHover() : KAButton()).CGColor;
                layer.borderWidth = 0.5;
                layer.borderColor = KAButtonEdge().CGColor;
            }
            layer.shadowColor = NSColor.blackColor.CGColor;
            layer.shadowOpacity = 0.07;
            layer.shadowRadius = 0.5;
            layer.shadowOffset = CGSizeMake(0, -0.5);
            break;
        case KAPressStyleSegment:
            // The sliding thumb behind the segments carries the selection.
            layer.cornerRadius = 6;
            layer.backgroundColor = (!self.selected && self.pressed ? KARowHover() : NSColor.clearColor).CGColor;
            break;
    }
}

- (BOOL)isAccessibilityElement {
    return YES;
}

- (NSAccessibilityRole)accessibilityRole {
    return self.style == KAPressStyleSegment ? NSAccessibilityRadioButtonRole : NSAccessibilityButtonRole;
}

- (id)accessibilityValue {
    return self.style == KAPressStyleSegment ? @(self.selected) : nil;
}

- (NSString *)accessibilityLabel {
    return self.title;
}

- (BOOL)isAccessibilityEnabled {
    return self.enabled;
}

- (BOOL)accessibilityPerformPress {
    if (!self.enabled) return NO;
    [self fire];
    return YES;
}

@end

#pragma mark - Segmented

static NSColor *KASegmentTrack(void) { return KAByAppearance(KABlack(0.065), KAWhite(0.09)); }
static NSColor *KASegmentThumbFill(void) { return KAByAppearance(KAWhite(1), KAWhite(0.22)); }

@interface KASegmentThumb : NSView
@end

@implementation KASegmentThumb

- (BOOL)wantsUpdateLayer {
    return YES;
}

- (NSView *)hitTest:(NSPoint)point {
    (void)point;
    return nil;
}

- (void)updateLayer {
    CALayer *layer = self.layer;
    layer.cornerCurve = kCACornerCurveContinuous;
    layer.cornerRadius = 6;
    layer.masksToBounds = NO;
    layer.backgroundColor = KASegmentThumbFill().CGColor;
    layer.borderWidth = 0.5;
    layer.borderColor = KABlack(0.04).CGColor;
    layer.shadowColor = NSColor.blackColor.CGColor;
    layer.shadowOpacity = 0.12;
    layer.shadowRadius = 1.5;
    layer.shadowOffset = CGSizeMake(0, -0.5);
}

@end

// Switch for 会话 / 设置 / 关于. Drawn by hand because NSSegmentedControl
// paints its selection dark grey whenever the popover is not the key window.
@interface KASegmented : NSView
@property (nonatomic) NSInteger selectedIndex;
@property (nonatomic, readonly) NSArray<KAPressable *> *segments;
- (instancetype)initWithSegments:(NSArray<KAPressable *> *)segments;
@end

@implementation KASegmented {
    KASegmentThumb *_thumb;
    BOOL _placed;
}

- (instancetype)initWithSegments:(NSArray<KAPressable *> *)segments {
    self = [super initWithFrame:NSZeroRect];
    if (!self) return nil;
    _segments = [segments copy];
    self.wantsLayer = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    _thumb = [KASegmentThumb new];
    _thumb.wantsLayer = YES;
    [self addSubview:_thumb];
    NSView *previous = nil;
    for (KAPressable *segment in segments) {
        [self addSubview:segment];
        [NSLayoutConstraint activateConstraints:@[
            [segment.topAnchor constraintEqualToAnchor:self.topAnchor constant:2],
            [segment.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-2],
            [segment.leadingAnchor constraintEqualToAnchor:previous ? previous.trailingAnchor : self.leadingAnchor constant:previous ? 0 : 2],
        ]];
        if (previous) [segment.widthAnchor constraintEqualToAnchor:previous.widthAnchor].active = YES;
        previous = segment;
    }
    [previous.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-2].active = YES;
    _selectedIndex = -1;
    self.selectedIndex = 0;
    return self;
}

- (BOOL)wantsUpdateLayer {
    return YES;
}

- (void)updateLayer {
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.cornerRadius = 8;
    self.layer.backgroundColor = KASegmentTrack().CGColor;
}

- (void)setSelectedIndex:(NSInteger)selectedIndex {
    if (_selectedIndex == selectedIndex) return;
    _selectedIndex = selectedIndex;
    [self.segments enumerateObjectsUsingBlock:^(KAPressable *segment, NSUInteger index, BOOL *stop) {
        (void)stop;
        BOOL on = (NSInteger)index == selectedIndex;
        segment.selected = on;
        segment.label.textColor = on ? NSColor.labelColor : NSColor.secondaryLabelColor;
        segment.label.font = [NSFont systemFontOfSize:12.5 weight:on ? NSFontWeightSemibold : NSFontWeightMedium];
    }];
    [self placeThumbAnimated:_placed && self.window != nil];
}

- (void)layout {
    [super layout];
    [self placeThumbAnimated:NO];
}

- (void)placeThumbAnimated:(BOOL)animated {
    if (self.selectedIndex < 0 || self.selectedIndex >= (NSInteger)self.segments.count) return;
    NSRect target = self.segments[self.selectedIndex].frame;
    if (NSIsEmptyRect(target)) return;
    _placed = YES;
    if (!animated) {
        _thumb.frame = target;
        return;
    }
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.18;
        context.allowsImplicitAnimation = YES;
        context.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        self->_thumb.animator.frame = target;
    }];
}

- (BOOL)isAccessibilityElement {
    return NO;
}

@end

#pragma mark - Toggle

// Drawn by hand so it keeps the accent colour in a popover that is not key;
// NSSwitch would fall back to its inactive grey there.
@interface KAToggle : NSView
@property (nonatomic) NSControlStateValue state;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@end

@implementation KAToggle {
    CALayer *_knob;
}

- (instancetype)init {
    _knob = [CALayer layer];
    self = [super initWithFrame:NSMakeRect(0, 0, 32, 19)];
    if (!self) return nil;
    _knob.backgroundColor = NSColor.whiteColor.CGColor;
    _knob.shadowColor = NSColor.blackColor.CGColor;
    _knob.shadowOpacity = 0.28;
    _knob.shadowRadius = 1;
    _knob.shadowOffset = CGSizeMake(0, -0.5);
    self.wantsLayer = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    [self.widthAnchor constraintEqualToConstant:32].active = YES;
    [self.heightAnchor constraintEqualToConstant:19].active = YES;
    return self;
}

- (CALayer *)makeBackingLayer {
    CALayer *layer = [super makeBackingLayer];
    [layer addSublayer:_knob];
    return layer;
}

- (BOOL)wantsUpdateLayer {
    return YES;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    (void)event;
    return YES;
}

- (void)setState:(NSControlStateValue)state {
    if (_state == state) return;
    _state = state;
    self.needsDisplay = YES;
    [self placeKnobAnimated:self.window != nil];
}

- (void)layout {
    [super layout];
    [self placeKnobAnimated:NO];
}

- (void)placeKnobAnimated:(BOOL)animated {
    CGFloat inset = 1.5;
    CGFloat diameter = NSHeight(self.bounds) - inset * 2;
    CGFloat x = self.state == NSControlStateValueOn ? NSWidth(self.bounds) - inset - diameter : inset;
    [CATransaction begin];
    [CATransaction setDisableActions:!animated];
    [CATransaction setAnimationDuration:0.16];
    _knob.frame = CGRectMake(x, inset, diameter, diameter);
    _knob.cornerRadius = diameter / 2;
    [CATransaction commit];
}

- (void)updateLayer {
    self.layer.cornerRadius = NSHeight(self.bounds) / 2;
    self.layer.backgroundColor = (self.state == NSControlStateValueOn ? KAAccent() : KATrack()).CGColor;
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    BOOL inside = YES;
    while (YES) {
        NSEvent *next = [self.window nextEventMatchingMask:NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged];
        NSPoint point = [self convertPoint:next.locationInWindow fromView:nil];
        inside = [self mouse:point inRect:self.bounds];
        if (next.type == NSEventTypeLeftMouseUp) break;
    }
    if (inside) [self flip];
}

- (void)flip {
    self.state = self.state == NSControlStateValueOn ? NSControlStateValueOff : NSControlStateValueOn;
    if (self.action) [NSApp sendAction:self.action to:self.target from:self];
}

- (BOOL)isAccessibilityElement {
    return YES;
}

- (NSAccessibilityRole)accessibilityRole {
    return NSAccessibilityCheckBoxRole;
}

- (NSAccessibilitySubrole)accessibilitySubrole {
    return NSAccessibilitySwitchSubrole;
}

- (id)accessibilityValue {
    return @(self.state == NSControlStateValueOn);
}

- (BOOL)accessibilityPerformPress {
    [self flip];
    return YES;
}

@end

#pragma mark - Slider

@interface KASliderCell : NSSliderCell
@end

@implementation KASliderCell

- (void)drawBarInside:(NSRect)rect flipped:(BOOL)flipped {
    NSRect knob = [self knobRectFlipped:flipped];
    CGFloat height = 4;
    NSRect track = NSMakeRect(NSMinX(rect), NSMidY(knob) - height / 2, NSWidth(rect), height);
    [KATrack() setFill];
    [[NSBezierPath bezierPathWithRoundedRect:track xRadius:height / 2 yRadius:height / 2] fill];
    NSRect done = track;
    done.size.width = MAX(height, NSMidX(knob) - NSMinX(track));
    [KAAccent() setFill];
    [[NSBezierPath bezierPathWithRoundedRect:done xRadius:height / 2 yRadius:height / 2] fill];
}

- (void)drawKnob:(NSRect)knobRect {
    CGFloat diameter = MIN(NSWidth(knobRect), NSHeight(knobRect)) - 4;
    NSRect circle = NSMakeRect(NSMidX(knobRect) - diameter / 2, NSMidY(knobRect) - diameter / 2, diameter, diameter);
    [NSGraphicsContext saveGraphicsState];
    NSShadow *shadow = [NSShadow new];
    shadow.shadowColor = KABlack(0.3);
    shadow.shadowBlurRadius = 2;
    shadow.shadowOffset = NSMakeSize(0, -0.5);
    [shadow set];
    [NSColor.whiteColor setFill];
    [[NSBezierPath bezierPathWithOvalInRect:circle] fill];
    [NSGraphicsContext restoreGraphicsState];
    NSBezierPath *ring = [NSBezierPath bezierPathWithOvalInRect:NSInsetRect(circle, 0.25, 0.25)];
    ring.lineWidth = 0.5;
    [KABlack(0.08) setStroke];
    [ring stroke];
}

@end

#pragma mark - Number field

@interface KANumberField : NSTextField
@property (nonatomic, weak) KASurface *well;
@end

@implementation KANumberField

- (BOOL)becomeFirstResponder {
    BOOL ok = [super becomeFirstResponder];
    if (ok) self.well.focused = YES;
    return ok;
}

- (void)textDidEndEditing:(NSNotification *)notification {
    [super textDidEndEditing:notification];
    self.well.focused = NO;
}

@end

#pragma mark - Panel

typedef NS_ENUM(NSInteger, KAPane) {
    KAPaneSession = 0,
    KAPaneSettings = 1,
    KAPaneAbout = 2,
};

static NSString * const kGitHubURL = @"https://github.com/fft-fft/keep-awake-for-ai";
static NSString * const kXURL = @"https://x.com/iamfft";
static NSString * const kDouyinURL = @"https://www.douyin.com/user/MS4wLjABAAAAId0pvgraUL2MkjsNdGXAzYONcGzvJ6MpXg0lkh5bubf3KAMJL7e52Cpavz5F6gox";
static NSString * const kXiaohongshuURL = @"https://www.xiaohongshu.com/user/profile/6ae72f94000000000c02f002";

@interface KAPanelController () <NSTextFieldDelegate>
@property (nonatomic) KAAppModel *model;
@property (nonatomic) NSStackView *column;
@property (nonatomic) KASegmented *tabs;
@property (nonatomic) NSView *sessionPane;
@property (nonatomic) NSView *settingsPane;
@property (nonatomic) NSView *aboutPane;
@property (nonatomic) KABadge *heroBadge;
@property (nonatomic) NSTextField *kicker;
@property (nonatomic) NSTextField *detail;
@property (nonatomic) NSStackView *starters;
@property (nonatomic) NSTextField *foreverHint;
@property (nonatomic) KAPressable *customRow;
@property (nonatomic) KAPressable *clockRow;
@property (nonatomic) KABadge *customBadge;
@property (nonatomic) KABadge *clockBadge;
@property (nonatomic) NSImageView *customChevron;
@property (nonatomic) NSImageView *clockChevron;
@property (nonatomic) NSView *customForm;
@property (nonatomic) NSView *clockForm;
@property (nonatomic) NSView *runningBox;
@property (nonatomic) KABadge *screenBadge;
@property (nonatomic) KAToggle *screenToggle;
@property (nonatomic) KANumberField *hoursField;
@property (nonatomic) KANumberField *minutesField;
@property (nonatomic) KANumberField *clockHourField;
@property (nonatomic) KANumberField *clockMinuteField;
@property (nonatomic) NSTextField *customHelp;
@property (nonatomic) NSTextField *clockHelp;
@property (nonatomic) KAPressable *customStart;
@property (nonatomic) KAPressable *clockStart;
@property (nonatomic) KAPressable *stopButton;
@property (nonatomic) NSSlider *floorSlider;
@property (nonatomic) NSTextField *floorValue;
@property (nonatomic) KAToggle *loginSwitch;
@property (nonatomic) NSTextField *loginDesc;
@property (nonatomic) KAToggle *noteSwitch;
@property (nonatomic) KAPressable *zhButton;
@property (nonatomic) KAPressable *enButton;
@property (nonatomic) KASurface *keycapBox;
@property (nonatomic) NSTextField *keycap;
@property (nonatomic) KAPressable *recordButton;
@property (nonatomic) KAPressable *clearButton;
@property (nonatomic) NSTextField *keyDesc;
@property (nonatomic) NSMutableArray<KAPressable *> *pressables;
@property (nonatomic) BOOL showsCustom;
@property (nonatomic) BOOL showsClock;
@property (nonatomic) KAPane pane;
@end

@implementation KAPanelController

- (instancetype)initWithModel:(KAAppModel *)model {
    self = [super initWithNibName:nil bundle:nil];
    if (!self) return nil;
    _model = model;
    _pressables = [NSMutableArray array];
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)loadView {
    NSView *view = [NSView new];
    view.wantsLayer = YES;
    self.view = view;
    [self build];
    [self render];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(systemColorsChanged:)
                                                 name:NSSystemColorsDidChangeNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(languageDidChange:)
                                                 name:KALanguageDidChangeNotification
                                               object:nil];
}

- (void)languageDidChange:(NSNotification *)notification {
    (void)notification;
    [self rebuild];
}

- (void)rebuild {
    if (!self.isViewLoaded) return;
    NSInteger hours = self.hoursField.integerValue;
    NSInteger minutes = self.minutesField.integerValue;
    NSInteger clockHour = self.clockHourField.integerValue;
    NSInteger clockMinute = self.clockMinuteField.integerValue;
    BOOL showsCustom = self.showsCustom;
    BOOL showsClock = self.showsClock;
    KAPane pane = self.pane;
    [self.column removeFromSuperview];
    self.column = nil;
    [self.pressables removeAllObjects];
    [self build];
    self.hoursField.integerValue = hours;
    self.minutesField.integerValue = minutes;
    self.clockHourField.integerValue = clockHour;
    self.clockMinuteField.integerValue = clockMinute;
    self.showsCustom = showsCustom;
    self.showsClock = showsClock;
    self.pane = pane;
    [self render];
}

- (void)systemColorsChanged:(NSNotification *)notification {
    (void)notification;
    KARedisplay(self.view);
}

- (void)viewDidDisappear {
    [super viewDidDisappear];
    for (KAPressable *pressable in self.pressables) {
        pressable.hovered = NO;
        pressable.pressed = NO;
    }
}

#pragma mark Building blocks

- (NSTextField *)label:(NSString *)text font:(NSFont *)font color:(NSColor *)color {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = font;
    label.textColor = color;
    label.maximumNumberOfLines = 1;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (NSTextField *)note:(NSString *)text size:(CGFloat)size width:(CGFloat)width {
    NSTextField *label = [NSTextField wrappingLabelWithString:text];
    label.selectable = NO;
    label.font = [NSFont systemFontOfSize:size];
    label.textColor = NSColor.secondaryLabelColor;
    label.preferredMaxLayoutWidth = width;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [label.widthAnchor constraintEqualToConstant:width].active = YES;
    return label;
}

- (NSStackView *)vertical:(NSArray<NSView *> *)views spacing:(CGFloat)spacing {
    NSStackView *stack = [NSStackView stackViewWithViews:views];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = spacing;
    stack.detachesHiddenViews = YES;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    return stack;
}

- (NSStackView *)horizontal:(NSArray<NSView *> *)views spacing:(CGFloat)spacing {
    NSStackView *stack = [NSStackView stackViewWithViews:views];
    stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    stack.alignment = NSLayoutAttributeCenterY;
    stack.spacing = spacing;
    stack.detachesHiddenViews = YES;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    return stack;
}

- (NSView *)spacer {
    NSView *spacer = [NSView new];
    spacer.translatesAutoresizingMaskIntoConstraints = NO;
    [spacer setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    [spacer setContentCompressionResistancePriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    return spacer;
}

- (void)pin:(NSView *)child in:(NSView *)parent insets:(NSEdgeInsets)insets {
    [NSLayoutConstraint activateConstraints:@[
        [child.leadingAnchor constraintEqualToAnchor:parent.leadingAnchor constant:insets.left],
        [child.trailingAnchor constraintEqualToAnchor:parent.trailingAnchor constant:-insets.right],
        [child.topAnchor constraintEqualToAnchor:parent.topAnchor constant:insets.top],
        [child.bottomAnchor constraintEqualToAnchor:parent.bottomAnchor constant:-insets.bottom],
    ]];
}

// A full-width box that pads its content on the row grid.
- (NSView *)padded:(NSView *)content top:(CGFloat)top bottom:(CGFloat)bottom {
    NSView *box = [NSView new];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:content];
    [self pin:content in:box insets:NSEdgeInsetsMake(top, kRowPad, bottom, kRowPad)];
    [box.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;
    return box;
}

- (NSView *)rule {
    NSView *holder = [NSView new];
    holder.translatesAutoresizingMaskIntoConstraints = NO;
    KASurface *line = [[KASurface alloc] initWithStyle:KASurfaceStyleRule];
    [holder addSubview:line];
    [NSLayoutConstraint activateConstraints:@[
        [holder.widthAnchor constraintEqualToConstant:kContentWidth],
        [holder.heightAnchor constraintEqualToConstant:KAHairline()],
    ]];
    [self pin:line in:holder insets:NSEdgeInsetsMake(0, kRowPad, 0, kRowPad)];
    return holder;
}

- (KAPressable *)pressable:(KAPressStyle)style title:(NSString *)title action:(SEL)action {
    KAPressable *pressable = [[KAPressable alloc] initWithStyle:style title:title target:self action:action];
    [self.pressables addObject:pressable];
    return pressable;
}

- (KAPressable *)primary:(NSString *)title action:(SEL)action height:(CGFloat)height {
    KAPressable *button = [self pressable:KAPressStylePrimary title:title action:action];
    NSTextField *label = [self label:title font:[NSFont systemFontOfSize:13 weight:NSFontWeightSemibold] color:NSColor.whiteColor];
    [button addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:button.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
        [button.heightAnchor constraintEqualToConstant:height],
        [button.widthAnchor constraintGreaterThanOrEqualToAnchor:label.widthAnchor constant:28],
    ]];
    return button;
}

- (KAPressable *)presetTile:(NSString *)title minutes:(NSInteger)minutes {
    KAPressable *tile = [self pressable:KAPressStyleTile title:title action:@selector(startPreset:)];
    tile.tag = minutes;
    NSArray<NSString *> *parts = [title componentsSeparatedByString:@" "];
    NSTextField *number = [self label:parts.firstObject font:KARoundedFont(21, NSFontWeightSemibold) color:NSColor.labelColor];
    NSTextField *unit = [self label:parts.lastObject font:[NSFont systemFontOfSize:11 weight:NSFontWeightMedium] color:NSColor.secondaryLabelColor];
    NSStackView *stack = [self vertical:@[number, unit] spacing:0];
    stack.alignment = NSLayoutAttributeCenterX;
    [tile addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:tile.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:tile.centerYAnchor],
        [tile.heightAnchor constraintEqualToConstant:56],
    ]];
    return tile;
}

- (NSImageView *)chevron {
    NSImageView *chevron = [NSImageView new];
    chevron.translatesAutoresizingMaskIntoConstraints = NO;
    chevron.imageScaling = NSImageScaleNone;
    chevron.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:10 weight:NSFontWeightBold];
    chevron.contentTintColor = NSColor.tertiaryLabelColor;
    chevron.image = [NSImage imageWithSystemSymbolName:@"chevron.right" accessibilityDescription:nil];
    [chevron.widthAnchor constraintEqualToConstant:14].active = YES;
    return chevron;
}

// One action row: badge, title (and optional second line), optional trailing
// accessory. The whole row is the click target and highlights on hover.
- (KAPressable *)row:(NSString *)title badge:(KABadge *)badge subtitle:(NSTextField *)subtitle trailing:(NSView *)trailing action:(SEL)action {
    KAPressable *row = [self pressable:KAPressStyleRow title:title action:action];
    NSTextField *titleLabel = [self label:title font:[NSFont systemFontOfSize:13] color:NSColor.labelColor];
    NSView *text = subtitle ? [self vertical:@[titleLabel, subtitle] spacing:1] : titleLabel;
    NSMutableArray<NSView *> *items = [NSMutableArray arrayWithObjects:badge, text, [self spacer], nil];
    if (trailing) [items addObject:trailing];
    NSStackView *line = [self horizontal:items spacing:10];
    [row addSubview:line];
    [NSLayoutConstraint activateConstraints:@[
        [line.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:kRowPad],
        [line.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-kRowPad],
        [line.topAnchor constraintGreaterThanOrEqualToAnchor:row.topAnchor constant:5],
        [line.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [row.heightAnchor constraintGreaterThanOrEqualToConstant:36],
        [row.widthAnchor constraintEqualToConstant:kContentWidth],
    ]];
    return row;
}

- (KANumberField *)numberField:(NSInteger)value max:(NSInteger)max digits:(NSInteger)digits {
    KANumberField *field = [KANumberField new];
    field.font = [NSFont monospacedDigitSystemFontOfSize:15 weight:NSFontWeightMedium];
    field.alignment = NSTextAlignmentCenter;
    field.bezeled = NO;
    field.bordered = NO;
    field.drawsBackground = NO;
    field.focusRingType = NSFocusRingTypeNone;
    field.textColor = NSColor.labelColor;
    field.delegate = self;
    field.translatesAutoresizingMaskIntoConstraints = NO;
    NSNumberFormatter *formatter = [NSNumberFormatter new];
    formatter.allowsFloats = NO;
    formatter.minimum = @0;
    formatter.maximum = @(max);
    formatter.usesGroupingSeparator = NO;
    formatter.minimumIntegerDigits = digits;
    field.formatter = formatter;
    field.integerValue = value;
    return field;
}

- (KASurface *)well:(KANumberField *)field {
    KASurface *well = [[KASurface alloc] initWithStyle:KASurfaceStyleWell];
    well.clickTarget = field;
    field.well = well;
    [well addSubview:field];
    [NSLayoutConstraint activateConstraints:@[
        [field.leadingAnchor constraintEqualToAnchor:well.leadingAnchor constant:4],
        [field.trailingAnchor constraintEqualToAnchor:well.trailingAnchor constant:-4],
        [field.centerYAnchor constraintEqualToAnchor:well.centerYAnchor],
        [well.widthAnchor constraintEqualToConstant:44],
        [well.heightAnchor constraintEqualToConstant:28],
    ]];
    return well;
}

- (NSTextField *)unit:(NSString *)text {
    return [self label:text font:[NSFont systemFontOfSize:12] color:NSColor.secondaryLabelColor];
}

// The inline form that opens under 自定义时长 / 直到某个钟点, indented to the
// title column so it reads as part of that row.
- (NSView *)form:(NSStackView *)fields help:(NSTextField *)help {
    [fields.widthAnchor constraintEqualToConstant:kTextWidth].active = YES;
    NSStackView *stack = [self vertical:@[fields, help] spacing:7];
    NSView *box = [NSView new];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:stack];
    [self pin:stack in:box insets:NSEdgeInsetsMake(4, kTextColumn, 10, kRowPad)];
    [box.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;
    return box;
}

// Small push button sized to its title, so 录制 → 正在录制 grows leftwards.
- (KAPressable *)secondary:(NSString *)title action:(SEL)action {
    KAPressable *button = [self pressable:KAPressStyleSecondary title:title action:action];
    NSTextField *label = [self label:title font:[NSFont systemFontOfSize:12] color:NSColor.labelColor];
    button.label = label;
    [button addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:button.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
        [button.heightAnchor constraintEqualToConstant:22],
        [button.widthAnchor constraintEqualToAnchor:label.widthAnchor constant:22],
    ]];
    return button;
}

- (NSTextField *)settingTitle:(NSString *)text {
    return [self label:text font:[NSFont systemFontOfSize:13 weight:NSFontWeightMedium] color:NSColor.labelColor];
}

// One block of the settings list: a title line with its control, then notes.
- (NSView *)setting:(NSArray<NSView *> *)views {
    NSStackView *stack = [self vertical:views spacing:4];
    for (NSView *view in views) {
        if (![view isKindOfClass:[NSTextField class]]) [view.widthAnchor constraintEqualToConstant:kInnerWidth].active = YES;
    }
    return [self padded:stack top:11 bottom:12];
}

#pragma mark Layout

- (KAPressable *)segment:(NSString *)title action:(SEL)action {
    KAPressable *segment = [self pressable:KAPressStyleSegment title:title action:action];
    NSTextField *label = [self label:title font:[NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium] color:NSColor.labelColor];
    segment.label = label;
    [segment addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:segment.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:segment.centerYAnchor],
    ]];
    return segment;
}

// Compact language chips so 中文 / English can sit on the same row as the tabs.
- (KAPressable *)languageChip:(NSString *)title action:(SEL)action {
    KAPressable *button = [self pressable:KAPressStyleSecondary title:title action:action];
    NSTextField *label = [self label:title font:[NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium] color:NSColor.labelColor];
    button.label = label;
    button.accessibilityLabel = title;
    [button addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:button.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
        [button.heightAnchor constraintEqualToConstant:22],
        [button.widthAnchor constraintEqualToAnchor:label.widthAnchor constant:14],
    ]];
    return button;
}

- (NSView *)buildLanguage {
    self.zhButton = [self languageChip:KAText(@"settings.zh") action:@selector(chooseChinese:)];
    self.enButton = [self languageChip:KAText(@"settings.en") action:@selector(chooseEnglish:)];
    NSStackView *languageButtons = [self horizontal:@[self.zhButton, self.enButton] spacing:4];
    [languageButtons setContentHuggingPriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationHorizontal];
    [languageButtons setContentCompressionResistancePriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationHorizontal];
    return languageButtons;
}

- (NSView *)buildTabs {
    KASegmented *tabs = [[KASegmented alloc] initWithSegments:@[
        [self segment:KAText(@"tab.session") action:@selector(showSession:)],
        [self segment:KAText(@"tab.settings") action:@selector(showSettings:)],
        [self segment:KAText(@"tab.about") action:@selector(showAbout:)],
    ]];
    [tabs.heightAnchor constraintEqualToConstant:26].active = YES;
    [tabs setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    [tabs setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.tabs = tabs;
    return tabs;
}

// Tabs take the leftover width; language stays visible on the first screen
// without a lonely row of empty space on the left.
- (NSView *)buildHeader {
    NSView *tabs = [self buildTabs];
    NSView *language = [self buildLanguage];
    NSStackView *row = [self horizontal:@[tabs, language] spacing:8];
    [row.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;
    return row;
}

- (NSView *)buildHero {
    self.heroBadge = [[KABadge alloc] initWithSymbol:@"moon.zzz.fill" diameter:kHeroBadge pointSize:14];
    self.kicker = [self label:KAText(@"status.idle") font:[NSFont systemFontOfSize:15 weight:NSFontWeightSemibold] color:NSColor.labelColor];
    self.detail = [self note:KAText(@"status.idle") size:12 width:kTextWidth];
    NSStackView *text = [self vertical:@[self.kicker, self.detail] spacing:2];
    // Centre the larger header badge on the same axis as the row badges so the
    // title column is shared.
    CGFloat badgeLead = kRowPad - (kHeroBadge - kBadge) / 2;
    NSStackView *hero = [self horizontal:@[self.heroBadge, text] spacing:kTextColumn - badgeLead - kHeroBadge];
    hero.alignment = NSLayoutAttributeCenterY;
    NSView *box = [NSView new];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:hero];
    [self pin:hero in:box insets:NSEdgeInsetsMake(2, badgeLead, 2, kRowPad)];
    [box.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;
    return box;
}

- (NSView *)buildStarters {
    NSStackView *presets = [self horizontal:@[
        [self presetTile:KAText(@"preset.30") minutes:30],
        [self presetTile:KAText(@"preset.1h") minutes:60],
        [self presetTile:KAText(@"preset.2h") minutes:120],
        [self presetTile:KAText(@"preset.4h") minutes:240],
    ] spacing:8];
    presets.distribution = NSStackViewDistributionFillEqually;
    [presets.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;

    self.hoursField = [self numberField:0 max:23 digits:1];
    self.minutesField = [self numberField:45 max:59 digits:1];
    self.customHelp = [self note:KAText(@"help.custom.min") size:11 width:kTextWidth];
    self.customStart = [self primary:KAText(@"session.start") action:@selector(startCustom:) height:28];
    [self.customStart.widthAnchor constraintGreaterThanOrEqualToConstant:58].active = YES;
    NSTextField *hoursUnit = [self unit:KAText(@"unit.hours")];
    NSStackView *customFields = [self horizontal:@[
        [self well:self.hoursField], hoursUnit,
        [self well:self.minutesField], [self unit:KAText(@"unit.minutes")],
        [self spacer], self.customStart,
    ] spacing:5];
    [customFields setCustomSpacing:10 afterView:hoursUnit];
    self.customForm = [self form:customFields help:self.customHelp];

    self.clockHourField = [self numberField:7 max:23 digits:2];
    self.clockMinuteField = [self numberField:30 max:59 digits:2];
    self.clockHelp = [self note:@"" size:11 width:kTextWidth];
    self.clockStart = [self primary:KAText(@"session.start") action:@selector(startClock:) height:28];
    [self.clockStart.widthAnchor constraintGreaterThanOrEqualToConstant:58].active = YES;
    NSTextField *colon = [self label:@":" font:[NSFont monospacedDigitSystemFontOfSize:15 weight:NSFontWeightSemibold] color:NSColor.secondaryLabelColor];
    NSStackView *clockFields = [self horizontal:@[
        [self well:self.clockHourField], colon, [self well:self.clockMinuteField],
        [self spacer], self.clockStart,
    ] spacing:4];
    self.clockForm = [self form:clockFields help:self.clockHelp];

    self.customBadge = [[KABadge alloc] initWithSymbol:@"timer" diameter:kBadge pointSize:12];
    self.customChevron = [self chevron];
    self.customRow = [self row:KAText(@"session.custom") badge:self.customBadge subtitle:nil trailing:self.customChevron action:@selector(toggleCustom:)];

    self.clockBadge = [[KABadge alloc] initWithSymbol:@"clock" diameter:kBadge pointSize:12];
    self.clockChevron = [self chevron];
    self.clockRow = [self row:KAText(@"session.clock") badge:self.clockBadge subtitle:nil trailing:self.clockChevron action:@selector(toggleClock:)];

    self.foreverHint = [self note:[KACopy format:@"session.foreverHint", 20L] size:11 width:kTextWidth];
    KABadge *foreverBadge = [[KABadge alloc] initWithSymbol:@"infinity" diameter:kBadge pointSize:12];
    KAPressable *foreverRow = [self row:KAText(@"session.forever") badge:foreverBadge subtitle:self.foreverHint trailing:nil action:@selector(startForever:)];

    NSStackView *modes = [self vertical:@[self.customRow, self.customForm, self.clockRow, self.clockForm, foreverRow] spacing:0];

    NSStackView *starters = [self vertical:@[presets, modes] spacing:8];
    self.starters = starters;
    return starters;
}

- (NSView *)buildRunning {
    self.screenBadge = [[KABadge alloc] initWithSymbol:@"display" diameter:kBadge pointSize:12];
    self.screenToggle = [KAToggle new];
    KAPressable *screenRow = [self row:KAText(@"session.screenOn") badge:self.screenBadge subtitle:nil trailing:self.screenToggle action:@selector(toggleScreen:)];

    self.stopButton = [self primary:KAText(@"session.stop") action:@selector(stopSession:) height:30];
    [self.stopButton.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;

    NSStackView *box = [self vertical:@[screenRow, self.stopButton] spacing:10];
    self.runningBox = box;
    return box;
}

- (NSView *)buildSettings {
    self.floorSlider = [NSSlider new];
    self.floorSlider.cell = [KASliderCell new];
    self.floorSlider.minValue = 10;
    self.floorSlider.maxValue = 50;
    self.floorSlider.doubleValue = 20;
    self.floorSlider.continuous = YES;
    self.floorSlider.target = self;
    self.floorSlider.action = @selector(floorChanged:);
    self.floorSlider.translatesAutoresizingMaskIntoConstraints = NO;
    self.floorSlider.accessibilityLabel = KAText(@"settings.floor");
    self.floorValue = [self label:@"20%" font:[NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium] color:NSColor.secondaryLabelColor];
    self.floorValue.alignment = NSTextAlignmentRight;
    NSStackView *floorTop = [self horizontal:@[[self settingTitle:KAText(@"settings.floor")], [self spacer], self.floorValue] spacing:8];
    NSTextField *floorDesc = [self note:KAText(@"settings.floorDesc") size:11 width:kInnerWidth];
    NSView *floorSection = [self setting:@[floorTop, self.floorSlider, floorDesc]];
    NSStackView *floorStack = (NSStackView *)floorSection.subviews.firstObject;
    [floorStack setCustomSpacing:3 afterView:floorTop];
    [floorStack setCustomSpacing:3 afterView:self.floorSlider];

    self.loginSwitch = [KAToggle new];
    self.loginSwitch.target = self;
    self.loginSwitch.action = @selector(loginChanged:);
    self.loginSwitch.accessibilityLabel = KAText(@"settings.login");
    self.loginDesc = [self note:KAText(@"settings.loginDesc") size:11 width:kInnerWidth];
    NSStackView *loginTop = [self horizontal:@[[self settingTitle:KAText(@"settings.login")], [self spacer], self.loginSwitch] spacing:8];
    NSView *loginSection = [self setting:@[loginTop, self.loginDesc]];

    self.keycap = [self label:@"" font:[NSFont systemFontOfSize:12 weight:NSFontWeightSemibold] color:NSColor.labelColor];
    self.keycapBox = [[KASurface alloc] initWithStyle:KASurfaceStyleKeycap];
    [self.keycapBox addSubview:self.keycap];
    [NSLayoutConstraint activateConstraints:@[
        [self.keycap.leadingAnchor constraintEqualToAnchor:self.keycapBox.leadingAnchor constant:7],
        [self.keycap.trailingAnchor constraintEqualToAnchor:self.keycapBox.trailingAnchor constant:-7],
        [self.keycap.centerYAnchor constraintEqualToAnchor:self.keycapBox.centerYAnchor],
        [self.keycapBox.heightAnchor constraintEqualToConstant:22],
        [self.keycapBox.widthAnchor constraintGreaterThanOrEqualToConstant:32],
    ]];
    self.recordButton = [self secondary:KAText(@"settings.record") action:@selector(recordShortcut:)];
    self.clearButton = [self secondary:KAText(@"settings.clear") action:@selector(clearShortcutAction:)];
    self.keyDesc = [self note:KAText(@"settings.shortcutDefault") size:11 width:kInnerWidth];
    NSStackView *keys = [self horizontal:@[self.keycapBox, self.recordButton, self.clearButton] spacing:6];
    NSStackView *keyTop = [self horizontal:@[[self settingTitle:KAText(@"settings.shortcut")], [self spacer], keys] spacing:8];
    NSView *keySection = [self setting:@[keyTop, self.keyDesc]];

    self.noteSwitch = [KAToggle new];
    self.noteSwitch.target = self;
    self.noteSwitch.action = @selector(notesChanged:);
    self.noteSwitch.accessibilityLabel = KAText(@"settings.notes");
    NSTextField *noteDesc = [self note:KAText(@"settings.notesDesc") size:11 width:kInnerWidth];
    NSStackView *noteTop = [self horizontal:@[[self settingTitle:KAText(@"settings.notes")], [self spacer], self.noteSwitch] spacing:8];
    NSView *noteSection = [self setting:@[noteTop, noteDesc]];

    return [self vertical:@[
        floorSection, [self rule],
        loginSection, [self rule],
        keySection, [self rule],
        noteSection,
    ] spacing:0];
}

- (NSView *)aboutHeading:(NSString *)title note:(NSString *)note {
    NSTextField *heading = [self settingTitle:title];
    NSMutableArray<NSView *> *views = [NSMutableArray arrayWithObject:heading];
    if (note.length) [views addObject:[self note:note size:11 width:kInnerWidth]];
    return [self padded:[self vertical:views spacing:4] top:11 bottom:6];
}

- (NSView *)buildAbout {
    KABadge *githubBadge = [[KABadge alloc] initWithSymbol:@"chevron.left.forwardslash.chevron.right" diameter:kBadge pointSize:11];
    NSTextField *githubSub = [self note:@"github.com/fft-fft/keep-awake-for-ai" size:11 width:kTextWidth];
    KAPressable *githubRow = [self row:KAText(@"about.openRepo") badge:githubBadge subtitle:githubSub trailing:[self chevron] action:@selector(openGitHub:)];
    githubRow.accessibilityLabel = KAText(@"about.githubA11y");

    KABadge *xBadge = [[KABadge alloc] initWithSymbol:@"at" diameter:kBadge pointSize:12];
    NSTextField *xSub = [self note:KAText(@"about.author") size:11 width:kTextWidth];
    KAPressable *xRow = [self row:@"X" badge:xBadge subtitle:xSub trailing:[self chevron] action:@selector(openX:)];
    xRow.accessibilityLabel = KAText(@"about.xA11y");

    KABadge *douyinBadge = [[KABadge alloc] initWithSymbol:@"play.rectangle.fill" diameter:kBadge pointSize:11];
    NSTextField *douyinSub = [self note:KAText(@"about.author") size:11 width:kTextWidth];
    KAPressable *douyinRow = [self row:KAText(@"about.douyin") badge:douyinBadge subtitle:douyinSub trailing:[self chevron] action:@selector(openDouyin:)];
    douyinRow.accessibilityLabel = KAText(@"about.douyinA11y");

    KABadge *xhsBadge = [[KABadge alloc] initWithSymbol:@"book.fill" diameter:kBadge pointSize:11];
    NSTextField *xhsSub = [self note:KAText(@"about.author") size:11 width:kTextWidth];
    KAPressable *xhsRow = [self row:KAText(@"about.xhs") badge:xhsBadge subtitle:xhsSub trailing:[self chevron] action:@selector(openXiaohongshu:)];
    xhsRow.accessibilityLabel = KAText(@"about.xhsA11y");

    return [self vertical:@[
        [self aboutHeading:KAText(@"about.githubHeading") note:nil],
        githubRow,
        [self rule],
        [self aboutHeading:KAText(@"about.followHeading") note:KAText(@"about.followNote")],
        xRow, douyinRow, xhsRow,
    ] spacing:0];
}

- (NSView *)buildFooter {
    KAPressable *quitRow = [self pressable:KAPressStyleRow title:KAText(@"quit") action:@selector(quit:)];
    NSTextField *quitLabel = [self label:KAText(@"quit") font:[NSFont systemFontOfSize:13] color:NSColor.labelColor];
    [quitRow addSubview:quitLabel];
    [NSLayoutConstraint activateConstraints:@[
        [quitLabel.leadingAnchor constraintEqualToAnchor:quitRow.leadingAnchor constant:kRowPad],
        [quitLabel.centerYAnchor constraintEqualToAnchor:quitRow.centerYAnchor],
        [quitRow.heightAnchor constraintEqualToConstant:26],
        [quitRow.widthAnchor constraintEqualToConstant:kContentWidth],
    ]];
    return quitRow;
}

- (void)build {
    NSView *header = [self buildHeader];

    NSView *hero = [self buildHero];
    NSView *starters = [self buildStarters];
    NSView *running = [self buildRunning];
    NSStackView *sessionPane = [self vertical:@[hero, starters, running] spacing:14];
    self.sessionPane = sessionPane;
    self.settingsPane = [self buildSettings];
    self.aboutPane = [self buildAbout];

    NSView *footerRule = [self rule];
    NSView *quit = [self buildFooter];

    self.column = [self vertical:@[header, sessionPane, self.settingsPane, self.aboutPane, footerRule, quit] spacing:0];
    self.column.edgeInsets = NSEdgeInsetsMake(kInset, kInset, 6, kInset);
    [self.column setCustomSpacing:14 afterView:header];
    [self.column setCustomSpacing:8 afterView:sessionPane];
    [self.column setCustomSpacing:2 afterView:self.settingsPane];
    [self.column setCustomSpacing:2 afterView:self.aboutPane];
    [self.column setCustomSpacing:5 afterView:footerRule];
    [self.view addSubview:self.column];
    [NSLayoutConstraint activateConstraints:@[
        [self.column.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.column.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.column.widthAnchor constraintEqualToConstant:kPanelWidth],
    ]];
}

#pragma mark State

- (void)render {
    if (!self.isViewLoaded) return;
    BOOL running = self.model.session != nil;
    if (running) {
        self.showsCustom = NO;
        self.showsClock = NO;
    }
    self.starters.hidden = running;
    self.runningBox.hidden = !running;
    self.customForm.hidden = !self.showsCustom;
    self.clockForm.hidden = !self.showsClock;
    self.sessionPane.hidden = self.pane != KAPaneSession;
    self.settingsPane.hidden = self.pane != KAPaneSettings;
    self.aboutPane.hidden = self.pane != KAPaneAbout;
    self.tabs.selectedIndex = self.pane;

    KAStatusText *status = [self.model currentStatus];
    self.kicker.stringValue = status.kicker;
    self.detail.stringValue = [self linedDetail:status.detail];
    switch (status.glyph) {
        case KAGlyphActive:
            [self.heroBadge setSymbol:@"sun.max.fill"];
            self.heroBadge.tone = KAToneAccent;
            break;
        case KAGlyphFailed:
            [self.heroBadge setSymbol:@"exclamationmark"];
            self.heroBadge.tone = KAToneWarning;
            break;
        case KAGlyphIdle:
            [self.heroBadge setSymbol:@"moon.zzz.fill"];
            self.heroBadge.tone = KAToneQuiet;
            break;
    }
    self.foreverHint.stringValue = [KACopy format:@"session.foreverHint", (long)self.model.floor];
    [self updateFormHelp];

    self.customBadge.tone = self.showsCustom ? KAToneAccent : KAToneQuiet;
    self.clockBadge.tone = self.showsClock ? KAToneAccent : KAToneQuiet;
    self.customChevron.image = [NSImage imageWithSystemSymbolName:self.showsCustom ? @"chevron.down" : @"chevron.right" accessibilityDescription:nil];
    self.clockChevron.image = [NSImage imageWithSystemSymbolName:self.showsClock ? @"chevron.down" : @"chevron.right" accessibilityDescription:nil];
    BOOL screenOn = self.model.session.screenOn;
    self.screenBadge.tone = screenOn ? KAToneAccent : KAToneQuiet;
    self.screenToggle.state = screenOn ? NSControlStateValueOn : NSControlStateValueOff;

    self.loginSwitch.state = self.model.launchAtLogin ? NSControlStateValueOn : NSControlStateValueOff;
    self.noteSwitch.state = self.model.notificationsEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    if (llround(self.floorSlider.doubleValue) != self.model.floor) {
        self.floorSlider.doubleValue = self.model.floor;
    }
    self.floorValue.stringValue = [NSString stringWithFormat:@"%ld%%", (long)self.model.floor];
    self.loginDesc.stringValue = self.model.loginDetail.length ? self.model.loginDetail : KAText(@"settings.loginDesc");
    self.keycap.stringValue = self.model.shortcutDisplay ?: @"";
    self.keycapBox.hidden = self.keycap.stringValue.length == 0;
    self.recordButton.title = KAText(self.model.recording ? @"settings.recording" : @"settings.record");
    self.recordButton.label.stringValue = self.recordButton.title;
    self.recordButton.selected = self.model.recording;
    self.keyDesc.stringValue = [self shortcutDescription];
    BOOL english = [KACopy isEnglish];
    self.zhButton.selected = !english;
    self.enButton.selected = english;
    [self updatePreferredSize];
}

// The status line is a run of facts joined by " · ". When it needs two lines,
// break between facts instead of leaving a dot at the start of a line.
- (NSString *)linedDetail:(NSString *)detail {
    NSArray<NSString *> *parts = [detail componentsSeparatedByString:@" · "];
    if (parts.count < 2) return detail ?: @"";
    NSDictionary *attributes = @{NSFontAttributeName: self.detail.font};
    CGFloat width = kTextWidth - 6;
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSString *line = nil;
    for (NSString *part in parts) {
        NSString *joined = line ? [NSString stringWithFormat:@"%@ · %@", line, part] : part;
        if (line && [joined sizeWithAttributes:attributes].width > width) {
            [lines addObject:line];
            line = part;
        } else {
            line = joined;
        }
    }
    if (line) [lines addObject:line];
    return [lines componentsJoinedByString:@"\n"];
}

- (NSString *)shortcutDescription {
    if (self.model.recording) {
        return self.model.shortcutHint.length ? KAText(self.model.shortcutHint) : KAText(@"settings.shortcutPress");
    }
    if (self.model.shortcutHint.length) return KAText(self.model.shortcutHint);
    if (self.model.shortcutKeyCode >= 0) return KAText(@"settings.shortcutOpen");
    return KAText(@"settings.shortcutDefault");
}

- (void)updateFormHelp {
    NSInteger hours = [KASessionLogic clamp:self.hoursField.integerValue min:0 max:23];
    NSInteger minutes = [KASessionLogic clamp:self.minutesField.integerValue min:0 max:59];
    self.customHelp.stringValue = [KASessionLogic customHelpForHours:hours minutes:minutes];
    self.customStart.enabled = hours * 60 + minutes >= 1;
    NSInteger clockHour = [KASessionLogic clamp:self.clockHourField.integerValue min:0 max:23];
    NSInteger clockMinute = [KASessionLogic clamp:self.clockMinuteField.integerValue min:0 max:59];
    KAClockTarget *target = [KASessionLogic clockTargetHour:clockHour minute:clockMinute now:[NSDate date] calendar:[NSCalendar currentCalendar]];
    self.clockHelp.stringValue = [KASessionLogic clockHelpForLabel:target.label];
}

- (void)updatePreferredSize {
    [self.view layoutSubtreeIfNeeded];
    CGFloat height = self.column.fittingSize.height;
    if (height < 160) height = 160;
    if (height > 760) height = 760;
    NSSize size = NSMakeSize(kPanelWidth, height);
    if (fabs(self.preferredContentSize.width - size.width) > 0.5 || fabs(self.preferredContentSize.height - size.height) > 1) {
        self.preferredContentSize = size;
    }
}

#pragma mark Actions

- (void)showSession:(id)sender {
    (void)sender;
    self.pane = KAPaneSession;
    [self render];
}

- (void)showSettings:(id)sender {
    (void)sender;
    self.pane = KAPaneSettings;
    [self render];
}

- (void)showAbout:(id)sender {
    (void)sender;
    self.pane = KAPaneAbout;
    [self render];
}

- (void)openURLString:(NSString *)string {
    NSURL *url = [NSURL URLWithString:string];
    if (url) [[NSWorkspace sharedWorkspace] openURL:url];
}

- (void)openGitHub:(id)sender {
    (void)sender;
    [self openURLString:kGitHubURL];
}

- (void)openX:(id)sender {
    (void)sender;
    [self openURLString:kXURL];
}

- (void)openDouyin:(id)sender {
    (void)sender;
    [self openURLString:kDouyinURL];
}

- (void)openXiaohongshu:(id)sender {
    (void)sender;
    [self openURLString:kXiaohongshuURL];
}

- (void)toggleCustom:(id)sender {
    (void)sender;
    self.showsCustom = !self.showsCustom;
    if (self.showsCustom) self.showsClock = NO;
    [self render];
}

- (void)toggleClock:(id)sender {
    (void)sender;
    self.showsClock = !self.showsClock;
    if (self.showsClock) self.showsCustom = NO;
    [self render];
}

- (void)startPreset:(KAPressable *)sender {
    self.pane = KAPaneSession;
    [self.model startDurationMinutes:sender.tag];
}

- (void)startCustom:(id)sender {
    (void)sender;
    NSInteger hours = [KASessionLogic clamp:self.hoursField.integerValue min:0 max:23];
    NSInteger minutes = [KASessionLogic clamp:self.minutesField.integerValue min:0 max:59];
    if (hours * 60 + minutes < 1) return;
    self.pane = KAPaneSession;
    [self.model startDurationMinutes:hours * 60 + minutes];
}

- (void)startClock:(id)sender {
    (void)sender;
    NSInteger hour = [KASessionLogic clamp:self.clockHourField.integerValue min:0 max:23];
    NSInteger minute = [KASessionLogic clamp:self.clockMinuteField.integerValue min:0 max:59];
    self.pane = KAPaneSession;
    [self.model startClockHour:hour minute:minute];
}

- (void)startForever:(id)sender {
    (void)sender;
    self.pane = KAPaneSession;
    [self.model startForever];
}

- (void)toggleScreen:(id)sender {
    (void)sender;
    [self.model setScreenOn:!self.model.session.screenOn];
}

- (void)stopSession:(id)sender {
    (void)sender;
    [self.model endByUser];
}

- (void)floorChanged:(NSSlider *)sender {
    [self.model setFloorPercent:(NSInteger)llround(sender.doubleValue)];
}

- (void)loginChanged:(KAToggle *)sender {
    [self.model setLaunchAtLoginEnabled:sender.state == NSControlStateValueOn];
}

- (void)notesChanged:(KAToggle *)sender {
    [self.model updateNotificationsEnabled:sender.state == NSControlStateValueOn];
}

- (void)chooseChinese:(id)sender {
    (void)sender;
    [KACopy setLanguage:KALanguageZhHans persist:YES];
}

- (void)chooseEnglish:(id)sender {
    (void)sender;
    [KACopy setLanguage:KALanguageEnglish persist:YES];
}

- (void)recordShortcut:(id)sender {
    (void)sender;
    [self.model beginRecording];
}

- (void)clearShortcutAction:(id)sender {
    (void)sender;
    [self.model clearShortcut];
}

- (void)quit:(id)sender {
    (void)sender;
    [NSApp terminate:nil];
}

- (void)controlTextDidChange:(NSNotification *)notification {
    (void)notification;
    [self updateFormHelp];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification {
    NSTextField *field = notification.object;
    BOOL hourField = field == self.hoursField || field == self.clockHourField;
    field.integerValue = [KASessionLogic clamp:field.integerValue min:0 max:(hourField ? 23 : 59)];
    [self updateFormHelp];
}

@end
