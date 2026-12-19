#import <AppKit/AppKit.h>

@class KAAppModel;

@interface KAPanelController : NSViewController
- (instancetype)initWithModel:(KAAppModel *)model;
- (void)render;
@end
