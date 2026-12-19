#import <Foundation/Foundation.h>

@interface KANotifier : NSObject
- (void)prepare;
- (void)postMessage:(NSString *)message enabled:(BOOL)enabled;
@end
