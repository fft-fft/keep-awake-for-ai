#import "SessionLogic.h"
#import "KACopy.h"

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

+ (NSString *)hoursPhrase:(NSInteger)hours {
    return [KACopy format:(hours == 1 ? @"span.hours.one" : @"span.hours.many"), (long)hours];
}

+ (NSString *)minutesPhrase:(NSInteger)minutes {
    return [KACopy format:(minutes == 1 ? @"span.minutes.one" : @"span.minutes.many"), (long)minutes];
}

+ (KARemainText *)formatRemainUntil:(NSDate *)deadline now:(NSDate *)now {
    KARemainText *text = [KARemainText new];
    NSTimeInterval seconds = 0;
    if (deadline && now) seconds = [deadline timeIntervalSinceDate:now];
    if (seconds < 60.0) {
        text.bar = KAText(@"remain.under.bar");
        text.menu = KAText(@"remain.under.menu");
        return text;
    }
    NSInteger mins = (NSInteger)(seconds / 60.0);
    NSInteger hours = mins / 60;
    NSInteger minutes = mins % 60;
    if (hours == 0) {
        if ([KACopy isEnglish] && minutes == 1) {
            text.menu = @"1 minute";
        } else {
            text.menu = [KACopy format:@"remain.minutes.menu", (long)minutes];
        }
        text.bar = [KACopy format:@"remain.minutes.bar", (long)minutes];
    } else if (minutes == 0) {
        if ([KACopy isEnglish] && hours == 1) {
            text.menu = @"1 hour";
        } else {
            text.menu = [KACopy format:@"remain.hours.menu", (long)hours];
        }
        text.bar = [KACopy format:@"remain.hours.bar", (long)hours];
    } else {
        text.menu = [KACopy format:@"remain.mixed.menu", (long)hours, (long)minutes];
        text.bar = [KACopy format:@"remain.mixed.bar", (long)hours, (long)minutes];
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
    target.label = [NSString stringWithFormat:@"%@ %@", KAText(today ? @"clock.today" : @"clock.tomorrow"), target.shortLabel];
    return target;
}

+ (NSString *)customHelpForHours:(NSInteger)hours minutes:(NSInteger)minutes {
    hours = [self clamp:hours min:0 max:23];
    minutes = [self clamp:minutes min:0 max:59];
    if (hours * 60 + minutes < 1) return KAText(@"help.custom.min");
    NSMutableString *span = [NSMutableString string];
    if (hours > 0) [span appendString:[self hoursPhrase:hours]];
    if (minutes > 0) {
        if (span.length > 0) [span appendString:@" "];
        [span appendString:[self minutesPhrase:minutes]];
    }
    return [KACopy format:@"help.custom.span", span];
}

+ (NSString *)clockHelpForLabel:(NSString *)label {
    return [KACopy format:@"help.clock", label ?: @""];
}

+ (NSString *)batteryMessageForFloor:(NSInteger)floor {
    return [KACopy format:@"msg.battery", (long)[self clampFloor:floor]];
}

+ (NSString *)lidMessage {
    return KAText(@"msg.lid");
}

+ (NSString *)systemSleepMessage {
    return KAText(@"msg.sleep");
}

+ (NSString *)timeMessage {
    return KAText(@"msg.time");
}

+ (NSString *)assertionFailedMessage {
    return KAText(@"msg.assertion");
}

+ (NSString *)powerWord:(BOOL)onBattery {
    return KAText(onBattery ? @"power.battery" : @"power.ac");
}

+ (NSString *)screenWord:(BOOL)screenOn {
    return KAText(screenOn ? @"screen.on" : @"screen.off");
}

+ (KAStatusText *)statusForInput:(KADisplayInput *)input {
    KAStatusText *text = [KAStatusText new];
    NSString *power = [self powerWord:input.onBattery];
    NSString *screen = [self screenWord:input.screenOn];
    if (input.failureMessage.length > 0) {
        text.kicker = KAText(@"status.failed");
        text.detail = input.failureMessage;
        text.bar = @"";
        text.glyph = KAGlyphFailed;
        return text;
    }
    if (input.kind == KASessionKindNone) {
        text.kicker = KAText(@"status.idle");
        text.detail = [KACopy format:@"status.idleDetail", power];
        text.bar = @"";
        text.glyph = KAGlyphIdle;
        return text;
    }
    text.kicker = KAText(@"status.active");
    text.glyph = KAGlyphActive;
    if (input.kind == KASessionKindForever) {
        text.detail = [KACopy format:@"status.foreverDetail", (long)input.floor, screen, power];
        text.bar = @"";
    } else if (input.kind == KASessionKindClock) {
        text.detail = [KACopy format:@"status.clockDetail", input.clockLabel ?: @"", screen, power];
        text.bar = [KACopy format:@"status.clockBar", input.clockShort ?: @""];
    } else {
        KARemainText *remain = [self formatRemainUntil:input.deadline now:input.now ?: [NSDate date]];
        text.detail = [KACopy format:@"status.remainDetail", remain.menu, screen, power];
        text.bar = remain.bar;
    }
    return text;
}

@end
