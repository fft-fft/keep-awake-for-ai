#import "PowerMonitor.h"
#import <IOKit/IOKitLib.h>
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/ps/IOPSKeys.h>

static BOOL KAClamshellClosed(void) {
    io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"));
    if (!service) return NO;
    CFTypeRef prop = IORegistryEntryCreateCFProperty(service, CFSTR("AppleClamshellState"), kCFAllocatorDefault, 0);
    IOObjectRelease(service);
    if (!prop) return NO;
    BOOL closed = NO;
    CFTypeID type = CFGetTypeID(prop);
    if (type == CFBooleanGetTypeID()) {
        closed = CFBooleanGetValue((CFBooleanRef)prop);
    } else if (type == CFNumberGetTypeID()) {
        int value = 0;
        CFNumberGetValue((CFNumberRef)prop, kCFNumberIntType, &value);
        closed = value != 0;
    }
    CFRelease(prop);
    return closed;
}

static NSNumber *KAPercentFromDescription(CFDictionaryRef desc) {
    CFNumberRef current = CFDictionaryGetValue(desc, CFSTR(kIOPSCurrentCapacityKey));
    CFNumberRef maximum = CFDictionaryGetValue(desc, CFSTR(kIOPSMaxCapacityKey));
    int currentValue = 0;
    int maximumValue = 0;
    if (!current || !maximum) return nil;
    if (CFGetTypeID(current) != CFNumberGetTypeID() || CFGetTypeID(maximum) != CFNumberGetTypeID()) return nil;
    if (!CFNumberGetValue(current, kCFNumberIntType, &currentValue)) return nil;
    if (!CFNumberGetValue(maximum, kCFNumberIntType, &maximumValue) || maximumValue <= 0) return nil;
    int percent = (int)llround((double)currentValue / (double)maximumValue * 100.0);
    if (percent < 0) percent = 0;
    if (percent > 100) percent = 100;
    return @(percent);
}

@implementation KAPowerSnapshot
@end

@implementation KAPowerMonitor {
    CFRunLoopSourceRef _source;
}

- (KAPowerSnapshot *)current {
    KAPowerSnapshot *snapshot = [KAPowerSnapshot new];
    snapshot.clamshellClosed = KAClamshellClosed();
    CFTypeRef blob = IOPSCopyPowerSourcesInfo();
    if (!blob) return snapshot;
    CFArrayRef list = IOPSCopyPowerSourcesList(blob);
    if (!list) {
        CFRelease(blob);
        return snapshot;
    }
    NSNumber *fallback = nil;
    BOOL fallbackOnBattery = NO;
    CFIndex count = CFArrayGetCount(list);
    for (CFIndex index = 0; index < count; index++) {
        CFTypeRef item = CFArrayGetValueAtIndex(list, index);
        if (!item) continue;
        CFDictionaryRef desc = NULL;
        if (CFGetTypeID(item) == CFDictionaryGetTypeID()) {
            desc = (CFDictionaryRef)item;
        } else {
            desc = IOPSGetPowerSourceDescription(blob, item);
        }
        if (!desc || CFGetTypeID(desc) != CFDictionaryGetTypeID()) continue;
        NSNumber *percent = KAPercentFromDescription(desc);
        if (!percent) continue;
        CFTypeRef state = CFDictionaryGetValue(desc, CFSTR(kIOPSPowerSourceStateKey));
        BOOL onBattery = state && CFGetTypeID(state) == CFStringGetTypeID() && CFEqual(state, CFSTR(kIOPSBatteryPowerValue));
        CFTypeRef kind = CFDictionaryGetValue(desc, CFSTR(kIOPSTypeKey));
        BOOL internalBattery = kind && CFGetTypeID(kind) == CFStringGetTypeID() && CFEqual(kind, CFSTR(kIOPSInternalBatteryType));
        if (internalBattery) {
            snapshot.percent = percent;
            snapshot.onBattery = onBattery;
            fallback = nil;
            break;
        }
        fallback = percent;
        fallbackOnBattery = onBattery;
    }
    if (fallback) {
        snapshot.percent = fallback;
        snapshot.onBattery = fallbackOnBattery;
    }
    CFRelease(list);
    CFRelease(blob);
    return snapshot;
}

static void KAPowerSourceChanged(void *context) {
    KAPowerMonitor *monitor = (__bridge KAPowerMonitor *)context;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (monitor.onChange) monitor.onChange([monitor current]);
    });
}

- (void)start {
    if (_source) return;
    _source = IOPSNotificationCreateRunLoopSource(KAPowerSourceChanged, (__bridge void *)self);
    if (_source) {
        CFRunLoopAddSource(CFRunLoopGetMain(), _source, kCFRunLoopCommonModes);
    }
}

- (void)dealloc {
    if (_source) {
        CFRunLoopRemoveSource(CFRunLoopGetMain(), _source, kCFRunLoopCommonModes);
        CFRelease(_source);
        _source = NULL;
    }
}

+ (void)logSnapshot {
    KAPowerSnapshot *snapshot = [[KAPowerMonitor new] current];
    NSString *percentText = snapshot.percent.stringValue;
    const char *percent = percentText.length ? percentText.UTF8String : "none";
    fprintf(stderr, "power battery=%d percent=%s clamshell=%d\n",
            snapshot.onBattery ? 1 : 0,
            percent,
            snapshot.clamshellClosed ? 1 : 0);
}

@end
