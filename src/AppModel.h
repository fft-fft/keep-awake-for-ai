#import <Foundation/Foundation.h>
#import "SessionLogic.h"

@class KAAppModel;

@protocol KAAppModelUI <NSObject>
- (void)modelDidChange;
- (BOOL)isPanelOpen;
- (void)openPanel;
- (void)closePanel;
- (void)beginShortcutCapture;
@end

@interface KASession : NSObject
@property (nonatomic) KASessionKind kind;
@property (nonatomic, copy) NSDate *deadline;
@property (nonatomic, copy) NSString *clockLabel;
@property (nonatomic, copy) NSString *clockShort;
@property (nonatomic) BOOL screenOn;
@end

@interface KAAppModel : NSObject
@property (nonatomic, weak) id<KAAppModelUI> ui;
@property (nonatomic, readonly) KASession *session;
@property (nonatomic, readonly, copy) NSString *failureMessage;
@property (nonatomic, readonly) BOOL onBattery;
@property (nonatomic, readonly) NSInteger floor;
@property (nonatomic, readonly) BOOL launchAtLogin;
@property (nonatomic, readonly) BOOL notificationsEnabled;
@property (nonatomic, readonly) BOOL recording;
@property (nonatomic, readonly) NSInteger shortcutKeyCode;
@property (nonatomic, readonly, copy) NSString *shortcutDisplay;
@property (nonatomic, readonly, copy) NSString *shortcutHint;
@property (nonatomic, readonly, copy) NSString *loginDetail;

- (void)start;
- (void)shutdown;
- (KAStatusText *)currentStatus;
- (void)startDurationMinutes:(NSInteger)minutes;
- (void)startClockHour:(NSInteger)hour minute:(NSInteger)minute;
- (void)startForever;
- (void)setScreenOn:(BOOL)on;
- (void)endByUser;
- (void)setFloorPercent:(NSInteger)floor;
- (void)setLaunchAtLoginEnabled:(BOOL)enabled;
- (void)updateNotificationsEnabled:(BOOL)enabled;
- (void)beginRecording;
- (void)clearShortcut;
- (void)panelDidClose;
@end
