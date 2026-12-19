#import <Foundation/Foundation.h>

@class KAAppModel;

@interface KAStatusController : NSObject
@property (nonatomic, readonly) KAAppModel *model;
- (void)start;
@end
