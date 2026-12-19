#import "PanelController.h"
#import "AppModel.h"

static const CGFloat kPanelWidth = 420;
static const CGFloat kMargin = 12;
static const CGFloat kCardPad = 14;
static const CGFloat kStackWidth = 396;
static const CGFloat kContentWidth = 368;

static NSColor *KADyn(CGFloat lr, CGFloat lg, CGFloat lb, CGFloat dr, CGFloat dg, CGFloat db) {
    return [NSColor colorWithName:nil dynamicProvider:^NSColor *(NSAppearance *appearance) {
        NSAppearanceName match = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        BOOL dark = [match isEqualToString:NSAppearanceNameDarkAqua];
        if (dark) return [NSColor colorWithSRGBRed:dr green:dg blue:db alpha:1];
        return [NSColor colorWithSRGBRed:lr green:lg blue:lb alpha:1];
    }];
}

static NSColor *KAPanelColor(void) { return KADyn(245 / 255.0, 245 / 255.0, 247 / 255.0, 28 / 255.0, 28 / 255.0, 30 / 255.0); }
static NSColor *KACardColor(void) { return KADyn(1, 1, 1, 44 / 255.0, 44 / 255.0, 46 / 255.0); }
static NSColor *KAInkColor(void) { return KADyn(29 / 255.0, 29 / 255.0, 31 / 255.0, 245 / 255.0, 245 / 255.0, 247 / 255.0); }
static NSColor *KAMutedColor(void) { return KADyn(99 / 255.0, 99 / 255.0, 102 / 255.0, 174 / 255.0, 174 / 255.0, 178 / 255.0); }
static NSColor *KAStrokeColor(void) { return KADyn(226 / 255.0, 226 / 255.0, 230 / 255.0, 72 / 255.0, 72 / 255.0, 74 / 255.0); }
static NSColor *KATrackColor(void) { return KADyn(232 / 255.0, 232 / 255.0, 236 / 255.0, 58 / 255.0, 58 / 255.0, 60 / 255.0); }
static NSColor *KAChipColor(void) { return KADyn(1, 1, 1, 62 / 255.0, 62 / 255.0, 66 / 255.0); }
static NSColor *KASelectedTabColor(void) { return KADyn(1, 1, 1, 72 / 255.0, 72 / 255.0, 74 / 255.0); }
static NSColor *KAAccentColor(void) { return [NSColor colorWithSRGBRed:91 / 255.0 green:77 / 255.0 blue:1 alpha:1]; }
static NSColor *KAAccentSoft(void) { return KADyn(238 / 255.0, 237 / 255.0, 1, 48 / 255.0, 44 / 255.0, 92 / 255.0); }
static NSColor *KAAccentLine(void) { return KADyn(210 / 255.0, 206 / 255.0, 1, 120 / 255.0, 110 / 255.0, 1); }
static NSColor *KAQuitColor(void) { return KADyn(110 / 255.0, 110 / 255.0, 115 / 255.0, 174 / 255.0, 174 / 255.0, 178 / 255.0); }

@interface KAPanelController () <NSTextFieldDelegate>
- (void)applyChrome;
@property (nonatomic) KAAppModel *model;
@property (nonatomic) NSStackView *column;
@property (nonatomic) NSStackView *outer;
@property (nonatomic) NSView *tabTrack;
@property (nonatomic) NSView *footerLine;
@property (nonatomic) NSView *sessionCard;
@property (nonatomic) NSView *settingsCard;
@property (nonatomic) NSTextField *kicker;
@property (nonatomic) NSTextField *detail;
@property (nonatomic) NSStackView *starters;
@property (nonatomic) NSStackView *presetRow;
@property (nonatomic) NSStackView *modeRow;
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

@interface KAPanelView : NSView
@property (nonatomic, weak) KAPanelController *panel;
@end

@implementation KAPanelView

- (void)viewDidChangeEffectiveAppearance {
    [super viewDidChangeEffectiveAppearance];
    [self.panel applyChrome];
}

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
    KAPanelView *view = [KAPanelView new];
    view.panel = self;
    view.wantsLayer = YES;
    self.view = view;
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
    label.preferredMaxLayoutWidth = kContentWidth;
    [label setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    return label;
}

- (NSButton *)gridChip:(NSString *)title action:(SEL)action tag:(NSInteger)tag {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.tag = tag;
    button.bordered = NO;
    button.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    button.alignment = NSTextAlignmentCenter;
    button.lineBreakMode = NSLineBreakByTruncatingTail;
    button.wantsLayer = YES;
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button.heightAnchor constraintEqualToConstant:32].active = YES;
    [button setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [button setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self.chips addObject:button];
    return button;
}

- (NSStackView *)chipRow:(NSArray<NSView *> *)views {
    NSStackView *row = [self horizontal:views spacing:6];
    row.distribution = NSStackViewDistributionFillEqually;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    return row;
}

- (NSButton *)primary:(NSString *)title action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.wantsLayer = YES;
    button.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    NSSize text = [title sizeWithAttributes:@{NSFontAttributeName: button.font}];
    [button.widthAnchor constraintGreaterThanOrEqualToConstant:ceil(text.width) + 28].active = YES;
    [button.heightAnchor constraintEqualToConstant:32].active = YES;
    return button;
}

- (NSButton *)minor:(NSString *)title wide:(NSString *)wide action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.wantsLayer = YES;
    button.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    NSSize text = [(wide ?: title) sizeWithAttributes:@{NSFontAttributeName: button.font}];
    [button.widthAnchor constraintEqualToConstant:ceil(text.width) + 22].active = YES;
    [button.heightAnchor constraintEqualToConstant:28].active = YES;
    [self.minorButtons addObject:button];
    return button;
}

- (NSTextField *)numberField:(NSInteger)value max:(NSInteger)max digits:(NSInteger)digits {
    NSTextField *field = [NSTextField new];
    field.font = [NSFont monospacedDigitSystemFontOfSize:15 weight:NSFontWeightMedium];
    field.alignment = NSTextAlignmentCenter;
    field.integerValue = value;
    field.delegate = self;
    field.bezeled = NO;
    field.bordered = NO;
    field.drawsBackground = YES;
    field.focusRingType = NSFocusRingTypeNone;
    field.wantsLayer = YES;
    field.layer.masksToBounds = YES;
    field.layer.cornerRadius = 8;
    field.translatesAutoresizingMaskIntoConstraints = NO;
    NSNumberFormatter *formatter = [NSNumberFormatter new];
    formatter.allowsFloats = NO;
    formatter.minimum = @0;
    formatter.maximum = @(max);
    formatter.usesGroupingSeparator = NO;
    formatter.minimumIntegerDigits = digits;
    field.formatter = formatter;
    [field.widthAnchor constraintEqualToConstant:48].active = YES;
    [field.heightAnchor constraintEqualToConstant:32].active = YES;
    return field;
}

- (NSView *)cardWrapping:(NSStackView *)inner {
    NSView *card = [NSView new];
    card.wantsLayer = YES;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    inner.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:inner];
    [NSLayoutConstraint activateConstraints:@[
        [inner.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:kCardPad],
        [inner.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-kCardPad],
        [inner.topAnchor constraintEqualToAnchor:card.topAnchor constant:kCardPad],
        [inner.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-kCardPad],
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
    NSView *line = [self hairline];
    NSStackView *row = [self horizontal:fields spacing:6];
    NSStackView *form = [NSStackView stackViewWithViews:@[line, row, help]];
    form.orientation = NSUserInterfaceLayoutOrientationVertical;
    form.alignment = NSLayoutAttributeLeading;
    form.spacing = 8;
    form.translatesAutoresizingMaskIntoConstraints = NO;
    [form setCustomSpacing:10 afterView:line];
    [row.widthAnchor constraintEqualToAnchor:form.widthAnchor].active = YES;
    [help.widthAnchor constraintEqualToAnchor:form.widthAnchor].active = YES;
    return form;
}

- (NSButton *)tabButton:(NSString *)title action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bordered = NO;
    button.wantsLayer = YES;
    button.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button.heightAnchor constraintEqualToConstant:30].active = YES;
    [button setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    return button;
}

- (void)build {
    self.sessionTab = [self tabButton:@"会话" action:@selector(showSession:)];
    self.settingsTab = [self tabButton:@"设置" action:@selector(showSettings:)];
    NSStackView *tabs = [self horizontal:@[self.sessionTab, self.settingsTab] spacing:2];
    tabs.distribution = NSStackViewDistributionFillEqually;
    tabs.translatesAutoresizingMaskIntoConstraints = NO;

    self.tabTrack = [NSView new];
    self.tabTrack.wantsLayer = YES;
    self.tabTrack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.tabTrack addSubview:tabs];
    [self.tabTrack.heightAnchor constraintEqualToConstant:34].active = YES;
    [NSLayoutConstraint activateConstraints:@[
        [tabs.leadingAnchor constraintEqualToAnchor:self.tabTrack.leadingAnchor constant:2],
        [tabs.trailingAnchor constraintEqualToAnchor:self.tabTrack.trailingAnchor constant:-2],
        [tabs.topAnchor constraintEqualToAnchor:self.tabTrack.topAnchor constant:2],
        [tabs.bottomAnchor constraintEqualToAnchor:self.tabTrack.bottomAnchor constant:-2],
    ]];

    self.kicker = [self label:@"正常休眠" size:16 weight:NSFontWeightSemibold muted:NO];
    self.detail = [self wrapping:@"屏幕和系统都按系统设置 · 接通电源" size:13];
    self.presetRow = [self chipRow:@[
        [self gridChip:@"30 分钟" action:@selector(startPreset:) tag:30],
        [self gridChip:@"1 小时" action:@selector(startPreset:) tag:60],
        [self gridChip:@"2 小时" action:@selector(startPreset:) tag:120],
        [self gridChip:@"4 小时" action:@selector(startPreset:) tag:240],
    ]];
    self.customButton = [self gridChip:@"自定义时长" action:@selector(toggleCustom:) tag:0];
    self.clockButton = [self gridChip:@"直到某个钟点" action:@selector(toggleClock:) tag:0];
    self.modeRow = [self chipRow:@[
        self.customButton,
        self.clockButton,
        [self gridChip:@"直到我关掉" action:@selector(startForever:) tag:0],
    ]];
    self.foreverHint = [self wrapping:@"直到我关掉时，电量到 20% 仍会结束。" size:12];

    self.hoursField = [self numberField:0 max:23 digits:1];
    self.minutesField = [self numberField:45 max:59 digits:1];
    self.customHelp = [self wrapping:@"最短 1 分钟。" size:12];
    self.customStart = [self primary:@"开始" action:@selector(startCustom:)];
    NSView *customSpacer = [NSView new];
    [customSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.customForm = [self formWithFields:@[
        self.hoursField, [self label:@"小时" size:13 weight:NSFontWeightRegular muted:YES],
        self.minutesField, [self label:@"分钟" size:13 weight:NSFontWeightRegular muted:YES],
        customSpacer, self.customStart,
    ] help:self.customHelp];

    self.clockHourField = [self numberField:7 max:23 digits:2];
    self.clockMinuteField = [self numberField:30 max:59 digits:2];
    self.clockHelp = [self wrapping:@"" size:12];
    self.clockStart = [self primary:@"开始" action:@selector(startClock:)];
    NSView *clockSpacer = [NSView new];
    [clockSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    NSTextField *colon = [self label:@":" size:15 weight:NSFontWeightSemibold muted:NO];
    self.clockForm = [self formWithFields:@[
        self.clockHourField, colon, self.clockMinuteField, clockSpacer, self.clockStart,
    ] help:self.clockHelp];

    self.starters = [NSStackView stackViewWithViews:@[self.presetRow, self.modeRow, self.foreverHint, self.customForm, self.clockForm]];
    self.starters.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.starters.alignment = NSLayoutAttributeLeading;
    self.starters.spacing = 8;
    self.starters.detachesHiddenViews = YES;
    [self.starters setCustomSpacing:6 afterView:self.presetRow];
    [self.starters setCustomSpacing:12 afterView:self.foreverHint];

    self.screenButton = [self gridChip:@"屏幕保持常亮" action:@selector(toggleScreen:) tag:0];
    self.stopButton = [self primary:@"结束保持" action:@selector(stopSession:)];
    [self.stopButton setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self.stopButton setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.runningBox = [self horizontal:@[self.screenButton, self.stopButton] spacing:8];
    self.runningBox.distribution = NSStackViewDistributionFillEqually;

    NSStackView *sessionInner = [NSStackView stackViewWithViews:@[self.kicker, self.detail, self.starters, self.runningBox]];
    sessionInner.orientation = NSUserInterfaceLayoutOrientationVertical;
    sessionInner.alignment = NSLayoutAttributeLeading;
    sessionInner.spacing = 8;
    sessionInner.detachesHiddenViews = YES;
    [sessionInner setCustomSpacing:2 afterView:self.kicker];
    [sessionInner setCustomSpacing:16 afterView:self.detail];
    self.sessionCard = [self cardWrapping:sessionInner];

    self.floorSlider = [NSSlider sliderWithValue:20 minValue:10 maxValue:50 target:self action:@selector(floorChanged:)];
    self.floorSlider.continuous = YES;
    self.floorSlider.translatesAutoresizingMaskIntoConstraints = NO;
    [self.floorSlider setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.floorValue = [self label:@"20%" size:13 weight:NSFontWeightSemibold muted:NO];
    self.floorValue.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightSemibold];
    self.floorValue.alignment = NSTextAlignmentRight;
    [self.floorValue.widthAnchor constraintGreaterThanOrEqualToConstant:40].active = YES;
    NSTextField *floorTitle = [self label:@"电量下限" size:13 weight:NSFontWeightSemibold muted:NO];
    NSTextField *floorDesc = [self wrapping:@"低于这个电量就结束会话，回到正常休眠。「直到我关掉」也一样。" size:12];
    NSStackView *floorRow = [self horizontal:@[self.floorSlider, self.floorValue] spacing:10];

    self.loginSwitch = [NSSwitch new];
    self.loginSwitch.target = self;
    self.loginSwitch.action = @selector(loginChanged:);
    self.loginDesc = [self wrapping:@"启动后只留在菜单栏，不会自己开始会话。" size:12];
    NSTextField *loginTitle = [self label:@"登录时启动" size:13 weight:NSFontWeightSemibold muted:NO];

    self.keycap = [self label:@"" size:12 weight:NSFontWeightMedium muted:NO];
    self.keycap.alignment = NSTextAlignmentCenter;
    self.keycap.wantsLayer = YES;
    self.keycap.translatesAutoresizingMaskIntoConstraints = NO;
    [self.keycap.heightAnchor constraintEqualToConstant:28].active = YES;
    self.keycapWidth = [self.keycap.widthAnchor constraintEqualToConstant:44];
    self.keycapWidth.active = YES;
    self.recordButton = [self minor:@"录制" wide:@"正在录制" action:@selector(recordShortcut:)];
    self.clearButton = [self minor:@"清除" wide:nil action:@selector(clearShortcutAction:)];
    self.keyDesc = [self wrapping:@"默认不设置，避免占用已有的组合键。" size:12];
    NSTextField *keyTitle = [self label:@"快捷键" size:13 weight:NSFontWeightSemibold muted:NO];
    NSStackView *keys = [self horizontal:@[self.keycap, self.recordButton, self.clearButton] spacing:6];
    keys.detachesHiddenViews = YES;

    self.noteSwitch = [NSSwitch new];
    self.noteSwitch.target = self;
    self.noteSwitch.action = @selector(notesChanged:);
    NSTextField *noteTitle = [self label:@"通知" size:13 weight:NSFontWeightSemibold muted:NO];
    NSTextField *noteDesc = [self wrapping:@"只在时间到，或因电量、合盖结束时出现。关掉也不影响菜单栏里的状态。" size:12];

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
    [settingsInner setCustomSpacing:6 afterView:floorTitle];
    [settingsInner setCustomSpacing:16 afterView:floorDesc];
    [settingsInner setCustomSpacing:6 afterView:loginTop];
    [settingsInner setCustomSpacing:16 afterView:self.loginDesc];
    [settingsInner setCustomSpacing:6 afterView:keyTop];
    [settingsInner setCustomSpacing:16 afterView:self.keyDesc];
    [settingsInner setCustomSpacing:6 afterView:noteTop];
    self.settingsCard = [self cardWrapping:settingsInner];

    self.footerLine = [NSView new];
    self.footerLine.wantsLayer = YES;
    self.footerLine.translatesAutoresizingMaskIntoConstraints = NO;
    [self.footerLine.heightAnchor constraintEqualToConstant:1].active = YES;

    self.quitButton = [NSButton buttonWithTitle:@"退出" target:self action:@selector(quit:)];
    self.quitButton.bordered = NO;
    self.quitButton.wantsLayer = YES;
    self.quitButton.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    self.quitButton.alignment = NSTextAlignmentCenter;
    self.quitButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.quitButton.heightAnchor constraintEqualToConstant:36].active = YES;
    [(NSButtonCell *)self.quitButton.cell setHighlightsBy:NSContentsCellMask];

    self.outer = [NSStackView stackViewWithViews:@[self.tabTrack, self.sessionCard, self.settingsCard]];
    self.outer.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.outer.alignment = NSLayoutAttributeLeading;
    self.outer.spacing = 10;
    self.outer.detachesHiddenViews = YES;
    self.outer.translatesAutoresizingMaskIntoConstraints = NO;

    NSView *body = [NSView new];
    body.translatesAutoresizingMaskIntoConstraints = NO;
    [body addSubview:self.outer];
    [NSLayoutConstraint activateConstraints:@[
        [self.outer.leadingAnchor constraintEqualToAnchor:body.leadingAnchor constant:kMargin],
        [self.outer.trailingAnchor constraintEqualToAnchor:body.trailingAnchor constant:-kMargin],
        [self.outer.topAnchor constraintEqualToAnchor:body.topAnchor constant:kMargin],
        [self.outer.bottomAnchor constraintEqualToAnchor:body.bottomAnchor constant:-kMargin],
        [self.outer.widthAnchor constraintEqualToConstant:kStackWidth],
    ]];

    self.column = [NSStackView stackViewWithViews:@[body, self.footerLine, self.quitButton]];
    self.column.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.column.alignment = NSLayoutAttributeLeading;
    self.column.spacing = 0;
    self.column.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.column];
    [NSLayoutConstraint activateConstraints:@[
        [self.column.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.column.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.column.widthAnchor constraintEqualToConstant:kPanelWidth],
    ]];
    for (NSView *view in @[body, self.footerLine, self.quitButton]) {
        [view.widthAnchor constraintEqualToConstant:kPanelWidth].active = YES;
    }
    for (NSView *view in @[self.tabTrack, self.sessionCard, self.settingsCard]) {
        [view.widthAnchor constraintEqualToAnchor:self.outer.widthAnchor].active = YES;
    }
    for (NSView *view in @[self.starters, self.runningBox, self.customForm, self.clockForm, self.presetRow, self.modeRow, floorRow, loginTop, keyTop, noteTop]) {
        [view.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;
    }
    for (NSView *line in self.hairlines) {
        [line.widthAnchor constraintEqualToConstant:kContentWidth].active = YES;
    }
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
        NSFont *font = self.keycap.font ?: [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
        NSSize text = [self.keycap.stringValue sizeWithAttributes:@{NSFontAttributeName: font}];
        self.keycapWidth.constant = MAX(44, ceil(text.width) + 16);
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
    CGFloat height = self.column.fittingSize.height;
    if (height < 160) height = 160;
    if (height > 760) height = 760;
    NSSize size = NSMakeSize(kPanelWidth, height);
    if (fabs(self.preferredContentSize.width - size.width) > 0.5 || fabs(self.preferredContentSize.height - size.height) > 1) {
        self.preferredContentSize = size;
    }
}

- (void)applyChrome {
    [self.view.effectiveAppearance performAsCurrentDrawingAppearance:^{
        self.view.layer.backgroundColor = KAPanelColor().CGColor;
        self.tabTrack.layer.cornerRadius = 9;
        self.tabTrack.layer.masksToBounds = YES;
        self.tabTrack.layer.backgroundColor = KATrackColor().CGColor;
        self.footerLine.layer.backgroundColor = KAStrokeColor().CGColor;
        for (NSView *card in self.cards) {
            card.layer.cornerRadius = 12;
            card.layer.masksToBounds = YES;
            card.layer.backgroundColor = KACardColor().CGColor;
            card.layer.borderWidth = 1;
            card.layer.borderColor = KAStrokeColor().CGColor;
        }
        for (NSView *line in self.hairlines) {
            line.layer.backgroundColor = KAStrokeColor().CGColor;
        }
        for (NSTextField *label in self.inkLabels) {
            if (label == self.kicker) continue;
            label.textColor = KAInkColor();
        }
        for (NSTextField *label in self.mutedLabels) label.textColor = KAMutedColor();
        [self styleKicker];
        for (NSTextField *field in @[self.hoursField, self.minutesField, self.clockHourField, self.clockMinuteField]) {
            [self styleField:field];
        }
        self.keycap.layer.cornerRadius = 8;
        self.keycap.layer.borderWidth = 1;
        self.keycap.layer.borderColor = KAStrokeColor().CGColor;
        self.keycap.layer.backgroundColor = KAChipColor().CGColor;
        self.keycap.textColor = KAInkColor();
        [self styleTab:self.sessionTab selected:!self.showingSettings];
        [self styleTab:self.settingsTab selected:self.showingSettings];
        for (NSButton *chip in self.chips) {
            BOOL selected = (chip == self.customButton && self.showsCustom) ||
                            (chip == self.clockButton && self.showsClock) ||
                            (chip == self.screenButton && self.model.session.screenOn);
            [self styleChip:chip selected:selected];
        }
        for (NSButton *button in @[self.customStart, self.clockStart, self.stopButton]) {
            button.layer.cornerRadius = 8;
            button.layer.backgroundColor = KAAccentColor().CGColor;
            button.contentTintColor = NSColor.whiteColor;
            button.alphaValue = button.enabled ? 1 : 0.38;
        }
        for (NSButton *button in self.minorButtons) {
            BOOL recording = button == self.recordButton && self.model.recording;
            button.layer.cornerRadius = 8;
            button.layer.borderWidth = 1;
            button.layer.backgroundColor = recording ? KAAccentColor().CGColor : KAChipColor().CGColor;
            button.layer.borderColor = recording ? KAAccentColor().CGColor : KAStrokeColor().CGColor;
            button.contentTintColor = recording ? NSColor.whiteColor : KAInkColor();
        }
        self.quitButton.layer.backgroundColor = NSColor.clearColor.CGColor;
        self.quitButton.layer.cornerRadius = 0;
        self.quitButton.contentTintColor = KAQuitColor();
    }];
}

- (void)styleKicker {
    NSString *text = self.kicker.stringValue ?: @"";
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.lineBreakMode = NSLineBreakByTruncatingTail;
    self.kicker.attributedStringValue = [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:16 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: KAInkColor(),
        NSKernAttributeName: @(-0.25),
        NSParagraphStyleAttributeName: style,
    }];
}

- (void)styleField:(NSTextField *)field {
    BOOL focused = field.currentEditor != nil;
    NSColor *fill = KAChipColor();
    field.backgroundColor = fill;
    field.layer.backgroundColor = fill.CGColor;
    field.layer.cornerRadius = 8;
    field.layer.borderWidth = focused ? 1.5 : 1;
    field.layer.borderColor = (focused ? KAAccentColor() : KAStrokeColor()).CGColor;
    field.textColor = KAInkColor();
}

- (void)styleTab:(NSButton *)button selected:(BOOL)selected {
    button.font = [NSFont systemFontOfSize:13 weight:selected ? NSFontWeightSemibold : NSFontWeightMedium];
    button.layer.cornerRadius = 7;
    button.layer.masksToBounds = NO;
    if (selected) {
        button.layer.backgroundColor = KASelectedTabColor().CGColor;
        button.contentTintColor = KAInkColor();
        button.layer.shadowOpacity = 0.08;
        button.layer.shadowRadius = 1.5;
        button.layer.shadowOffset = CGSizeMake(0, 1);
        button.layer.shadowColor = NSColor.blackColor.CGColor;
    } else {
        button.layer.backgroundColor = NSColor.clearColor.CGColor;
        button.contentTintColor = KAMutedColor();
        button.layer.shadowOpacity = 0;
    }
}

- (void)styleChip:(NSButton *)button selected:(BOOL)selected {
    button.layer.cornerRadius = 8;
    button.layer.borderWidth = 1;
    if (selected) {
        button.layer.backgroundColor = KAAccentSoft().CGColor;
        button.layer.borderColor = KAAccentLine().CGColor;
        button.contentTintColor = KAAccentColor();
    } else {
        button.layer.backgroundColor = KAChipColor().CGColor;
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

- (void)controlTextDidBeginEditing:(NSNotification *)notification {
    NSTextField *field = notification.object;
    [self styleField:field];
    field.layer.borderWidth = 1.5;
    field.layer.borderColor = KAAccentColor().CGColor;
}

- (void)controlTextDidChange:(NSNotification *)notification {
    (void)notification;
    [self updateFormHelp];
    if (!self.customStart.enabled) self.customStart.alphaValue = 0.38;
    else self.customStart.alphaValue = 1;
}

- (void)controlTextDidEndEditing:(NSNotification *)notification {
    NSTextField *field = notification.object;
    BOOL hourField = field == self.hoursField || field == self.clockHourField;
    field.integerValue = [KASessionLogic clamp:field.integerValue min:0 max:(hourField ? 23 : 59)];
    [self styleField:field];
    [self updateFormHelp];
}

@end
