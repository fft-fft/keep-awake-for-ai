#import "Glyph.h"

@implementation KAMark

+ (NSImage *)imageForState:(KAGlyph)state {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(16, 16) flipped:NO drawingHandler:^BOOL(NSRect rect) {
        (void)rect;
        [[NSColor blackColor] set];
        if (state == KAGlyphActive) {
            NSBezierPath *filled = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(2.55, 2.55, 10.9, 10.9)];
            [filled fill];
            return YES;
        }
        CGFloat diameter = 10.3;
        CGFloat inset = (16.0 - diameter) / 2.0;
        NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(inset, inset, diameter, diameter)];
        path.lineWidth = state == KAGlyphFailed ? 1.7 : 1.5;
        if (state == KAGlyphFailed) {
            CGFloat pattern[] = {23.0, 10.0};
            [path setLineDash:pattern count:2 phase:0];
            path.lineCapStyle = NSLineCapStyleRound;
            NSAffineTransform *transform = [NSAffineTransform transform];
            [transform translateXBy:8 yBy:8];
            [transform rotateByDegrees:70];
            [transform translateXBy:-8 yBy:-8];
            [path transformUsingAffineTransform:transform];
        }
        [path stroke];
        return YES;
    }];
    image.template = YES;
    return image;
}

@end
