#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, KASessionKind) {
    KASessionKindNone = 0,
    KASessionKindDuration,
    KASessionKindClock,
    KASessionKindForever,
};

typedef NS_ENUM(NSInteger, KAGlyph) {
    KAGlyphIdle = 0,
    KAGlyphActive,
    KAGlyphFailed,
};

@interface KARemainText : NSObject
@property (nonatomic, copy) NSString *bar;
@property (nonatomic, copy) NSString *menu;
@end

@interface KAClockTarget : NSObject
@property (nonatomic, copy) NSDate *date;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *shortLabel;
@end

@interface KADisplayInput : NSObject
@property (nonatomic) KASessionKind kind;
@property (nonatomic, copy) NSDate *deadline;
@property (nonatomic, copy) NSString *clockLabel;
@property (nonatomic, copy) NSString *clockShort;
@property (nonatomic) BOOL screenOn;
@property (nonatomic, copy) NSString *failureMessage;
@property (nonatomic) BOOL onBattery;
@property (nonatomic) NSInteger floor;
@property (nonatomic, copy) NSDate *now;
@end

@interface KAStatusText : NSObject
@property (nonatomic, copy) NSString *kicker;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *bar;
@property (nonatomic) KAGlyph glyph;
@end

@interface KASessionLogic : NSObject
+ (NSInteger)clamp:(NSInteger)value min:(NSInteger)min max:(NSInteger)max;
+ (NSInteger)clampFloor:(NSInteger)value;
+ (NSInteger)customMinutesWithHours:(NSInteger)hours minutes:(NSInteger)minutes;
+ (BOOL)shouldEndForBatteryOnBattery:(BOOL)onBattery percent:(NSNumber *)percent floor:(NSInteger)floor;
+ (KARemainText *)formatRemainUntil:(NSDate *)deadline now:(NSDate *)now;
+ (KAClockTarget *)clockTargetHour:(NSInteger)hour minute:(NSInteger)minute now:(NSDate *)now calendar:(NSCalendar *)calendar;
+ (NSString *)customHelpForHours:(NSInteger)hours minutes:(NSInteger)minutes;
+ (NSString *)clockHelpForLabel:(NSString *)label;
+ (NSString *)batteryMessageForFloor:(NSInteger)floor;
+ (NSString *)lidMessage;
+ (NSString *)systemSleepMessage;
+ (NSString *)timeMessage;
+ (NSString *)assertionFailedMessage;
+ (KAStatusText *)statusForInput:(KADisplayInput *)input;
@end
