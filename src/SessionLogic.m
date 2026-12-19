#import "SessionLogic.h"

@implementation KARemainText
@end

@implementation KAClockTarget
@end

@implementation KADisplayInput
@end

@implementation KAStatusText
@end

@implementation KASessionLogic

+ (NSInteger)clamp:(NSInteger)value min:(NSInteger)min max:(NSInteger)max {
    if (value < min) return min;
    if (value > max) return max;
    return value;
}

+ (NSInteger)clampFloor:(NSInteger)value {
    return [self clamp:value min:10 max:50];
}

+ (NSInteger)customMinutesWithHours:(NSInteger)hours minutes:(NSInteger)minutes {
    hours = [self clamp:hours min:0 max:23];
    minutes = [self clamp:minutes min:0 max:59];
    return hours * 60 + minutes;
}

+ (BOOL)shouldEndForBatteryOnBattery:(BOOL)onBattery percent:(NSNumber *)percent floor:(NSInteger)floor {
    if (!onBattery || percent == nil) return NO;
    return percent.integerValue <= [self clampFloor:floor];
}

+ (KARemainText *)formatRemainUntil:(NSDate *)deadline now:(NSDate *)now {
    KARemainText *text = [KARemainText new];
    NSTimeInterval seconds = 0;
    if (deadline && now) seconds = [deadline timeIntervalSinceDate:now];
    if (seconds < 60.0) {
        text.bar = @"不到1分";
        text.menu = @"不到 1 分钟";
        return text;
    }
    NSInteger mins = (NSInteger)(seconds / 60.0);
    NSInteger hours = mins / 60;
    NSInteger minutes = mins % 60;
    if (hours == 0) {
        text.menu = [NSString stringWithFormat:@"%ld 分钟", (long)minutes];
        text.bar = [NSString stringWithFormat:@"%ld分", (long)minutes];
    } else if (minutes == 0) {
        text.menu = [NSString stringWithFormat:@"%ld 小时", (long)hours];
        text.bar = [NSString stringWithFormat:@"%ld小时", (long)hours];
    } else {
        text.menu = [NSString stringWithFormat:@"%ld 小时 %ld 分", (long)hours, (long)minutes];
        text.bar = [NSString stringWithFormat:@"%ld时%ld分", (long)hours, (long)minutes];
    }
    return text;
}

+ (KAClockTarget *)clockTargetHour:(NSInteger)hour minute:(NSInteger)minute now:(NSDate *)now calendar:(NSCalendar *)calendar {
    hour = [self clamp:hour min:0 max:23];
    minute = [self clamp:minute min:0 max:59];
    if (!calendar) calendar = [NSCalendar currentCalendar];
    if (!now) now = [NSDate date];
    NSCalendarUnit units = NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute;
    NSDateComponents *nowParts = [calendar components:units fromDate:now];
    BOOL today = (hour * 60 + minute) > (nowParts.hour * 60 + nowParts.minute);
    NSDateComponents *parts = [NSDateComponents new];
    parts.calendar = calendar;
    parts.timeZone = calendar.timeZone;
    parts.year = nowParts.year;
    parts.month = nowParts.month;
    parts.day = nowParts.day;
    parts.hour = hour;
    parts.minute = minute;
    parts.second = 0;
    NSDate *date = [calendar dateFromComponents:parts];
    if (!today && date) {
        date = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:date options:0];
    }
    KAClockTarget *target = [KAClockTarget new];
    target.date = date;
    target.shortLabel = [NSString stringWithFormat:@"%02ld:%02ld", (long)hour, (long)minute];
    target.label = [NSString stringWithFormat:@"%@ %@", today ? @"今天" : @"明天", target.shortLabel];
    return target;
}

+ (NSString *)customHelpForHours:(NSInteger)hours minutes:(NSInteger)minutes {
    hours = [self clamp:hours min:0 max:23];
    minutes = [self clamp:minutes min:0 max:59];
    if (hours * 60 + minutes < 1) return @"最短 1 分钟。";
    NSMutableString *span = [NSMutableString string];
    if (hours > 0) [span appendFormat:@"%ld 小时", (long)hours];
    if (minutes > 0) {
        if (span.length > 0) [span appendString:@" "];
        [span appendFormat:@"%ld 分钟", (long)minutes];
    }
    return [NSString stringWithFormat:@"开始后保持 %@。屏幕默认可灭。", span];
}

+ (NSString *)clockHelpForLabel:(NSString *)label {
    return [NSString stringWithFormat:@"%@ 结束。屏幕默认可灭。", label ?: @""];
}

+ (NSString *)batteryMessageForFloor:(NSInteger)floor {
    return [NSString stringWithFormat:@"电量降到 %ld%%，已回到正常休眠。", (long)[self clampFloor:floor]];
}

+ (NSString *)lidMessage {
    return @"合盖后系统进入了睡眠，本应用没有挡住它。";
}

+ (NSString *)systemSleepMessage {
    return @"系统进入了睡眠，本应用没有挡住它。";
}

+ (NSString *)timeMessage {
    return @"时间到了，已回到正常休眠。";
}

+ (NSString *)assertionFailedMessage {
    return @"没能开始保持清醒，系统没有允许阻止空闲睡眠。";
}

+ (NSString *)powerWord:(BOOL)onBattery {
    return onBattery ? @"使用电池" : @"接通电源";
}

+ (NSString *)screenWord:(BOOL)screenOn {
    return screenOn ? @"屏幕常亮" : @"屏幕可灭";
}

+ (KAStatusText *)statusForInput:(KADisplayInput *)input {
    KAStatusText *text = [KAStatusText new];
    NSString *power = [self powerWord:input.onBattery];
    NSString *screen = [self screenWord:input.screenOn];
    if (input.failureMessage.length > 0) {
        text.kicker = @"未能保持";
        text.detail = input.failureMessage;
        text.bar = @"";
        text.glyph = KAGlyphFailed;
        return text;
    }
    if (input.kind == KASessionKindNone) {
        text.kicker = @"正常休眠";
        text.detail = [NSString stringWithFormat:@"屏幕和系统都按系统设置 · %@", power];
        text.bar = @"";
        text.glyph = KAGlyphIdle;
        return text;
    }
    text.kicker = @"保持清醒";
    text.glyph = KAGlyphActive;
    if (input.kind == KASessionKindForever) {
        text.detail = [NSString stringWithFormat:@"直到我关掉 · 电量降到 %ld%% 结束 · %@ · %@", (long)input.floor, screen, power];
        text.bar = @"";
    } else if (input.kind == KASessionKindClock) {
        text.detail = [NSString stringWithFormat:@"直到%@ · %@ · %@", input.clockLabel ?: @"", screen, power];
        text.bar = [NSString stringWithFormat:@"至%@", input.clockShort ?: @""];
    } else {
        KARemainText *remain = [self formatRemainUntil:input.deadline now:input.now ?: [NSDate date]];
        text.detail = [NSString stringWithFormat:@"剩余 %@ · %@ · %@", remain.menu, screen, power];
        text.bar = remain.bar;
    }
    return text;
}

@end
