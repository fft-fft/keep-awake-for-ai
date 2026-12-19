#import <Foundation/Foundation.h>

// 进程持有的公开空闲睡眠断言。进程退出后由系统收回，不写 pmset。
@interface KASleepAssertion : NSObject
- (BOOL)setSystemAsleepPrevented:(BOOL)on;
- (BOOL)setDisplayAsleepPrevented:(BOOL)on;
- (void)releaseAll;
+ (int)selfCheck;
@end
