#import <AppKit/AppKit.h>

@interface KAHotKey : NSObject
@property (nonatomic, copy) void (^onPress)(void);
- (BOOL)registerKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers;
- (void)unregister;
+ (BOOL)isModifierOnly:(NSEvent *)event;
+ (BOOL)eventHasCommandOptionOrControl:(NSEvent *)event;
+ (UInt32)carbonModifiersForEvent:(NSEvent *)event;
+ (NSString *)displayStringForEvent:(NSEvent *)event;
@end
