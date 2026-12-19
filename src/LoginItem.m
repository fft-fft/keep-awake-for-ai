#import "LoginItem.h"
#import <ServiceManagement/ServiceManagement.h>

@implementation KALoginItem

+ (NSString *)messageForError:(NSError *)error enabled:(BOOL)enabled service:(SMAppService *)service {
    if (service.status == SMAppServiceStatusRequiresApproval) {
        return @"需要在系统设置的登录项里允许 Keep Awake。";
    }
    if (error.localizedDescription.length > 0) return error.localizedDescription;
    return enabled ? @"没能打开登录时启动。" : @"没能关闭登录时启动。";
}

+ (NSString *)applyEnabled:(BOOL)enabled {
    SMAppService *service = [SMAppService mainAppService];
    NSError *error = nil;
    BOOL ok = enabled ? [service registerAndReturnError:&error] : [service unregisterAndReturnError:&error];
    if (!ok) return [self messageForError:error enabled:enabled service:service];
    if (enabled && service.status == SMAppServiceStatusRequiresApproval) {
        return @"需要在系统设置的登录项里允许 Keep Awake。";
    }
    return nil;
}

+ (NSString *)syncWithPreference:(BOOL)enabled {
    SMAppService *service = [SMAppService mainAppService];
    SMAppServiceStatus status = service.status;
    if (enabled && status == SMAppServiceStatusRequiresApproval) {
        return @"需要在系统设置的登录项里允许 Keep Awake。";
    }
    if (enabled && status != SMAppServiceStatusEnabled) return [self applyEnabled:YES];
    if (!enabled && status == SMAppServiceStatusEnabled) return [self applyEnabled:NO];
    return nil;
}

@end
