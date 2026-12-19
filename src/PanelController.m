#import "PanelController.h"
#import "AppModel.h"

static NSColor *KADyn(CGFloat lr, CGFloat lg, CGFloat lb, CGFloat dr, CGFloat dg, CGFloat db) {
    return [NSColor colorWithName:nil dynamicProvider:^NSColor *(NSAppearance *appearance) {
        NSAppearanceName match = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        BOOL dark = [match isEqualToString:NSAppearanceNameDarkAqua];
        if (dark) return [NSColor colorWithSRGBRed:dr green:dg blue:db alpha:1];
        return [NSColor colorWithSRGBRed:lr green:lg blue:lb alpha:1];
    }];
}

static NSColor *KAPanelColor(void) { return KADyn(230 / 255.0, 230 / 255.0, 235 / 255.0, 44 / 255.0, 44 / 255.0, 46 / 255.0); }
static NSColor *KACardColor(void) { return KADyn(1, 1, 1, 58 / 255.0, 58 / 255.0, 60 / 255.0); }
static NSColor *KAInkColor(void) { return KADyn(28 / 255.0, 28 / 255.0, 30 / 255.0, 245 / 255.0, 245 / 255.0, 247 / 255.0); }
static NSColor *KAMutedColor(void) { return KADyn(142 / 255.0, 142 / 255.0, 147 / 255.0, 152 / 255.0, 152 / 255.0, 157 / 255.0); }
static NSColor *KAStrokeColor(void) { return KADyn(228 / 255.0, 228 / 255.0, 232 / 255.0, 72 / 255.0, 72 / 255.0, 74 / 255.0); }
static NSColor *KAAccentColor(void) { return [NSColor colorWithSRGBRed:91 / 255.0 green:77 / 255.0 blue:1 alpha:1]; }
static NSColor *KAAccentSoft(void) { return KADyn(243 / 255.0, 242 / 255.0, 1, 44 / 255.0, 40 / 255.0, 84 / 255.0); }
static NSColor *KAAccentLine(void) { return KADyn(221 / 255.0, 217 / 255.0, 1, 91 / 255.0, 77 / 255.0, 1); }
static NSColor *KAQuitColor(void) { return KADyn(110 / 255.0, 110 / 255.0, 115 / 255.0, 152 / 255.0, 152 / 255.0, 157 / 255.0); }

@interface KAFlowView : NSView
@end

@implementation KAFlowView

- (BOOL)isFlipped { return YES; }

- (CGFloat)placeSubviews:(BOOL)place width:(CGFloat)width {
    CGFloat x = 0;
    CGFloat y = 0;
    CGFloat lineHeight = 0;
    for (NSView *view in self.subviews) {
        NSSize size = view.frame.size;
        if (size.width < 1) size.width = 72;
        if (size.height < 1) size.height = 34;
        if (x > 0 && x + size.width > width + 0.5) {
            x = 0;
            y += lineHeight + 8;
            lineHeight = 0;
        }
        if (place) view.frame = NSMakeRect(x, y, size.width, size.height);
        x += size.width + 8;
        if (size.height > lineHeight) lineHeight = size.height;
    }
    return y + lineHeight;
}

- (void)layout {
    [super layout];
    CGFloat width = NSWidth(self.bounds);
    if (width < 10) width = 372;
    [self placeSubviews:YES width:width];
}

- (NSSize)intrinsicContentSize {
    return NSMakeSize(372, MAX(34, [self placeSubviews:NO width:372]));
}

@end

@interface KAPanelController () <NSTextFieldDelegate>
@property (nonatomic) KAAppModel *model;
@property (nonatomic) NSStackView *outer;
@property (nonatomic) NSView *sessionCard;
@property (nonatomic) NSView *settingsCard;
@property (nonatomic) NSTextField *kicker;
@property (nonatomic) NSTextField *detail;
@property (nonatomic) NSStackView *starters;
@property (nonatomic) KAFlowView *flow;
@property (nonatomic) NSTextField *foreverHint;
@property (nonatomic) NSView *customForm;
@property (nonatomic) NSView *clockForm;
@property (nonatomic) NSStackView *runningBox;
@property (nonatomic) NSButton *screenButton;
@property (nonatomic) NSButton *customButton;
@property (nonatomic) NSButton *clockButton;
@property (nonatomic) NSTextField *hoursField;
@property (nonatomic) NSTextField *minutesField;
@property (nonatomic) NSTextField *clockHourField;
@property (nonatomic) NSTextField *clockMinuteField;
@property (nonatomic) NSTextField *customHelp;
@property (nonatomic) NSTextField *clockHelp;
@property (nonatomic) NSButton *customStart;
@property (nonatomic) NSButton *clockStart;
@property (nonatomic) NSButton *stopButton;
@property (nonatomic) NSButton *sessionTab;
@property (nonatomic) NSButton *settingsTab;
@property (nonatomic) NSSlider *floorSlider;
@property (nonatomic) NSTextField *floorValue;
@property (nonatomic) NSSwitch *loginSwitch;
@property (nonatomic) NSTextField *loginDesc;
@property (nonatomic) NSSwitch *noteSwitch;
@property (nonatomic) NSTextField *keycap;
@property (nonatomic) NSLayoutConstraint *keycapWidth;
@property (nonatomic) NSButton *recordButton;
@property (nonatomic) NSButton *clearButton;
@property (nonatomic) NSTextField *keyDesc;
@property (nonatomic) NSButton *quitButton;
@property (nonatomic) NSMutableArray<NSButton *> *chips;
@property (nonatomic) NSMutableArray<NSButton *> *minorButtons;
@property (nonatomic) NSMutableArray<NSTextField *> *inkLabels;
@property (nonatomic) NSMutableArray<NSTextField *> *mutedLabels;
@property (nonatomic) NSMutableArray<NSView *> *hairlines;
@property (nonatomic) NSMutableArray<NSView *> *cards;
@property (nonatomic) BOOL showsCustom;
@property (nonatomic) BOOL showsClock;
@property (nonatomic) BOOL showingSettings;
@end

@implementation KAPanelController

- (instancetype)initWithModel:(KAAppModel *)model {
    self = [super initWithNibName:nil bundle:nil];
    if (!self) return nil;
    _model = model;
    _chips = [NSMutableArray array];
    _minorButtons = [NSMutableArray array];
    _inkLabels = [NSMutableArray array];
    _mutedLabels = [NSMutableArray array];
    _hairlines = [NSMutableArray array];
    _cards = [NSMutableArray array];
    return self;
}

- (void)loadView {
    self.view = [NSView new];
    self.view.wantsLayer = YES;
    [self build];
    [self render];
}

- (NSTextField *)label:(NSString *)text size:(CGFloat)size weight:(NSFontWeight)weight muted:(BOOL)muted {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont systemFontOfSize:size weight:weight];
    label.maximumNumberOfLines = 1;
    if (muted) [self.mutedLabels addObject:label];
    else [self.inkLabels addObject:label];
    return label;
}

- (NSTextField *)wrapping:(NSString *)text size:(CGFloat)size {
    NSTextField *label = [self label:text size:size weight:NSFontWeightRegular muted:YES];
    label.maximumNumberOfLines = 4;
    label.cell.wraps = YES;
    label.lineBreakMode = NSLineBreakByWordWrapping;
    label.preferredMaxLayoutWidth = 372;
    [label setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    return label;
}

- (NSButton *)flowChip:(NSString *)title action:(SEL)action tag:(NSInteger)tag {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.tag = tag;
    button.bordered = NO;
    button.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightMedium];
    button.alignment = NSTextAlignmentCenter;
    button.wantsLayer = YES;
    NSSize text = [title sizeWithAttributes:@{NSFontAttributeName: button.font}];
    button.frame = NSMakeRect(0, 0, ceil(text.width) + 28, 34);
    [self.flow addSubview:button];
    [self.chips addObject:button];
    return button;
}

- (NSButton *)barChip:(NSString *)title action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightMedium];
    button.wantsLayer = YES;
    button.translatesAutoresizingMaskIntoConstraints = NO;
    NSSize text = [title sizeWithAttributes:@{NSFontAttributeName: button.font}];
    [button.widthAnchor constraintEqualToConstant:ceil(text.width) + 28].active = YES;
    [button.heightAnchor constraintEqualToConstant:34].active = YES;
    [self.chips addObject:button];
    return button;
}

- (NSButton *)primary:(NSString *)title action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.wantsLayer = YES;
    button.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    NSSize text = [title sizeWithAttributes:@{NSFontAttributeName: button.font}];
    [button.widthAnchor constraintGreaterThanOrEqualToConstant:ceil(text.width) + 28].active = YES;
    [button.heightAnchor constraintEqualToConstant:34].active = YES;
    return button;
}

- (NSButton *)minor:(NSString *)title wide:(NSString *)wide action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.wantsLayer = YES;
    button.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    NSSize text = [(wide ?: title) sizeWithAttributes:@{NSFontAttributeName: button.font}];
    [button.widthAnchor constraintEqualToConstant:ceil(text.width) + 20].active = YES;
    [button.heightAnchor constraintEqualToConstant:30].active = YES;
    [self.minorButtons addObject:button];
    return button;
}

- (NSTextField *)numberField:(NSInteger)value max:(NSInteger)max {
    NSTextField *field = [NSTextField new];
    field.font = [NSFont monospacedDigitSystemFontOfSize:14 weight:NSFontWeightRegular];
    field.alignment = NSTextAlignmentCenter;
    field.integerValue = value;
    field.delegate = self;
    field.translatesAutoresizingMaskIntoConstraints = NO;
    NSNumberFormatter *formatter = [NSNumberFormatter new];
    formatter.allowsFloats = NO;
    formatter.minimum = @0;
    formatter.maximum = @(max);
    field.formatter = formatter;
    [field.widthAnchor constraintEqualToConstant:52].active = YES;
    [field.heightAnchor constraintEqualToConstant:34].active = YES;
    return field;
}

- (NSView *)cardWrapping:(NSStackView *)inner {
    NSView *card = [NSView new];
    card.wantsLayer = YES;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    inner.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:inner];
    [NSLayoutConstraint activateConstraints:@[
        [inner.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [inner.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [inner.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [inner.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-14],
    ]];
    [self.cards addObject:card];
    return card;
}

- (NSStackView *)horizontal:(NSArray<NSView *> *)views spacing:(CGFloat)spacing {
    NSStackView *stack = [NSStackView stackViewWithViews:views];
    stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    stack.alignment = NSLayoutAttributeCenterY;
    stack.spacing = spacing;
    return stack;
}

- (NSView *)hairline {
    NSView *line = [NSView new];
    line.wantsLayer = YES;
    line.translatesAutoresizingMaskIntoConstraints = NO;
    [line.heightAnchor constraintEqualToConstant:1].active = YES;
    [self.hairlines addObject:line];
    return line;
}

- (NSView *)formWithFields:(NSArray<NSView *> *)fields help:(NSTextField *)help {
    NSStackView *row = [self horizontal:fields spacing:6];
    NSStackView *form = [NSStackView stackViewWithViews:@[row, help]];
    form.orientation = NSUserInterfaceLayoutOrientationVertical;
    form.alignment = NSLayoutAttributeLeading;
    form.spacing = 8;
    form.translatesAutoresizingMaskIntoConstraints = NO;
    [row.widthAnchor constraintEqualToAnchor:form.widthAnchor].active = YES;
    [help.widthAnchor constraintEqualToAnchor:form.widthAnchor].active = YES;
    return form;
}

- (void)build {
    self.sessionTab = [NSButton buttonWithTitle:@"会话" target:self action:@selector(showSession:)];
    self.settingsTab = [NSButton buttonWithTitle:@"设置" target:self action:@selector(showSettings:)];
    for (NSButton *tab in @[self.sessionTab, self.settingsTab]) {
        tab.bordered = NO;
        tab.wantsLayer = YES;
        tab.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
        tab.translatesAutoresizingMaskIntoConstraints = NO;
        [tab.heightAnchor constraintEqualToConstant:32].active = YES;
    }
    NSStackView *tabs = [self horizontal:@[self.sessionTab, self.settingsTab] spacing:4];
    tabs.distribution = NSStackViewDistributionFillEqually;
    [tabs.heightAnchor constraintEqualToConstant:36].active = YES;

    self.kicker = [self label:@"正常休眠" size:17 weight:NSFontWeightBold muted:NO];
    self.detail = [self wrapping:@"屏幕和系统都按系统设置 · 接通电源" size:13];
    self.flow = [KAFlowView new];
    [self.flow setContentHuggingPriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationVertical];
    [self flowChip:@"30 分钟" action:@selector(startPreset:) tag:30];
    [self flowChip:@"1 小时" action:@selector(startPreset:) tag:60];
    [self flowChip:@"2 小时" action:@selector(startPreset:) tag:120];
    [self flowChip:@"4 小时" action:@selector(startPreset:) tag:240];
    self.customButton = [self flowChip:@"自定义时长" action:@selector(toggleCustom:) tag:0];
    self.clockButton = [self flowChip:@"直到某个钟点" action:@selector(toggleClock:) tag:0];
    [self flowChip:@"直到我关掉" action:@selector(startForever:) tag:0];
    self.foreverHint = [self wrapping:@"直到我关掉时，电量到 20% 仍会结束。" size:12];

    self.hoursField = [self numberField:0 max:23];
    self.minutesField = [self numberField:45 max:59];
    self.customHelp = [self wrapping:@"最短 1 分钟。" size:12];
    self.customStart = [self primary:@"开始" action:@selector(startCustom:)];
    NSView *customSpacer = [NSView new];
    [customSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.customForm = [self formWithFields:@[
        self.hoursField, [self label:@"小时" size:13 weight:NSFontWeightRegular muted:YES],
        self.minutesField, [self label:@"分钟" size:13 weight:NSFontWeightRegular muted:YES],
        customSpacer, self.customStart,
    ] help:self.customHelp];

    self.clockHourField = [self numberField:7 max:23];
    self.clockMinuteField = [self numberField:30 max:59];
    self.clockHelp = [self wrapping:@"" size:12];
    self.clockStart = [self primary:@"开始" action:@selector(startClock:)];
    NSView *clockSpacer = [NSView new];
    [clockSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.clockForm = [self formWithFields:@[
        self.clockHourField, [self label:@":" size:13 weight:NSFontWeightRegular muted:YES],
        self.clockMinuteField, clockSpacer, self.clockStart,
    ] help:self.clockHelp];

    self.starters = [NSStackView stackViewWithViews:@[self.flow, self.foreverHint, self.customForm, self.clockForm]];
    self.starters.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.starters.alignment = NSLayoutAttributeLeading;
    self.starters.spacing = 10;
    self.starters.detachesHiddenViews = YES;

    self.screenButton = [self barChip:@"屏幕保持常亮" action:@selector(toggleScreen:)];
    self.stopButton = [self primary:@"结束保持" action:@selector(stopSession:)];
    self.runningBox = [self horizontal:@[self.screenButton, self.stopButton] spacing:8];

    NSStackView *sessionInner = [NSStackView stackViewWithViews:@[self.kicker, self.detail, self.starters, self.runningBox]];
    sessionInner.orientation = NSUserInterfaceLayoutOrientationVertical;
    sessionInner.alignment = NSLayoutAttributeLeading;
    sessionInner.spacing = 8;
    sessionInner.detachesHiddenViews = YES;
    [sessionInner setCustomSpacing:4 afterView:self.kicker];
    [sessionInner setCustomSpacing:14 afterView:self.detail];
    self.sessionCard = [self cardWrapping:sessionInner];

    self.floorSlider = [NSSlider sliderWithValue:20 minValue:10 maxValue:50 target:self action:@selector(floorChanged:)];
    self.floorSlider.continuous = YES;
    self.floorSlider.translatesAutoresizingMaskIntoConstraints = NO;
    [self.floorSlider setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.floorValue = [self label:@"20%" size:14 weight:NSFontWeightSemibold muted:NO];
    self.floorValue.alignment = NSTextAlignmentRight;
    [self.floorValue.widthAnchor constraintGreaterThanOrEqualToConstant:40].active = YES;
    NSTextField *floorTitle = [self label:@"电量下限" size:14 weight:NSFontWeightSemibold muted:NO];
    NSTextField *floorDesc = [self wrapping:@"低于这个电量就结束会话，回到正常休眠。「直到我关掉」也一样。" size:12.5];
    NSStackView *floorRow = [self horizontal:@[self.floorSlider, self.floorValue] spacing:10];

    self.loginSwitch = [NSSwitch new];
    self.loginSwitch.target = self;
    self.loginSwitch.action = @selector(loginChanged:);
    self.loginDesc = [self wrapping:@"启动后只留在菜单栏，不会自己开始会话。" size:12.5];
    NSTextField *loginTitle = [self label:@"登录时启动" size:14 weight:NSFontWeightSemibold muted:NO];

    self.keycap = [self label:@"" size:12.5 weight:NSFontWeightMedium muted:NO];
    self.keycap.alignment = NSTextAlignmentCenter;
    self.keycap.wantsLayer = YES;
    self.keycap.translatesAutoresizingMaskIntoConstraints = NO;
    [self.keycap.heightAnchor constraintEqualToConstant:30].active = YES;
    self.keycapWidth = [self.keycap.widthAnchor constraintEqualToConstant:44];
    self.keycapWidth.active = YES;
    self.recordButton = [self minor:@"录制" wide:@"正在录制" action:@selector(recordShortcut:)];
    self.clearButton = [self minor:@"清除" wide:nil action:@selector(clearShortcutAction:)];
    self.keyDesc = [self wrapping:@"默认不设置，避免占用已有的组合键。" size:12.5];
    NSTextField *keyTitle = [self label:@"快捷键" size:14 weight:NSFontWeightSemibold muted:NO];
    NSStackView *keys = [self horizontal:@[self.keycap, self.recordButton, self.clearButton] spacing:6];

    self.noteSwitch = [NSSwitch new];
    self.noteSwitch.target = self;
    self.noteSwitch.action = @selector(notesChanged:);
    NSTextField *noteTitle = [self label:@"通知" size:14 weight:NSFontWeightSemibold muted:NO];
    NSTextField *noteDesc = [self wrapping:@"只在时间到，或因电量、合盖结束时出现。关掉也不影响菜单栏里的状态。" size:12.5];

    NSView *loginSpacer = [NSView new];
    NSView *keySpacer = [NSView new];
    NSView *noteSpacer = [NSView new];
    for (NSView *spacer in @[loginSpacer, keySpacer, noteSpacer]) {
        [spacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    }
    NSStackView *loginTop = [self horizontal:@[loginTitle, loginSpacer, self.loginSwitch] spacing:8];
    NSStackView *keyTop = [self horizontal:@[keyTitle, keySpacer, keys] spacing:8];
    NSStackView *noteTop = [self horizontal:@[noteTitle, noteSpacer, self.noteSwitch] spacing:8];

    NSStackView *settingsInner = [NSStackView stackViewWithViews:@[
        floorTitle, floorRow, floorDesc, [self hairline],
        loginTop, self.loginDesc, [self hairline],
        keyTop, self.keyDesc, [self hairline],
        noteTop, noteDesc,
    ]];
    settingsInner.orientation = NSUserInterfaceLayoutOrientationVertical;
    settingsInner.alignment = NSLayoutAttributeLeading;
    settingsInner.spacing = 8;
    [settingsInner setCustomSpacing:14 afterView:floorDesc];
    [settingsInner setCustomSpacing:14 afterView:self.loginDesc];
    [settingsInner setCustomSpacing:14 afterView:self.keyDesc];
    self.settingsCard = [self cardWrapping:settingsInner];

    self.quitButton = [NSButton buttonWithTitle:@"退出" target:self action:@selector(quit:)];
    self.quitButton.bordered = NO;
    self.quitButton.wantsLayer = YES;
    self.quitButton.font = [NSFont systemFontOfSize:14 weight:NSFontWeightMedium];
    self.quitButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.quitButton.heightAnchor constraintEqualToConstant:42].active = YES;

    self.outer = [NSStackView stackViewWithViews:@[tabs, self.sessionCard, self.settingsCard, self.quitButton]];
    self.outer.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.outer.alignment = NSLayoutAttributeLeading;
    self.outer.spacing = 8;
    self.outer.detachesHiddenViews = YES;
    self.outer.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.outer];
    [NSLayoutConstraint activateConstraints:@[
        [self.outer.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:8],
        [self.outer.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:8],
        [self.outer.widthAnchor constraintEqualToConstant:404],
    ]];
    for (NSView *view in @[tabs, self.sessionCard, self.settingsCard, self.quitButton]) {
        [view.widthAnchor constraintEqualToAnchor:self.outer.widthAnchor].active = YES;
    }
    for (NSView *view in @[self.starters, self.runningBox, self.customForm, self.clockForm, floorRow, loginTop, keyTop, noteTop]) {
        [view.widthAnchor constraintEqualToConstant:372].active = YES;
    }
    for (NSView *line in self.hairlines) {
        [line.widthAnchor constraintEqualToAnchor:self.outer.widthAnchor constant:-32].active = YES;
    }
    [self.flow.widthAnchor constraintEqualToConstant:372].active = YES;
}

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
    self.sessionCard.hidden = self.showingSettings;
    self.settingsCard.hidden = !self.showingSettings;

    KAStatusText *status = [self.model currentStatus];
    self.kicker.stringValue = status.kicker;
    self.detail.stringValue = status.detail;
    self.foreverHint.stringValue = [NSString stringWithFormat:@"直到我关掉时，电量到 %ld%% 仍会结束。", (long)self.model.floor];
    [self updateFormHelp];

    self.loginSwitch.state = self.model.launchAtLogin ? NSControlStateValueOn : NSControlStateValueOff;
    self.noteSwitch.state = self.model.notificationsEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    if (llround(self.floorSlider.doubleValue) != self.model.floor) {
        self.floorSlider.doubleValue = self.model.floor;
    }
    self.floorValue.stringValue = [NSString stringWithFormat:@"%ld%%", (long)self.model.floor];
    self.loginDesc.stringValue = self.model.loginDetail.length ? self.model.loginDetail : @"启动后只留在菜单栏，不会自己开始会话。";
    self.keycap.stringValue = self.model.shortcutDisplay ?: @"";
    self.keycap.hidden = self.keycap.stringValue.length == 0;
    if (!self.keycap.hidden) {
        NSFont *font = self.keycap.font ?: [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
        NSSize text = [self.keycap.stringValue sizeWithAttributes:@{NSFontAttributeName: font}];
        self.keycapWidth.constant = MAX(44, ceil(text.width) + 20);
    }
    self.recordButton.title = self.model.recording ? @"正在录制" : @"录制";
    self.keyDesc.stringValue = [self shortcutDescription];
    [self applyChrome];
    [self updatePreferredSize];
}

- (NSString *)shortcutDescription {
    if (self.model.recording) {
        return self.model.shortcutHint.length ? self.model.shortcutHint : @"请按下快捷键。Esc 取消。";
    }
    if (self.model.shortcutHint.length) return self.model.shortcutHint;
    if (self.model.shortcutKeyCode >= 0) return @"面板打开时，这个快捷键不重复触发。";
    return @"默认不设置，避免占用已有的组合键。";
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
    CGFloat height = self.outer.fittingSize.height + 16;
    if (height < 160) height = 160;
    if (height > 760) height = 760;
    NSSize size = NSMakeSize(420, height);
    if (fabs(self.preferredContentSize.width - size.width) > 0.5 || fabs(self.preferredContentSize.height - size.height) > 1) {
        self.preferredContentSize = size;
    }
}

- (void)applyChrome {
    [self.view.effectiveAppearance performAsCurrentDrawingAppearance:^{
        self.view.layer.backgroundColor = KAPanelColor().CGColor;
        for (NSView *card in self.cards) {
            card.layer.cornerRadius = 16;
            card.layer.masksToBounds = YES;
            card.layer.backgroundColor = KACardColor().CGColor;
        }
        for (NSView *line in self.hairlines) {
            line.layer.backgroundColor = KAStrokeColor().CGColor;
        }
        for (NSTextField *label in self.inkLabels) label.textColor = KAInkColor();
        for (NSTextField *label in self.mutedLabels) label.textColor = KAMutedColor();
        self.keycap.layer.cornerRadius = 15;
        self.keycap.layer.borderWidth = 1;
        self.keycap.layer.borderColor = KAStrokeColor().CGColor;
        self.keycap.layer.backgroundColor = KACardColor().CGColor;
        [self styleTab:self.sessionTab selected:!self.showingSettings];
        [self styleTab:self.settingsTab selected:self.showingSettings];
        for (NSButton *chip in self.chips) {
            BOOL selected = (chip == self.customButton && self.showsCustom) ||
                            (chip == self.clockButton && self.showsClock) ||
                            (chip == self.screenButton && self.model.session.screenOn);
            [self styleChip:chip selected:selected];
        }
        for (NSButton *button in @[self.customStart, self.clockStart, self.stopButton]) {
            button.layer.cornerRadius = 10;
            button.layer.backgroundColor = KAAccentColor().CGColor;
            button.contentTintColor = NSColor.whiteColor;
        }
        for (NSButton *button in self.minorButtons) {
            BOOL recording = button == self.recordButton && self.model.recording;
            button.layer.cornerRadius = 15;
            button.layer.borderWidth = 1;
            button.layer.backgroundColor = recording ? KAAccentColor().CGColor : KACardColor().CGColor;
            button.layer.borderColor = recording ? KAAccentColor().CGColor : KAStrokeColor().CGColor;
            button.contentTintColor = recording ? NSColor.whiteColor : KAInkColor();
        }
        self.quitButton.layer.cornerRadius = 14;
        self.quitButton.layer.backgroundColor = KACardColor().CGColor;
        self.quitButton.contentTintColor = KAQuitColor();
    }];
}

- (void)styleTab:(NSButton *)button selected:(BOOL)selected {
    button.layer.cornerRadius = 11;
    if (selected) {
        button.layer.backgroundColor = KACardColor().CGColor;
        button.contentTintColor = KAInkColor();
        button.layer.shadowOpacity = 0.08;
        button.layer.shadowRadius = 6;
        button.layer.shadowOffset = CGSizeMake(0, 1);
        button.layer.masksToBounds = NO;
    } else {
        button.layer.backgroundColor = NSColor.clearColor.CGColor;
        button.contentTintColor = KAMutedColor();
        button.layer.shadowOpacity = 0;
    }
}

- (void)styleChip:(NSButton *)button selected:(BOOL)selected {
    button.layer.cornerRadius = 17;
    button.layer.borderWidth = 1;
    if (selected) {
        button.layer.backgroundColor = KAAccentSoft().CGColor;
        button.layer.borderColor = KAAccentLine().CGColor;
        button.contentTintColor = KAAccentColor();
    } else {
        button.layer.backgroundColor = KACardColor().CGColor;
        button.layer.borderColor = KAStrokeColor().CGColor;
        button.contentTintColor = KAInkColor();
    }
}

- (void)showSession:(id)sender {
    (void)sender;
    self.showingSettings = NO;
    [self render];
}

- (void)showSettings:(id)sender {
    (void)sender;
    self.showingSettings = YES;
    [self render];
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

- (void)startPreset:(NSButton *)sender {
    self.showingSettings = NO;
    [self.model startDurationMinutes:sender.tag];
}

- (void)startCustom:(id)sender {
    (void)sender;
    NSInteger hours = [KASessionLogic clamp:self.hoursField.integerValue min:0 max:23];
    NSInteger minutes = [KASessionLogic clamp:self.minutesField.integerValue min:0 max:59];
    if (hours * 60 + minutes < 1) return;
    self.showingSettings = NO;
    [self.model startDurationMinutes:hours * 60 + minutes];
}

- (void)startClock:(id)sender {
    (void)sender;
    NSInteger hour = [KASessionLogic clamp:self.clockHourField.integerValue min:0 max:23];
    NSInteger minute = [KASessionLogic clamp:self.clockMinuteField.integerValue min:0 max:59];
    self.showingSettings = NO;
    [self.model startClockHour:hour minute:minute];
}

- (void)startForever:(id)sender {
    (void)sender;
    self.showingSettings = NO;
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

- (void)loginChanged:(NSSwitch *)sender {
    [self.model setLaunchAtLoginEnabled:sender.state == NSControlStateValueOn];
}

- (void)notesChanged:(NSSwitch *)sender {
    [self.model updateNotificationsEnabled:sender.state == NSControlStateValueOn];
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
