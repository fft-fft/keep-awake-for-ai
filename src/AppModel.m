#import "AppModel.h"
#import "HotKey.h"
#import "KAAnalytics.h"
#import "KACopy.h"
#import "LoginItem.h"
#import "Notifier.h"
#import "PowerMonitor.h"
#import "SleepAssertion.h"
#import <AppKit/AppKit.h>

static NSString *const KAFloorKey = @"batteryFloor";
static NSString *const KALoginKey = @"launchAtLogin";
static NSString *const KANotesKey = @"notificationsEnabled";
static NSString *const KAHotKeyCodeKey = @"hotkeyKeyCode";
static NSString *const KAHotKeyModsKey = @"hotkeyModifiers";
static NSString *const KAHotKeyDisplayKey = @"hotkeyDisplay";
static NSString *const KAPendingFailureKey = @"pendingFailureMessage";
static NSString *const KAPendingFailureKindKey = @"pendingFailureKind";
static NSString *const KAPendingFailureFloorKey = @"pendingFailureFloor";

typedef NS_ENUM(NSInteger, KAEndReason) {
    KAEndUser = 0,
    KAEndTime,
    KAEndBattery,
    KAEndLid,
    KAEndSystemSleep,
};

@implementation KASession
@end

@interface KAAppModel ()
@property (nonatomic, readwrite) KASession *session;
@property (nonatomic, readwrite, copy) NSString *failureMessage;
@property (nonatomic, readwrite) BOOL onBattery;
@property (nonatomic, readwrite) NSInteger floor;
@property (nonatomic, readwrite) BOOL launchAtLogin;
@property (nonatomic, readwrite) BOOL notificationsEnabled;
@property (nonatomic, readwrite) BOOL recording;
@property (nonatomic, readwrite) NSInteger shortcutKeyCode;
@property (nonatomic, readwrite) NSUInteger shortcutModifiers;
@property (nonatomic, readwrite, copy) NSString *shortcutDisplay;
@property (nonatomic, readwrite, copy) NSString *shortcutHint;
@property (nonatomic, readwrite, copy) NSString *loginDetail;
@property (nonatomic, copy) NSNumber *percent;
@property (nonatomic, copy) NSString *failureKind;
@property (nonatomic) NSInteger failureFloor;
@property (nonatomic) NSUserDefaults *defaults;
@property (nonatomic) KASleepAssertion *assertions;
@property (nonatomic) KAPowerMonitor *powerMonitor;
@property (nonatomic) KAHotKey *hotKey;
@property (nonatomic) KANotifier *notifier;
@property (nonatomic) NSTimer *displayTimer;
@property (nonatomic) NSTimer *deadlineTimer;
@property (nonatomic) id keyMonitor;
@property (nonatomic) BOOL openPanelOnWake;
@property (nonatomic) BOOL presentPendingOnLaunch;
@property (nonatomic) NSDate *now;
@end

@implementation KAAppModel

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    _assertions = [KASleepAssertion new];
    _powerMonitor = [KAPowerMonitor new];
    _hotKey = [KAHotKey new];
    _notifier = [KANotifier new];
    _shortcutKeyCode = -1;
    _shortcutDisplay = @"";
    __weak KAAppModel *weakSelf = self;
    _hotKey.onPress = ^{
        [weakSelf hotKeyPressed];
    };
    [KACopy loadPreference];
    [self loadSettings];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(languageDidChange:)
                                                 name:KALanguageDidChangeNotification
                                               object:nil];
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (NSString *)messageForFailureKind:(NSString *)kind floor:(NSInteger)floor {
    if ([kind isEqualToString:@"battery"]) return [KASessionLogic batteryMessageForFloor:floor];
    if ([kind isEqualToString:@"lid"]) return [KASessionLogic lidMessage];
    if ([kind isEqualToString:@"sleep"]) return [KASessionLogic systemSleepMessage];
    if ([kind isEqualToString:@"assertion"]) return [KASessionLogic assertionFailedMessage];
    return nil;
}

- (void)languageDidChange:(NSNotification *)notification {
    (void)notification;
    if (self.failureKind.length > 0) {
        self.failureMessage = [self messageForFailureKind:self.failureKind floor:self.failureFloor];
    }
    // shortcutHint stores a localization key so it can follow a language switch.
    self.loginDetail = [KALoginItem syncWithPreference:self.launchAtLogin];
    if (self.session && self.session.kind == KASessionKindClock) {
        NSCalendar *calendar = [NSCalendar currentCalendar];
        NSDateComponents *parts = [calendar components:NSCalendarUnitHour | NSCalendarUnitMinute fromDate:self.session.deadline];
        KAClockTarget *target = [KASessionLogic clockTargetHour:parts.hour minute:parts.minute now:[NSDate date] calendar:calendar];
        self.session.clockLabel = target.label;
        self.session.clockShort = target.shortLabel;
    }
    [self publish];
}

- (void)loadSettings {
    self.defaults = [NSUserDefaults standardUserDefaults];
    [self.defaults registerDefaults:@{
        KAFloorKey: @20,
        KALoginKey: @NO,
        KANotesKey: @YES,
    }];
    self.floor = [KASessionLogic clampFloor:[self.defaults integerForKey:KAFloorKey]];
    self.launchAtLogin = [self.defaults boolForKey:KALoginKey];
    self.notificationsEnabled = [self.defaults boolForKey:KANotesKey];
    if ([self.defaults objectForKey:KAHotKeyCodeKey]) {
        self.shortcutKeyCode = [self.defaults integerForKey:KAHotKeyCodeKey];
        self.shortcutModifiers = (NSUInteger)[self.defaults integerForKey:KAHotKeyModsKey];
        self.shortcutDisplay = [self.defaults stringForKey:KAHotKeyDisplayKey] ?: @"";
    }
    self.now = [NSDate date];
}

- (void)start {
    NSString *pendingKind = [self.defaults stringForKey:KAPendingFailureKindKey];
    NSString *pending = [self.defaults stringForKey:KAPendingFailureKey];
    if (pendingKind.length > 0) {
        NSInteger floor = [self.defaults integerForKey:KAPendingFailureFloorKey];
        self.failureKind = pendingKind;
        self.failureFloor = floor > 0 ? floor : self.floor;
        self.failureMessage = [self messageForFailureKind:pendingKind floor:self.failureFloor] ?: pending;
        [self clearPendingFailure];
        self.presentPendingOnLaunch = YES;
    } else if (pending.length > 0) {
        self.failureMessage = pending;
        [self clearPendingFailure];
        self.presentPendingOnLaunch = YES;
    }
    self.loginDetail = [KALoginItem syncWithPreference:self.launchAtLogin];
    [self.powerMonitor start];
    __weak KAAppModel *weakSelf = self;
    self.powerMonitor.onChange = ^(KAPowerSnapshot *snapshot) {
        [weakSelf ingestPower:snapshot allowEnd:YES];
    };
    [self restoreHotKey];
    [self installKeyMonitor];
    [self observeSleep];
    [self ingestPower:[self.powerMonitor current] allowEnd:NO];
    if (self.presentPendingOnLaunch && self.failureMessage.length > 0) {
        [self.notifier postMessage:self.failureMessage enabled:self.notificationsEnabled];
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf.ui openPanel];
        });
    }
}

- (void)restoreHotKey {
    if (self.shortcutKeyCode < 0) return;
    BOOL ok = [self.hotKey registerKeyCode:(UInt32)self.shortcutKeyCode modifiers:(UInt32)self.shortcutModifiers];
    if (!ok) self.shortcutHint = @"settings.shortcutFailed";
}

- (void)installKeyMonitor {
    __weak KAAppModel *weakSelf = self;
    self.keyMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *event) {
        KAAppModel *model = weakSelf;
        if (!model) return event;
        return [model handleKey:event];
    }];
}

- (void)observeSleep {
    NSNotificationCenter *center = [NSWorkspace sharedWorkspace].notificationCenter;
    [center addObserver:self selector:@selector(systemWillSleep) name:NSWorkspaceWillSleepNotification object:nil];
    [center addObserver:self selector:@selector(systemDidWake) name:NSWorkspaceDidWakeNotification object:nil];
}

- (void)shutdown {
    [self invalidateTimers];
    self.session = nil;
    [self.assertions releaseAll];
    [self.hotKey unregister];
    if (self.keyMonitor) {
        [NSEvent removeMonitor:self.keyMonitor];
        self.keyMonitor = nil;
    }
}

- (KAStatusText *)currentStatus {
    KADisplayInput *input = [KADisplayInput new];
    input.kind = self.session ? self.session.kind : KASessionKindNone;
    input.deadline = self.session.deadline;
    input.clockLabel = self.session.clockLabel;
    input.clockShort = self.session.clockShort;
    input.screenOn = self.session.screenOn;
    input.failureMessage = self.failureMessage;
    input.onBattery = self.onBattery;
    input.floor = self.floor;
    input.now = self.now ?: [NSDate date];
    return [KASessionLogic statusForInput:input];
}

- (void)publish {
    self.now = [NSDate date];
    [self.ui modelDidChange];
}

- (void)invalidateTimers {
    [self.displayTimer invalidate];
    self.displayTimer = nil;
    [self.deadlineTimer invalidate];
    self.deadlineTimer = nil;
}

- (void)scheduleTimersForSession:(KASession *)session {
    [self invalidateTimers];
    __weak KAAppModel *weakSelf = self;
    self.displayTimer = [NSTimer timerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) {
        (void)timer;
        [weakSelf tick];
    }];
    [[NSRunLoop mainRunLoop] addTimer:self.displayTimer forMode:NSRunLoopCommonModes];
    if (session.kind != KASessionKindForever && session.deadline) {
        self.deadlineTimer = [[NSTimer alloc] initWithFireDate:session.deadline interval:0 repeats:NO block:^(NSTimer *timer) {
            (void)timer;
            [weakSelf tick];
        }];
        [[NSRunLoop mainRunLoop] addTimer:self.deadlineTimer forMode:NSRunLoopCommonModes];
    }
}

- (void)startDurationMinutes:(NSInteger)minutes {
    if (minutes < 1) return;
    KASession *session = [KASession new];
    session.kind = KASessionKindDuration;
    session.deadline = [NSDate dateWithTimeIntervalSinceNow:minutes * 60.0];
    session.screenOn = NO;
    [self startSession:session];
}

- (void)startClockHour:(NSInteger)hour minute:(NSInteger)minute {
    KAClockTarget *target = [KASessionLogic clockTargetHour:hour minute:minute now:[NSDate date] calendar:[NSCalendar currentCalendar]];
    KASession *session = [KASession new];
    session.kind = KASessionKindClock;
    session.deadline = target.date;
    session.clockLabel = target.label;
    session.clockShort = target.shortLabel;
    session.screenOn = NO;
    [self startSession:session];
}

- (void)startForever {
    KASession *session = [KASession new];
    session.kind = KASessionKindForever;
    session.screenOn = NO;
    [self startSession:session];
}

- (void)startSession:(KASession *)session {
    [self invalidateTimers];
    if (self.session) {
        [self.assertions releaseAll];
        self.session = nil;
    }
    KAPowerSnapshot *power = [self.powerMonitor current];
    self.onBattery = power.onBattery;
    self.percent = power.percent;
    if ([KASessionLogic shouldEndForBatteryOnBattery:power.onBattery percent:power.percent floor:self.floor]) {
        self.failureKind = @"battery";
        self.failureFloor = self.floor;
        self.failureMessage = [KASessionLogic batteryMessageForFloor:self.floor];
        [self.notifier postMessage:self.failureMessage enabled:self.notificationsEnabled];
        [self publish];
        return;
    }
    if (![self.assertions setSystemAsleepPrevented:YES]) {
        self.failureKind = @"assertion";
        self.failureMessage = [KASessionLogic assertionFailedMessage];
        [self publish];
        return;
    }
    if (self.notificationsEnabled) [self.notifier prepare];
    self.failureMessage = nil;
    self.failureKind = nil;
    self.session = session;
    [self scheduleTimersForSession:session];
    NSString *kind = @"duration";
    if (session.kind == KASessionKindClock) kind = @"clock";
    else if (session.kind == KASessionKindForever) kind = @"forever";
    [KAAnalytics captureSessionStarted:kind];
    [self publish];
}

- (void)setScreenOn:(BOOL)on {
    if (!self.session) return;
    if (on) {
        if (![self.assertions setDisplayAsleepPrevented:YES]) return;
    } else {
        [self.assertions setDisplayAsleepPrevented:NO];
    }
    self.session.screenOn = on;
    [self publish];
}

- (void)endByUser {
    [self endWithReason:KAEndUser deferPresentation:NO];
}

- (void)tick {
    if (!self.session) return;
    self.now = [NSDate date];
    KAPowerSnapshot *snapshot = [self.powerMonitor current];
    if ([KASessionLogic shouldEndForBatteryOnBattery:snapshot.onBattery percent:snapshot.percent floor:self.floor]) {
        self.onBattery = snapshot.onBattery;
        self.percent = snapshot.percent;
        [self endWithReason:KAEndBattery deferPresentation:NO];
        return;
    }
    if (self.session.kind != KASessionKindForever && self.session.deadline &&
        [self.now compare:self.session.deadline] != NSOrderedAscending) {
        self.onBattery = snapshot.onBattery;
        self.percent = snapshot.percent;
        [self endWithReason:KAEndTime deferPresentation:NO];
        return;
    }
    [self ingestPower:snapshot allowEnd:NO];
}

- (void)ingestPower:(KAPowerSnapshot *)snapshot allowEnd:(BOOL)allowEnd {
    self.onBattery = snapshot.onBattery;
    self.percent = snapshot.percent;
    if (self.session) {
        if (allowEnd && [KASessionLogic shouldEndForBatteryOnBattery:snapshot.onBattery percent:snapshot.percent floor:self.floor]) {
            [self endWithReason:KAEndBattery deferPresentation:NO];
            return;
        }
    }
    [self publish];
}

- (void)systemWillSleep {
    if (!self.session) return;
    KAPowerSnapshot *snapshot = [self.powerMonitor current];
    self.onBattery = snapshot.onBattery;
    self.percent = snapshot.percent;
    if ([KASessionLogic shouldEndForBatteryOnBattery:snapshot.onBattery percent:snapshot.percent floor:self.floor]) {
        [self endWithReason:KAEndBattery deferPresentation:YES];
    } else if (snapshot.clamshellClosed) {
        [self endWithReason:KAEndLid deferPresentation:YES];
    } else {
        [self endWithReason:KAEndSystemSleep deferPresentation:YES];
    }
}

- (void)systemDidWake {
    [self clearPendingFailure];
    if (self.openPanelOnWake) {
        self.openPanelOnWake = NO;
        [self.ui openPanel];
    }
    [self publish];
}

- (void)clearPendingFailure {
    [self.defaults removeObjectForKey:KAPendingFailureKey];
    [self.defaults removeObjectForKey:KAPendingFailureKindKey];
    [self.defaults removeObjectForKey:KAPendingFailureFloorKey];
}

- (void)endWithReason:(KAEndReason)reason deferPresentation:(BOOL)defer {
    if (!self.session) return;
    [self invalidateTimers];
    self.session = nil;
    [self.assertions releaseAll];

    NSString *message = nil;
    BOOL notify = NO;
    BOOL open = NO;
    BOOL close = NO;
    switch (reason) {
        case KAEndUser:
            self.failureMessage = nil;
            self.failureKind = nil;
            break;
        case KAEndTime:
            self.failureMessage = nil;
            self.failureKind = nil;
            message = [KASessionLogic timeMessage];
            notify = YES;
            close = YES;
            break;
        case KAEndBattery:
            self.failureKind = @"battery";
            self.failureFloor = self.floor;
            message = [KASessionLogic batteryMessageForFloor:self.floor];
            self.failureMessage = message;
            notify = YES;
            open = YES;
            break;
        case KAEndLid:
            self.failureKind = @"lid";
            message = [KASessionLogic lidMessage];
            self.failureMessage = message;
            notify = YES;
            open = YES;
            break;
        case KAEndSystemSleep:
            self.failureKind = @"sleep";
            message = [KASessionLogic systemSleepMessage];
            self.failureMessage = message;
            notify = YES;
            open = YES;
            break;
    }
    BOOL persist = reason == KAEndLid || reason == KAEndSystemSleep || (defer && reason == KAEndBattery);
    if (persist && message.length > 0) {
        [self.defaults setObject:message forKey:KAPendingFailureKey];
        [self.defaults setObject:self.failureKind forKey:KAPendingFailureKindKey];
        [self.defaults setInteger:self.failureFloor forKey:KAPendingFailureFloorKey];
        [self.defaults synchronize];
    }
    if (notify && message.length > 0) {
        [self.notifier postMessage:message enabled:self.notificationsEnabled];
    }
    if (defer && open) {
        self.openPanelOnWake = YES;
    } else if (open) {
        [self.ui openPanel];
    } else if (close) {
        [self.ui closePanel];
    }
    [self publish];
}

- (void)setFloorPercent:(NSInteger)floor {
    NSInteger clamped = [KASessionLogic clampFloor:floor];
    if (clamped == self.floor) return;
    self.floor = clamped;
    [self.defaults setInteger:clamped forKey:KAFloorKey];
    if (self.session) {
        [self tick];
    } else {
        [self publish];
    }
}

- (void)setLaunchAtLoginEnabled:(BOOL)enabled {
    self.launchAtLogin = enabled;
    [self.defaults setBool:enabled forKey:KALoginKey];
    self.loginDetail = [KALoginItem applyEnabled:enabled];
    [self publish];
}

- (void)updateNotificationsEnabled:(BOOL)enabled {
    self.notificationsEnabled = enabled;
    [self.defaults setBool:enabled forKey:KANotesKey];
    if (enabled) [self.notifier prepare];
    [self publish];
}

- (void)beginRecording {
    self.recording = YES;
    self.shortcutHint = nil;
    [self.hotKey unregister];
    [self publish];
    [self.ui beginShortcutCapture];
}

- (void)cancelRecording {
    if (!self.recording) return;
    self.recording = NO;
    self.shortcutHint = nil;
    [self restoreHotKey];
    [self publish];
}

- (void)clearShortcut {
    self.recording = NO;
    self.shortcutHint = nil;
    self.shortcutKeyCode = -1;
    self.shortcutModifiers = 0;
    self.shortcutDisplay = @"";
    [self.hotKey unregister];
    [self.defaults removeObjectForKey:KAHotKeyCodeKey];
    [self.defaults removeObjectForKey:KAHotKeyModsKey];
    [self.defaults removeObjectForKey:KAHotKeyDisplayKey];
    [self publish];
}

- (void)panelDidClose {
    if (self.recording) [self cancelRecording];
}

- (void)hotKeyPressed {
    if ([self.ui isPanelOpen]) return;
    [self.ui openPanel];
}

- (NSEvent *)handleKey:(NSEvent *)event {
    if (self.recording) {
        if (event.keyCode == 53) {
            [self cancelRecording];
            return nil;
        }
        if ([KAHotKey isModifierOnly:event] || event.isARepeat) return nil;
        [self takeShortcutEvent:event];
        return nil;
    }
    if (event.keyCode == 53 && [self.ui isPanelOpen]) {
        [self.ui closePanel];
        return nil;
    }
    return event;
}

- (void)takeShortcutEvent:(NSEvent *)event {
    if (![KAHotKey eventHasCommandOptionOrControl:event]) {
        self.shortcutHint = @"settings.shortcutNeedMod";
        [self publish];
        return;
    }
    self.recording = NO;
    self.shortcutKeyCode = event.keyCode;
    self.shortcutModifiers = [KAHotKey carbonModifiersForEvent:event];
    self.shortcutDisplay = [KAHotKey displayStringForEvent:event];
    self.shortcutHint = nil;
    [self.defaults setInteger:self.shortcutKeyCode forKey:KAHotKeyCodeKey];
    [self.defaults setInteger:(NSInteger)self.shortcutModifiers forKey:KAHotKeyModsKey];
    [self.defaults setObject:self.shortcutDisplay forKey:KAHotKeyDisplayKey];
    BOOL ok = [self.hotKey registerKeyCode:(UInt32)self.shortcutKeyCode modifiers:(UInt32)self.shortcutModifiers];
    if (!ok) self.shortcutHint = @"settings.shortcutFailed";
    [self publish];
}

@end
