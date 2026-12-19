#import <Foundation/Foundation.h>

@interface KAPowerSnapshot : NSObject
@property (nonatomic) BOOL onBattery;
@property (nonatomic, copy) NSNumber *percent;
@property (nonatomic) BOOL clamshellClosed;
@end

@interface KAPowerMonitor : NSObject
@property (nonatomic, copy) void (^onChange)(KAPowerSnapshot *snapshot);
- (KAPowerSnapshot *)current;
- (void)start;
+ (void)logSnapshot;
@end
