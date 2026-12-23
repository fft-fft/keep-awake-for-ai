#import <Foundation/Foundation.h>

@interface KAAnalytics : NSObject
+ (void)captureAppOpened;
+ (void)captureSessionStarted:(NSString *)kind;
+ (int)runProbe;
@end
