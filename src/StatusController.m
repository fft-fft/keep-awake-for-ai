#import "StatusController.h"
#import "AppModel.h"
#import "Glyph.h"
#import "PanelController.h"

@interface KAStatusController () <NSPopoverDelegate, KAAppModelUI>
@property (nonatomic, readwrite) KAAppModel *model;
@property (nonatomic) NSStatusItem *item;
@property (nonatomic) NSPopover *popover;
@property (nonatomic) KAPanelController *panel;
@property (nonatomic) NSImage *idleImage;
@property (nonatomic) NSImage *activeImage;
@property (nonatomic) NSImage *failedImage;
@end

@implementation KAStatusController

- (void)start {
    self.model = [KAAppModel new];
    self.model.ui = self;
    self.panel = [[KAPanelController alloc] initWithModel:self.model];
    self.popover = [NSPopover new];
    self.popover.behavior = NSPopoverBehaviorTransient;
    self.popover.animates = YES;
    self.popover.delegate = self;
    // Private NSPopover key; without it the panel simply keeps its arrow.
    if ([self.popover respondsToSelector:NSSelectorFromString(@"setShouldHideAnchor:")]) {
        [self.popover setValue:@YES forKey:@"shouldHideAnchor"];
    }
    self.popover.contentViewController = self.panel;
    self.item = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    self.item.button.target = self;
    self.item.button.action = @selector(togglePanel:);
    self.item.button.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightSemibold];
    self.idleImage = [KAMark imageForState:KAGlyphIdle];
    self.activeImage = [KAMark imageForState:KAGlyphActive];
    self.failedImage = [KAMark imageForState:KAGlyphFailed];
    (void)self.panel.view;
    [self.model start];
}

- (void)togglePanel:(id)sender {
    (void)sender;
    if (self.popover.shown) [self closePanel];
    else [self openPanel];
}

- (void)modelDidChange {
    [self applyStatus];
    [self.panel render];
}

- (void)applyStatus {
    KAStatusText *status = [self.model currentStatus];
    NSButton *button = self.item.button;
    if (!button) return;
    switch (status.glyph) {
        case KAGlyphActive: button.image = self.activeImage; break;
        case KAGlyphFailed: button.image = self.failedImage; break;
        case KAGlyphIdle: button.image = self.idleImage; break;
    }
    if (status.bar.length > 0) {
        button.title = status.bar;
        button.imagePosition = NSImageLeft;
    } else {
        button.title = @"";
        button.imagePosition = NSImageOnly;
    }
    button.imageScaling = NSImageScaleNone;
    button.toolTip = [NSString stringWithFormat:@"%@\n%@", status.kicker, status.detail];
    button.accessibilityLabel = @"Keep Awake";
    if ([button.cell respondsToSelector:@selector(setAccessibilityValue:)]) {
        button.cell.accessibilityValue = status.detail;
    }
}

- (BOOL)isPanelOpen {
    return self.popover.shown;
}

- (void)openPanel {
    NSButton *button = self.item.button;
    if (!button) return;
    if (!self.popover.shown) {
        [self.popover showRelativeToRect:button.bounds ofView:button preferredEdge:NSMinYEdge];
    }
    [self.panel render];
    button.highlighted = YES;
}

- (void)closePanel {
    if (self.popover.shown) [self.popover close];
    self.item.button.highlighted = NO;
}

- (void)beginShortcutCapture {
    self.popover.behavior = NSPopoverBehaviorSemitransient;
    if (!self.popover.shown) [self openPanel];
    [NSApp activate];
    [self.panel.view.window makeKeyWindow];
    if (!self.popover.shown) [self openPanel];
}

- (void)popoverDidClose:(NSNotification *)notification {
    (void)notification;
    self.item.button.highlighted = NO;
    if (!self.model.recording) {
        self.popover.behavior = NSPopoverBehaviorTransient;
    }
    [self.model panelDidClose];
}

@end
