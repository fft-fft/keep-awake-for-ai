#import "KACopy.h"

NSNotificationName const KALanguageDidChangeNotification = @"KALanguageDidChangeNotification";

static NSString *const KALanguageKey = @"language";
static KALanguage gLanguage = KALanguageZhHans;
static BOOL gLoaded = NO;

static NSDictionary<NSString *, NSString *> *KAZhTable(void) {
    static NSDictionary<NSString *, NSString *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @{
            @"tab.session": @"会话",
            @"tab.settings": @"设置",
            @"tab.about": @"关于",
            @"status.idle": @"正常休眠",
            @"status.active": @"保持清醒",
            @"status.failed": @"未能保持",
            @"status.idleDetail": @"屏幕和系统都按系统设置 · %@",
            @"status.remainDetail": @"剩余 %@ · %@ · %@",
            @"status.foreverDetail": @"直到我关掉 · 电量降到 %ld%% 结束 · %@ · %@",
            @"status.clockDetail": @"直到%@ · %@ · %@",
            @"status.clockBar": @"至%@",
            @"remain.under.bar": @"不到1分",
            @"remain.under.menu": @"不到 1 分钟",
            @"remain.minutes.menu": @"%ld 分钟",
            @"remain.minutes.bar": @"%ld分",
            @"remain.hours.menu": @"%ld 小时",
            @"remain.hours.bar": @"%ld小时",
            @"remain.mixed.menu": @"%ld 小时 %ld 分",
            @"remain.mixed.bar": @"%ld时%ld分",
            @"clock.today": @"今天",
            @"clock.tomorrow": @"明天",
            @"help.custom.min": @"最短 1 分钟。",
            @"help.custom.span": @"开始后保持 %@。屏幕默认可灭。",
            @"help.clock": @"%@ 结束。屏幕默认可灭。",
            @"span.hours.one": @"%ld 小时",
            @"span.hours.many": @"%ld 小时",
            @"span.minutes.one": @"%ld 分钟",
            @"span.minutes.many": @"%ld 分钟",
            @"msg.battery": @"电量降到 %ld%%，已回到正常休眠。",
            @"msg.lid": @"合盖后系统进入了睡眠，本应用没有挡住它。",
            @"msg.sleep": @"系统进入了睡眠，本应用没有挡住它。",
            @"msg.time": @"时间到了，已回到正常休眠。",
            @"msg.assertion": @"没能开始保持清醒，系统没有允许阻止空闲睡眠。",
            @"power.battery": @"使用电池",
            @"power.ac": @"接通电源",
            @"screen.on": @"屏幕常亮",
            @"screen.off": @"屏幕可灭",
            @"preset.30": @"30 分钟",
            @"preset.1h": @"1 小时",
            @"preset.2h": @"2 小时",
            @"preset.4h": @"4 小时",
            @"session.custom": @"自定义时长",
            @"session.clock": @"直到某个钟点",
            @"session.forever": @"直到我关掉",
            @"session.foreverHint": @"直到我关掉时，电量到 %ld%% 仍会结束。",
            @"session.start": @"开始",
            @"session.stop": @"结束保持",
            @"session.screenOn": @"屏幕保持常亮",
            @"unit.hours": @"小时",
            @"unit.minutes": @"分钟",
            @"settings.language": @"语言",
            @"settings.zh": @"中文",
            @"settings.en": @"English",
            @"settings.floor": @"电量下限",
            @"settings.floorDesc": @"低于这个电量就结束会话，回到正常休眠。「直到我关掉」也一样。",
            @"settings.login": @"登录时启动",
            @"settings.loginDesc": @"启动后只留在菜单栏，不会自己开始会话。",
            @"settings.shortcut": @"快捷键",
            @"settings.record": @"录制",
            @"settings.recording": @"正在录制",
            @"settings.clear": @"清除",
            @"settings.shortcutDefault": @"默认不设置，避免占用已有的组合键。",
            @"settings.shortcutPress": @"请按下快捷键。Esc 取消。",
            @"settings.shortcutNeedMod": @"请配合 ⌘、⌥ 或 ⌃，避免占用普通按键。",
            @"settings.shortcutFailed": @"这个组合键没能注册，可能已被系统占用。",
            @"settings.shortcutOpen": @"面板打开时，这个快捷键不重复触发。",
            @"settings.notes": @"通知",
            @"settings.notesDesc": @"只在时间到，或因电量、合盖结束时出现。关掉也不影响菜单栏里的状态。",
            @"about.githubHeading": @"此项目的 GitHub 主页",
            @"about.openRepo": @"打开仓库",
            @"about.githubA11y": @"打开此项目的 GitHub 主页",
            @"about.followHeading": @"关注开发者 & 反馈问题",
            @"about.followNote": @"全平台账号：我叫方方土",
            @"about.author": @"我叫方方土",
            @"about.xA11y": @"打开 X 主页",
            @"about.douyin": @"抖音",
            @"about.douyinA11y": @"打开抖音主页",
            @"about.xhs": @"小红书",
            @"about.xhsA11y": @"打开小红书主页",
            @"quit": @"退出",
            @"login.needApproval": @"需要在系统设置的登录项里允许 Keep Awake。",
            @"login.enableFailed": @"没能打开登录时启动。",
            @"login.disableFailed": @"没能关闭登录时启动。",
        };
    });
    return table;
}

static NSDictionary<NSString *, NSString *> *KAEnTable(void) {
    static NSDictionary<NSString *, NSString *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @{
            @"tab.session": @"Session",
            @"tab.settings": @"Settings",
            @"tab.about": @"About",
            @"status.idle": @"Normal sleep",
            @"status.active": @"Keeping awake",
            @"status.failed": @"Could not keep awake",
            @"status.idleDetail": @"Display and system follow System Settings · %@",
            @"status.remainDetail": @"%@ left · %@ · %@",
            @"status.foreverDetail": @"Until I stop · ends at %ld%% battery · %@ · %@",
            @"status.clockDetail": @"Until %@ · %@ · %@",
            @"status.clockBar": @"to %@",
            @"remain.under.bar": @"<1m",
            @"remain.under.menu": @"less than 1 minute",
            @"remain.minutes.menu": @"%ld minutes",
            @"remain.minutes.bar": @"%ldm",
            @"remain.hours.menu": @"%ld hours",
            @"remain.hours.bar": @"%ldh",
            @"remain.mixed.menu": @"%ld hr %ld min",
            @"remain.mixed.bar": @"%ldh%ldm",
            @"clock.today": @"Today",
            @"clock.tomorrow": @"Tomorrow",
            @"help.custom.min": @"Minimum 1 minute.",
            @"help.custom.span": @"Keeps awake for %@ after start. Display can sleep by default.",
            @"help.clock": @"Ends at %@. Display can sleep by default.",
            @"span.hours.one": @"%ld hour",
            @"span.hours.many": @"%ld hours",
            @"span.minutes.one": @"%ld minute",
            @"span.minutes.many": @"%ld minutes",
            @"msg.battery": @"Battery reached %ld%%. Back to normal sleep.",
            @"msg.lid": @"The lid closed and the system went to sleep. This app did not prevent that.",
            @"msg.sleep": @"The system went to sleep. This app did not prevent that.",
            @"msg.time": @"Time is up. Back to normal sleep.",
            @"msg.assertion": @"Could not start keeping awake. The system did not allow blocking idle sleep.",
            @"power.battery": @"On battery",
            @"power.ac": @"Plugged in",
            @"screen.on": @"Display on",
            @"screen.off": @"Display can sleep",
            @"preset.30": @"30 min",
            @"preset.1h": @"1 hour",
            @"preset.2h": @"2 hours",
            @"preset.4h": @"4 hours",
            @"session.custom": @"Custom duration",
            @"session.clock": @"Until a clock time",
            @"session.forever": @"Until I stop",
            @"session.foreverHint": @"Until I stop still ends at %ld%% battery.",
            @"session.start": @"Start",
            @"session.stop": @"Stop",
            @"session.screenOn": @"Keep display on",
            @"unit.hours": @"hours",
            @"unit.minutes": @"min",
            @"settings.language": @"Language",
            @"settings.zh": @"中文",
            @"settings.en": @"English",
            @"settings.floor": @"Battery floor",
            @"settings.floorDesc": @"Ends the session below this level and returns to normal sleep. Until I stop does the same.",
            @"settings.login": @"Launch at login",
            @"settings.loginDesc": @"Stays in the menu bar after launch and does not start a session.",
            @"settings.shortcut": @"Shortcut",
            @"settings.record": @"Record",
            @"settings.recording": @"Recording",
            @"settings.clear": @"Clear",
            @"settings.shortcutDefault": @"Not set by default, so it does not take an existing shortcut.",
            @"settings.shortcutPress": @"Press a shortcut. Esc cancels.",
            @"settings.shortcutNeedMod": @"Use ⌘, ⌥, or ⌃ so ordinary keys stay free.",
            @"settings.shortcutFailed": @"That shortcut could not be registered. The system may already be using it.",
            @"settings.shortcutOpen": @"This shortcut does not fire again while the panel is open.",
            @"settings.notes": @"Notifications",
            @"settings.notesDesc": @"Shown only when time is up, or when the session ends for battery or lid close. Turning this off does not hide the menu bar status.",
            @"about.githubHeading": @"This project's GitHub page",
            @"about.openRepo": @"Open repository",
            @"about.githubA11y": @"Open this project's GitHub page",
            @"about.followHeading": @"Follow the developer & send feedback",
            @"about.followNote": @"Same name on every platform: 我叫方方土",
            @"about.author": @"我叫方方土",
            @"about.xA11y": @"Open the X profile",
            @"about.douyin": @"Douyin",
            @"about.douyinA11y": @"Open the Douyin profile",
            @"about.xhs": @"Xiaohongshu",
            @"about.xhsA11y": @"Open the Xiaohongshu profile",
            @"quit": @"Quit",
            @"login.needApproval": @"Allow Keep Awake in Login Items in System Settings.",
            @"login.enableFailed": @"Could not turn on launch at login.",
            @"login.disableFailed": @"Could not turn off launch at login.",
        };
    });
    return table;
}

static KALanguage KADetectSystemLanguage(void) {
    NSString *preferred = [NSLocale preferredLanguages].firstObject ?: @"";
    if ([preferred hasPrefix:@"zh"]) return KALanguageZhHans;
    return KALanguageEnglish;
}

@implementation KACopy

+ (void)loadPreference {
    if (gLoaded) return;
    gLoaded = YES;
    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:KALanguageKey];
    if ([saved isEqualToString:@"en"]) {
        gLanguage = KALanguageEnglish;
    } else if ([saved isEqualToString:@"zh-Hans"]) {
        gLanguage = KALanguageZhHans;
    } else {
        gLanguage = KADetectSystemLanguage();
    }
}

+ (KALanguage)language {
    [self loadPreference];
    return gLanguage;
}

+ (BOOL)isEnglish {
    return [self language] == KALanguageEnglish;
}

+ (void)setLanguage:(KALanguage)language persist:(BOOL)persist {
    [self loadPreference];
    if (language != KALanguageEnglish) language = KALanguageZhHans;
    BOOL changed = gLanguage != language;
    gLanguage = language;
    if (persist) {
        [[NSUserDefaults standardUserDefaults] setObject:(language == KALanguageEnglish ? @"en" : @"zh-Hans") forKey:KALanguageKey];
    }
    if (changed) {
        [[NSNotificationCenter defaultCenter] postNotificationName:KALanguageDidChangeNotification object:nil];
    }
}

+ (NSString *)text:(NSString *)key {
    [self loadPreference];
    NSDictionary<NSString *, NSString *> *table = gLanguage == KALanguageEnglish ? KAEnTable() : KAZhTable();
    NSString *value = table[key];
    if (value.length) return value;
    value = KAZhTable()[key];
    return value.length ? value : (key ?: @"");
}

+ (NSString *)format:(NSString *)key, ... {
    NSString *pattern = [self text:key];
    va_list args;
    va_start(args, key);
    NSString *result = [[NSString alloc] initWithFormat:pattern arguments:args];
    va_end(args);
    return result;
}

@end

NSString *KAText(NSString *key) {
    return [KACopy text:key];
}
