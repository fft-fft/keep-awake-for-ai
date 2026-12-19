#import "SleepAssertion.h"
#import <IOKit/pwr_mgt/IOPMLib.h>

@implementation KASleepAssertion {
    IOPMAssertionID _system;
    IOPMAssertionID _display;
}

- (BOOL)hold:(CFStringRef)type name:(CFStringRef)name slot:(IOPMAssertionID *)slot {
    if (*slot != 0) return YES;
    IOReturn result = IOPMAssertionCreateWithName(type, kIOPMAssertionLevelOn, name, slot);
    if (result != kIOReturnSuccess) {
        *slot = 0;
        return NO;
    }
    return YES;
}

- (void)releaseSlot:(IOPMAssertionID *)slot {
    if (*slot == 0) return;
    IOPMAssertionRelease(*slot);
    *slot = 0;
}

- (BOOL)setSystemAsleepPrevented:(BOOL)on {
    if (!on) {
        [self releaseSlot:&_system];
        return YES;
    }
    return [self hold:kIOPMAssertionTypePreventUserIdleSystemSleep name:CFSTR("Keep Awake") slot:&_system];
}

- (BOOL)setDisplayAsleepPrevented:(BOOL)on {
    if (!on) {
        [self releaseSlot:&_display];
        return YES;
    }
    return [self hold:kIOPMAssertionTypePreventUserIdleDisplaySleep name:CFSTR("Keep Awake Display") slot:&_display];
}

- (void)releaseAll {
    [self releaseSlot:&_system];
    [self releaseSlot:&_display];
}

- (void)dealloc {
    [self releaseAll];
}

+ (int)selfCheck {
    KASleepAssertion *holder = [KASleepAssertion new];
    BOOL system = [holder setSystemAsleepPrevented:YES];
    [holder setSystemAsleepPrevented:NO];
    BOOL display = [holder setDisplayAsleepPrevented:YES];
    [holder setDisplayAsleepPrevented:NO];
    fprintf(stderr, "assertion system %s\n", system ? "ok" : "FAIL");
    fprintf(stderr, "assertion display %s\n", display ? "ok" : "FAIL");
    return (system && display) ? 0 : 1;
}

@end
