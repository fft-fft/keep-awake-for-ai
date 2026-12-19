#import "HotKey.h"
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#import <Carbon/Carbon.h>
#pragma clang diagnostic pop

@implementation KAHotKey {
    EventHotKeyRef _hotKey;
    EventHandlerRef _handler;
    BOOL _installed;
}

static OSStatus KAHotKeyEvent(EventHandlerCallRef nextHandler, EventRef event, void *userData) {
    (void)nextHandler;
    (void)event;
    KAHotKey *hotKey = (__bridge KAHotKey *)userData;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (hotKey.onPress) hotKey.onPress();
    });
    return noErr;
}

- (void)installIfNeeded {
    if (_installed) return;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    EventTypeSpec spec;
    spec.eventClass = kEventClassKeyboard;
    spec.eventKind = kEventHotKeyPressed;
    InstallEventHandler(GetApplicationEventTarget(), KAHotKeyEvent, 1, &spec, (__bridge void *)self, &_handler);
#pragma clang diagnostic pop
    _installed = YES;
}

- (void)unregister {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (_hotKey) {
        UnregisterEventHotKey(_hotKey);
        _hotKey = NULL;
    }
#pragma clang diagnostic pop
}

- (BOOL)registerKeyCode:(UInt32)keyCode modifiers:(UInt32)modifiers {
    [self unregister];
    [self installIfNeeded];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    EventHotKeyID ident;
    ident.signature = 'KAWA';
    ident.id = 1;
    OSStatus status = RegisterEventHotKey(keyCode, modifiers, ident, GetApplicationEventTarget(), 0, &_hotKey);
#pragma clang diagnostic pop
    if (status != noErr) {
        _hotKey = NULL;
        return NO;
    }
    return YES;
}

- (void)dealloc {
    [self unregister];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (_handler) {
        RemoveEventHandler(_handler);
        _handler = NULL;
    }
#pragma clang diagnostic pop
}

+ (BOOL)isModifierOnly:(NSEvent *)event {
    switch (event.keyCode) {
        case 54: case 55:
        case 56: case 60:
        case 57:
        case 58: case 61:
        case 59: case 62:
        case 63:
            return YES;
        default:
            return NO;
    }
}

+ (BOOL)eventHasCommandOptionOrControl:(NSEvent *)event {
    NSEventModifierFlags flags = event.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask;
    NSEventModifierFlags required = NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl;
    return (flags & required) != 0;
}

+ (UInt32)carbonModifiersForEvent:(NSEvent *)event {
    NSEventModifierFlags flags = event.modifierFlags;
    UInt32 carbon = 0;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (flags & NSEventModifierFlagCommand) carbon |= cmdKey;
    if (flags & NSEventModifierFlagShift) carbon |= shiftKey;
    if (flags & NSEventModifierFlagOption) carbon |= optionKey;
    if (flags & NSEventModifierFlagControl) carbon |= controlKey;
#pragma clang diagnostic pop
    return carbon;
}

+ (NSString *)keyNameForEvent:(NSEvent *)event {
    switch (event.keyCode) {
        case 123: return @"←";
        case 124: return @"→";
        case 125: return @"↓";
        case 126: return @"↑";
        case 36: return @"↩";
        case 49: return @"Space";
        case 48: return @"⇥";
        case 51: return @"⌫";
        case 53: return @"⎋";
        default: break;
    }
    NSString *chars = event.charactersIgnoringModifiers;
    if (chars.length == 1) {
        unichar character = [chars characterAtIndex:0];
        if (character == ' ') return @"Space";
        if (character == '\r' || character == 3) return @"↩";
        if (character == '\t') return @"⇥";
        if (character == 127) return @"⌫";
        return chars.uppercaseString;
    }
    if (chars.length > 0) return chars.uppercaseString;
    return @"Key";
}

+ (NSString *)displayStringForEvent:(NSEvent *)event {
    NSMutableString *text = [NSMutableString string];
    NSEventModifierFlags flags = event.modifierFlags;
    if (flags & NSEventModifierFlagControl) [text appendString:@"⌃"];
    if (flags & NSEventModifierFlagOption) [text appendString:@"⌥"];
    if (flags & NSEventModifierFlagShift) [text appendString:@"⇧"];
    if (flags & NSEventModifierFlagCommand) [text appendString:@"⌘"];
    [text appendString:[self keyNameForEvent:event]];
    return text;
}

@end
