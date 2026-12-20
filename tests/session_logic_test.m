#import <Foundation/Foundation.h>
#import "../src/KACopy.h"
#import "../src/SessionLogic.h"

static int gFailures = 0;
static int gChecks = 0;

static void Expect(BOOL condition, const char *what) {
    gChecks++;
    if (!condition) {
        fprintf(stderr, "FAIL %s\n", what);
        gFailures++;
    }
}

static void ExpectStr(NSString *got, NSString *want, const char *what) {
    gChecks++;
    if (![got isEqualToString:want]) {
        fprintf(stderr, "FAIL %s\n  got  %s\n  want %s\n", what, got.UTF8String, want.UTF8String);
        gFailures++;
    }
}

static NSDate *DateAfter(NSDate *now, NSTimeInterval seconds) {
    return [now dateByAddingTimeInterval:seconds];
}

static KADisplayInput *Input(void) {
    KADisplayInput *input = [KADisplayInput new];
    input.now = [NSDate dateWithTimeIntervalSince1970:1700000000];
    input.floor = 20;
    return input;
}

int main(void) {
    @autoreleasepool {
        [KACopy setLanguage:KALanguageZhHans persist:NO];
        NSDate *now = [NSDate dateWithTimeIntervalSince1970:1700000000];
        KARemainText *under = [KASessionLogic formatRemainUntil:DateAfter(now, 59.9) now:now];
        ExpectStr(under.bar, @"不到1分", "under bar");
        ExpectStr(under.menu, @"不到 1 分钟", "under menu");

        KARemainText *minute = [KASessionLogic formatRemainUntil:DateAfter(now, 60) now:now];
        ExpectStr(minute.bar, @"1分", "minute bar");
        ExpectStr(minute.menu, @"1 分钟", "minute menu");

        KARemainText *ninety = [KASessionLogic formatRemainUntil:DateAfter(now, 90) now:now];
        ExpectStr(ninety.menu, @"1 分钟", "ninety floors to one minute");

        KARemainText *hour = [KASessionLogic formatRemainUntil:DateAfter(now, 4 * 3600) now:now];
        ExpectStr(hour.bar, @"4小时", "four hour bar");
        ExpectStr(hour.menu, @"4 小时", "four hour menu");

        KARemainText *mixed = [KASessionLogic formatRemainUntil:DateAfter(now, 72 * 60 + 30) now:now];
        ExpectStr(mixed.bar, @"1时12分", "72 min bar");
        ExpectStr(mixed.menu, @"1 小时 12 分", "72 min menu");

        Expect([KASessionLogic clampFloor:9] == 10, "floor min");
        Expect([KASessionLogic clampFloor:20] == 20, "floor default");
        Expect([KASessionLogic clampFloor:80] == 50, "floor max");
        Expect([KASessionLogic customMinutesWithHours:0 minutes:0] == 0, "custom empty");
        Expect([KASessionLogic customMinutesWithHours:0 minutes:45] == 45, "custom 45");
        Expect([KASessionLogic customMinutesWithHours:99 minutes:99] == 23 * 60 + 59, "custom clamp");
        ExpectStr([KASessionLogic customHelpForHours:0 minutes:0], @"最短 1 分钟。", "custom help empty");
        ExpectStr([KASessionLogic customHelpForHours:0 minutes:45], @"开始后保持 45 分钟。屏幕默认可灭。", "custom help minutes");
        ExpectStr([KASessionLogic customHelpForHours:2 minutes:0], @"开始后保持 2 小时。屏幕默认可灭。", "custom help hours");
        ExpectStr([KASessionLogic customHelpForHours:1 minutes:30], @"开始后保持 1 小时 30 分钟。屏幕默认可灭。", "custom help both");

        Expect(![KASessionLogic shouldEndForBatteryOnBattery:NO percent:@10 floor:20], "ac ignores floor");
        Expect(![KASessionLogic shouldEndForBatteryOnBattery:YES percent:nil floor:20], "missing percent");
        Expect(![KASessionLogic shouldEndForBatteryOnBattery:YES percent:@21 floor:20], "above floor");
        Expect([KASessionLogic shouldEndForBatteryOnBattery:YES percent:@20 floor:20], "at floor");
        Expect([KASessionLogic shouldEndForBatteryOnBattery:YES percent:@15 floor:20], "below floor");

        NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
        calendar.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:8 * 3600];
        NSDateComponents *parts = [NSDateComponents new];
        parts.calendar = calendar;
        parts.timeZone = calendar.timeZone;
        parts.year = 2026;
        parts.month = 12;
        parts.day = 13;
        parts.hour = 20;
        parts.minute = 34;
        parts.second = 10;
        NSDate *evening = [calendar dateFromComponents:parts];

        KAClockTarget *morning = [KASessionLogic clockTargetHour:7 minute:30 now:evening calendar:calendar];
        ExpectStr(morning.label, @"明天 07:30", "clock tomorrow");
        ExpectStr(morning.shortLabel, @"07:30", "clock short");
        ExpectStr([KASessionLogic clockHelpForLabel:morning.label], @"明天 07:30 结束。屏幕默认可灭。", "clock help");
        NSDateComponents *morningParts = [calendar components:NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute fromDate:morning.date];
        Expect(morningParts.day == 14 && morningParts.hour == 7 && morningParts.minute == 30, "tomorrow 7:30");

        KAClockTarget *later = [KASessionLogic clockTargetHour:21 minute:0 now:evening calendar:calendar];
        ExpectStr(later.label, @"今天 21:00", "clock today");
        NSDateComponents *laterParts = [calendar components:NSCalendarUnitDay | NSCalendarUnitHour fromDate:later.date];
        Expect(laterParts.day == 13 && laterParts.hour == 21, "same day 21:00");

        KAClockTarget *sameMinute = [KASessionLogic clockTargetHour:20 minute:34 now:evening calendar:calendar];
        ExpectStr(sameMinute.label, @"明天 20:34", "equal minute rolls over");

        KADisplayInput *idle = Input();
        KAStatusText *idleText = [KASessionLogic statusForInput:idle];
        ExpectStr(idleText.kicker, @"正常休眠", "idle kicker");
        ExpectStr(idleText.detail, @"屏幕和系统都按系统设置 · 接通电源", "idle detail");
        ExpectStr(idleText.bar, @"", "idle bar");
        Expect(idleText.glyph == KAGlyphIdle, "idle glyph");

        KADisplayInput *battery = Input();
        battery.onBattery = YES;
        ExpectStr([KASessionLogic statusForInput:battery].detail, @"屏幕和系统都按系统设置 · 使用电池", "battery word");

        KADisplayInput *running = Input();
        running.kind = KASessionKindDuration;
        running.deadline = DateAfter(running.now, 72 * 60 + 30);
        KAStatusText *runningText = [KASessionLogic statusForInput:running];
        ExpectStr(runningText.kicker, @"保持清醒", "running kicker");
        ExpectStr(runningText.detail, @"剩余 1 小时 12 分 · 屏幕可灭 · 接通电源", "running detail");
        ExpectStr(runningText.bar, @"1时12分", "running bar");
        Expect(runningText.glyph == KAGlyphActive, "running glyph");

        running.screenOn = YES;
        running.onBattery = YES;
        ExpectStr([KASessionLogic statusForInput:running].detail, @"剩余 1 小时 12 分 · 屏幕常亮 · 使用电池", "screen and battery");

        KADisplayInput *forever = Input();
        forever.kind = KASessionKindForever;
        forever.floor = 20;
        ExpectStr([KASessionLogic statusForInput:forever].detail, @"直到我关掉 · 电量降到 20% 结束 · 屏幕可灭 · 接通电源", "forever");
        ExpectStr([KASessionLogic statusForInput:forever].bar, @"", "forever bar");

        KADisplayInput *clock = Input();
        clock.kind = KASessionKindClock;
        clock.clockLabel = @"明天 07:30";
        clock.clockShort = @"07:30";
        KAStatusText *clockText = [KASessionLogic statusForInput:clock];
        ExpectStr(clockText.detail, @"直到明天 07:30 · 屏幕可灭 · 接通电源", "clock detail");
        ExpectStr(clockText.bar, @"至07:30", "clock bar");

        KADisplayInput *failed = Input();
        failed.failureMessage = [KASessionLogic lidMessage];
        KAStatusText *failedText = [KASessionLogic statusForInput:failed];
        ExpectStr(failedText.kicker, @"未能保持", "fail kicker");
        ExpectStr(failedText.detail, @"合盖后系统进入了睡眠，本应用没有挡住它。", "lid copy");
        Expect(failedText.glyph == KAGlyphFailed, "fail glyph");
        ExpectStr([KASessionLogic batteryMessageForFloor:20], @"电量降到 20%，已回到正常休眠。", "battery copy");
        ExpectStr([KASessionLogic timeMessage], @"时间到了，已回到正常休眠。", "time copy");
        ExpectStr([KASessionLogic systemSleepMessage], @"系统进入了睡眠，本应用没有挡住它。", "sleep copy");

        failed.kind = KASessionKindDuration;
        Expect([KASessionLogic statusForInput:failed].glyph == KAGlyphFailed, "failure wins over a stale session");
        ExpectStr([KASessionLogic statusForInput:failed].kicker, @"未能保持", "failure kicker wins");

        [KACopy setLanguage:KALanguageEnglish persist:NO];
        KARemainText *underEn = [KASessionLogic formatRemainUntil:DateAfter(now, 59.9) now:now];
        ExpectStr(underEn.bar, @"<1m", "en under bar");
        ExpectStr(underEn.menu, @"less than 1 minute", "en under menu");
        KARemainText *minuteEn = [KASessionLogic formatRemainUntil:DateAfter(now, 60) now:now];
        ExpectStr(minuteEn.bar, @"1m", "en minute bar");
        ExpectStr(minuteEn.menu, @"1 minute", "en minute menu");
        KARemainText *hourEn = [KASessionLogic formatRemainUntil:DateAfter(now, 4 * 3600) now:now];
        ExpectStr(hourEn.bar, @"4h", "en four hour bar");
        ExpectStr(hourEn.menu, @"4 hours", "en four hour menu");
        KARemainText *mixedEn = [KASessionLogic formatRemainUntil:DateAfter(now, 72 * 60 + 30) now:now];
        ExpectStr(mixedEn.bar, @"1h12m", "en 72 min bar");
        ExpectStr(mixedEn.menu, @"1 hr 12 min", "en 72 min menu");
        ExpectStr([KASessionLogic customHelpForHours:0 minutes:0], @"Minimum 1 minute.", "en custom help empty");
        ExpectStr([KASessionLogic customHelpForHours:0 minutes:45], @"Keeps awake for 45 minutes after start. Display can sleep by default.", "en custom help minutes");
        ExpectStr([KASessionLogic customHelpForHours:1 minutes:0], @"Keeps awake for 1 hour after start. Display can sleep by default.", "en custom help one hour");
        KAClockTarget *morningEn = [KASessionLogic clockTargetHour:7 minute:30 now:evening calendar:calendar];
        ExpectStr(morningEn.label, @"Tomorrow 07:30", "en clock tomorrow");
        ExpectStr([KASessionLogic clockHelpForLabel:morningEn.label], @"Ends at Tomorrow 07:30. Display can sleep by default.", "en clock help");
        KADisplayInput *idleEn = Input();
        ExpectStr([KASessionLogic statusForInput:idleEn].kicker, @"Normal sleep", "en idle kicker");
        ExpectStr([KASessionLogic statusForInput:idleEn].detail, @"Display and system follow System Settings · Plugged in", "en idle detail");
        KADisplayInput *runningEn = Input();
        runningEn.kind = KASessionKindDuration;
        runningEn.deadline = DateAfter(runningEn.now, 72 * 60 + 30);
        ExpectStr([KASessionLogic statusForInput:runningEn].detail, @"1 hr 12 min left · Display can sleep · Plugged in", "en running detail");
        ExpectStr([KASessionLogic statusForInput:runningEn].bar, @"1h12m", "en running bar");
        KADisplayInput *foreverEn = Input();
        foreverEn.kind = KASessionKindForever;
        foreverEn.floor = 20;
        ExpectStr([KASessionLogic statusForInput:foreverEn].detail, @"Until I stop · ends at 20% battery · Display can sleep · Plugged in", "en forever");
        KADisplayInput *clockEn = Input();
        clockEn.kind = KASessionKindClock;
        clockEn.clockLabel = @"Tomorrow 07:30";
        clockEn.clockShort = @"07:30";
        ExpectStr([KASessionLogic statusForInput:clockEn].detail, @"Until Tomorrow 07:30 · Display can sleep · Plugged in", "en clock detail");
        ExpectStr([KASessionLogic statusForInput:clockEn].bar, @"to 07:30", "en clock bar");
        ExpectStr([KASessionLogic lidMessage], @"The lid closed and the system went to sleep. This app did not prevent that.", "en lid copy");
        ExpectStr([KASessionLogic batteryMessageForFloor:20], @"Battery reached 20%. Back to normal sleep.", "en battery copy");
        ExpectStr([KASessionLogic timeMessage], @"Time is up. Back to normal sleep.", "en time copy");
        ExpectStr(KAText(@"tab.session"), @"Session", "en tab");
        ExpectStr(KAText(@"quit"), @"Quit", "en quit");

        if (gFailures) {
            fprintf(stderr, "%d failed / %d\n", gFailures, gChecks);
            return 1;
        }
        printf("session logic ok (%d)\n", gChecks);
        return 0;
    }
}
