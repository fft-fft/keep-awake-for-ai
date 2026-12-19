#import "Notifier.h"
#import <UserNotifications/UserNotifications.h>

@implementation KANotifier

- (void)prepare {
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        if (settings.authorizationStatus != UNAuthorizationStatusNotDetermined) return;
        [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert completionHandler:^(BOOL granted, NSError *error) {
            (void)granted;
            (void)error;
        }];
    }];
}

- (void)deliver:(NSString *)message center:(UNUserNotificationCenter *)center {
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = @"Keep Awake";
    content.body = message;
    NSString *identifier = [NSUUID UUID].UUIDString;
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:identifier content:content trigger:nil];
    [center addNotificationRequest:request withCompletionHandler:nil];
}

- (void)postMessage:(NSString *)message enabled:(BOOL)enabled {
    if (!enabled || message.length == 0) return;
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        UNAuthorizationStatus status = settings.authorizationStatus;
        if (status == UNAuthorizationStatusNotDetermined) {
            [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert completionHandler:^(BOOL granted, NSError *error) {
                (void)error;
                if (granted) [self deliver:message center:center];
            }];
        } else if (status == UNAuthorizationStatusAuthorized || status == UNAuthorizationStatusProvisional) {
            [self deliver:message center:center];
        }
    }];
}

@end
