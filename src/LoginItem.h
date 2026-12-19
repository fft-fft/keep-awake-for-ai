#import <Foundation/Foundation.h>

@interface KALoginItem : NSObject
+ (NSString *)applyEnabled:(BOOL)enabled;
+ (NSString *)syncWithPreference:(BOOL)enabled;
@end
