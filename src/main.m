#import <AppKit/AppKit.h>
#import "AppModel.h"
#import "KAAnalytics.h"
#import "KACopy.h"
#import "PanelController.h"
#import "PowerMonitor.h"
#import "SleepAssertion.h"
#import "StatusController.h"

static BOOL gLayoutCheck = NO;

@interface KAAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic) KAStatusController *status;
@end

static KAAppDelegate *gDelegate = nil;

@implementation KAAppDelegate

- (int)runLayoutCheckForLanguage:(KALanguage)language {
    [KACopy setLanguage:language persist:NO];
    KAAppModel *model = [KAAppModel new];
    KAPanelController *panel = [[KAPanelController alloc] initWithModel:model];
    NSRect frame = NSMakeRect(-10000, -10000, 320, 700);
    NSWindow *window = [[NSWindow alloc] initWithContentRect:frame
                                                    styleMask:NSWindowStyleMaskBorderless
                                                      backing:NSBackingStoreBuffered
                                                        defer:YES];
    window.contentViewController = panel;
    [panel render];
    [window layoutIfNeeded];
    [panel render];
    NSSize size = panel.preferredContentSize;
    fprintf(stderr, "layout %s %.0f x %.0f\n", language == KALanguageEnglish ? "en" : "zh-Hans", size.width, size.height);
    return (size.width < 320 || size.height < 220) ? 1 : 0;
}

- (int)runLayoutCheck {
    int zh = [self runLayoutCheckForLanguage:KALanguageZhHans];
    int en = [self runLayoutCheckForLanguage:KALanguageEnglish];
    return (zh || en) ? 1 : 0;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    if (gLayoutCheck) {
        int status = [self runLayoutCheck];
        fflush(stderr);
        _exit(status);
    }
    [KAAnalytics captureAppOpened];
    self.status = [KAStatusController new];
    [self.status start];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    [self.status.model shutdown];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    (void)sender;
    return NO;
}

@end

static int KASelfCheck(void) {
    int result = [KASleepAssertion selfCheck];
    [KAPowerMonitor logSnapshot];
    return result;
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        BOOL selfCheck = NO;
        BOOL analyticsCheck = NO;
        for (int index = 1; index < argc; index++) {
            if (strcmp(argv[index], "--self-check") == 0) selfCheck = YES;
            if (strcmp(argv[index], "--layout-check") == 0) gLayoutCheck = YES;
            if (strcmp(argv[index], "--analytics-check") == 0) analyticsCheck = YES;
        }
        if (selfCheck) return KASelfCheck();
        if (analyticsCheck) return [KAAnalytics runProbe];
        [KACopy loadPreference];
        NSApplication *app = [NSApplication sharedApplication];
        gDelegate = [KAAppDelegate new];
        app.delegate = gDelegate;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [app run];
        return 0;
    }
}
