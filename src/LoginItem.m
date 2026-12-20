#import "LoginItem.h"
#import "KACopy.h"
#import <ServiceManagement/ServiceManagement.h>

@implementation KALoginItem

+ (NSString *)messageForError:(NSError *)error enabled:(BOOL)enabled service:(SMAppService *)service {
    if (service.status == SMAppServiceStatusRequiresApproval) {
        return KAText(@"login.needApproval");
    }
    if (error.localizedDescription.length > 0) return error.localizedDescription;
    return KAText(enabled ? @"login.enableFailed" : @"login.disableFailed");
}

+ (NSString *)applyEnabled:(BOOL)enabled {
    SMAppService *service = [SMAppService mainAppService];
    NSError *error = nil;
    BOOL ok = enabled ? [service registerAndReturnError:&error] : [service unregisterAndReturnError:&error];
    if (!ok) return [self messageForError:error enabled:enabled service:service];
    if (enabled && service.status == SMAppServiceStatusRequiresApproval) {
        return KAText(@"login.needApproval");
    }
    return nil;
}

+ (NSString *)syncWithPreference:(BOOL)enabled {
    SMAppService *service = [SMAppService mainAppService];
    SMAppServiceStatus status = service.status;
    if (enabled && status == SMAppServiceStatusRequiresApproval) {
        return KAText(@"login.needApproval");
    }
    if (enabled && status != SMAppServiceStatusEnabled) return [self applyEnabled:YES];
    if (!enabled && status == SMAppServiceStatusEnabled) return [self applyEnabled:NO];
    return nil;
}

@end
