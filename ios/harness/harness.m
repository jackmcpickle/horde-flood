// Plays the iPhone app's own view on this Mac, without a window, a phone or a simulator: the same Objective-C, the
// same exported entry points and the same Metal renderer, built for Mac Catalyst. `harness.sh` runs it.
//
//   harness play FOLDER            fingers, pinches, the life cycle and memory, on the save in FOLDER
//   harness shot FOLDER WxH N TAB OUT.png    the picture after N frames, with nobody touching anything but a tab
//   harness same A.png B.png       how far two pictures are apart
//   harness time FOLDER WxH N      what N battle steps cost
#import "HFSurface+Test.h"
#import <ImageIO/ImageIO.h>
#import <mach/mach.h>
#import <malloc/malloc.h>

// game.SAMPLE_NOW + 20 and one frame of game/offscreen.blood, so that both hosts see the same time.
static const int64_t kStart = 1750000020ll * 1000000000ll;
static const uint64_t kFrame = 16666667;

static int failures;
static void check(BOOL ok, NSString *what) {
    printf("%s  %s\n", ok ? "ok  " : "FAIL", what.UTF8String);
    if (!ok) failures++;
}

@interface Finger : UITouch
@property(nonatomic) CGPoint at;
@property(nonatomic) NSTimeInterval when;
@end
@implementation Finger
- (CGPoint)locationInView:(UIView *)view { return (void)view, _at; }
- (NSTimeInterval)timestamp { return _when; }
@end

@interface Pinch : UIPinchGestureRecognizer
@property(nonatomic) CGPoint at;
@property(nonatomic) CGFloat apart;
@property(nonatomic) NSUInteger fingers;
@end
@implementation Pinch
- (CGPoint)locationInView:(UIView *)view { return (void)view, _at; }
- (CGFloat)scale { return _apart; }
- (void)setScale:(CGFloat)scale { _apart = scale; }
- (NSUInteger)numberOfTouches { return _fingers; }
- (UIGestureRecognizerState)state { return UIGestureRecognizerStateChanged; }
@end

/// A phone in a box: the view, and the clocks that it is told.
@interface Box : NSObject
@property(nonatomic) HFSurface *surface;
@property(nonatomic) UIView *root;
@property(nonatomic) uint64_t steady;
@property(nonatomic) int64_t wall;
@property(nonatomic) NSUInteger asked; // how often the view wanted the time, so whether it did anything
@end

@implementation Box

- (instancetype)initWithFolder:(NSString *)folder size:(CGSize)size {
    self = [super init];
    _steady = 1000000000;
    _wall = kStart;
    _root = [[UIView alloc] initWithFrame:(CGRect){CGPointZero, size}];
    _surface = [[HFSurface alloc] initWithSaveFolder:[NSURL fileURLWithPath:folder isDirectory:YES]];
    _surface.traitOverrides.displayScale = 2;
    _surface.frame = _root.bounds;
    [_root addSubview:_surface];
    __weak Box *box = self;
    _surface.clock = ^{
        box.asked++;
        return (HFMoment){box.steady, box.wall, 0};
    };
    self.playing = YES;
    return self;
}

- (void)setPlaying:(BOOL)playing {
    _surface.playing = playing;
    [_surface setNeedsLayout];
    [_surface layoutIfNeeded];
}

- (void)pass:(double)seconds {
    _steady += (uint64_t)(seconds * 1e9);
    _wall += (int64_t)(seconds * 1e9);
}

- (void)frames:(NSUInteger)n {
    for (NSUInteger i = 0; i < n; i++) {
        @autoreleasepool {
            _steady += kFrame;
            [_surface tick:nil];
            _wall += kFrame;
        }
    }
}

/// Draws without letting time pass.
- (void)still { [_surface tick:nil]; }

- (void)drag:(NSArray<NSValue *> *)points every:(double)seconds {
    Finger *finger = [Finger new];
    NSSet *one = [NSSet setWithObject:finger];
    for (NSUInteger i = 0; i < points.count; i++) {
        finger.at = points[i].CGPointValue;
        finger.when = (double)_steady / 1e9 + seconds * (double)i;
        if (i == 0) [_surface touchesBegan:one withEvent:nil];
        else [_surface touchesMoved:one withEvent:nil];
    }
    [_surface touchesEnded:one withEvent:nil];
}

- (void)tap:(CGPoint)p { [self drag:@[ [NSValue valueWithCGPoint:p] ] every:0]; }

- (void)pinch:(CGFloat)factor at:(CGPoint)p {
    Pinch *pinch = [Pinch new];
    pinch.at = p;
    pinch.fingers = 2;
    for (int i = 0; i < 10; i++) {
        pinch.apart = pow(factor, 0.1);
        [_surface pinch:pinch];
    }
}

/// What VoiceOver would find now whose name begins like this.
- (UIAccessibilityElement *)find:(NSString *)name {
    usleep(260000); // The view speaks four times a second.
    [self frames:2];
    return [self spoken:name];
}

- (UIAccessibilityElement *)spoken:(NSString *)name {
    for (UIAccessibilityElement *e in _surface.accessibilityElements)
        if ([e.accessibilityLabel hasPrefix:name]) return e;
    return nil;
}

static CGPoint middle(UIAccessibilityElement *e) {
    CGRect r = e.accessibilityFrameInContainerSpace;
    return CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
}

- (CGPoint)middle:(NSString *)name { return middle([self find:name]); }

- (NSData *)pixels {
    uint64_t size = ui_metal_read_pixels(_surface.renderer, NULL, 0);
    NSMutableData *data = [NSMutableData dataWithLength:(size >> 32) * (size & UINT32_MAX) * 4];
    return ui_metal_read_pixels(_surface.renderer, data.mutableBytes, data.length) ? data : nil;
}

@end

static CGSize sizeOf(const char *text) {
    int w = 375, h = 667;
    sscanf(text, "%dx%d", &w, &h);
    return CGSizeMake(w, h);
}

static double megabytes(void) {
    task_vm_info_data_t info;
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
    return (double)info.phys_footprint / 1048576;
}

/// Megabytes that are allocated, touched or not.
static double heap(void) {
    malloc_statistics_t all;
    malloc_zone_statistics(NULL, &all);
    return (double)all.size_in_use / 1048576;
}

static NSValue *pt(CGFloat x, CGFloat y) { return [NSValue valueWithCGPoint:CGPointMake(x, y)]; }

static void play(NSString *folder) {
    NSString *save = [folder stringByAppendingPathComponent:@"save.dat"];
    NSData *before = [NSData dataWithContentsOfFile:save];
    Box *box = [[Box alloc] initWithFolder:folder size:CGSizeMake(375, 667)];
    [box frames:120];
    check([box pixels] != nil, @"it draws");

    // Fingers.
    NSString *first = [box find:@"Warrior"].accessibilityLabel;
    CGPoint buy = CGPointZero;
    for (UIAccessibilityElement *e in box.surface.accessibilityElements)
        if (e.accessibilityTraits & UIAccessibilityTraitButton && [e.accessibilityLabel containsString:@"Warrior"])
            buy = middle(e);
    check(first && buy.x > 0, @"VoiceOver finds the first unit and its button");
    NSString *level = [box find:@"Level 6"].accessibilityLabel;
    [box tap:buy];
    check(level && ![[box find:@"Level 6"].accessibilityLabel isEqual:level], @"a tap on the button buys a level");
    CGPoint tab = [box middle:@"Arsenal"];
    [box tap:tab];
    check([box find:@"Summon"] != nil && [box find:@"Zoom in"] == nil, @"a tap on a tab opens its page over the battle");
    CGFloat top = [box middle:@"Summon"].y;
    [box drag:@[ pt(180, 560), pt(180, 540), pt(180, 500), pt(180, 460) ] every:0.016];
    [box still];
    UIAccessibilityElement *after = [box find:@"Summon"];
    check(!after || CGRectGetMidY(after.accessibilityFrameInContainerSpace) < top - 60, @"a drag scrolls the panel, and buys nothing");
    [box tap:[box middle:@"Back to the battle"]];
    check([box find:@"Zoom in"] != nil && [box find:@"Summon"] == nil, @"and its close button leads back");

    // Two fingers. Nothing moves in a battle while the clock stands still, so a picture can be compared with itself.
    [box still];
    NSData *whole = [box pixels];
    [box still];
    check([[box pixels] isEqual:whole], @"with the clock stopped the picture stands still");
    [box pinch:2 at:CGPointMake(188, 600)];
    [box still];
    check([[box pixels] isEqual:whole], @"a pinch on the panel does nothing");
    [box pinch:2.5 at:CGPointMake(188, 170)];
    [box pass:0.04];
    [box still];
    NSData *close = [box pixels];
    check(![close isEqual:whole], @"a pinch on the field zooms");
    [box drag:@[ pt(188, 170), pt(170, 150), pt(120, 90) ] every:0.016];
    [box pass:0.04];
    [box still];
    check(![[box pixels] isEqual:close], @"zoomed in, a drag moves the field");
    Finger *finger = [Finger new];
    finger.at = CGPointMake(180, 180);
    [box.surface touchesBegan:[NSSet setWithObject:finger] withEvent:nil];
    [box pinch:0.1 at:CGPointMake(188, 170)];
    [box.surface touchesEnded:[NSSet setWithObject:finger] withEvent:nil];
    [box frames:30];
    check([box find:@"Zoom in"] != nil, @"a pinch takes over from a finger already down");

    // Memory.
    [box pinch:4 at:CGPointMake(188, 170)];
    [box frames:240];
    double full = heap();
    [box.surface slim];
    double slim = heap();
    [box frames:2];
    check(slim < full - 40 && [box pixels], [NSString stringWithFormat:@"a memory warning cuts the heap from %.0f to %.0f MB, and it still draws", full, slim]);

    // Life.
    box.playing = NO;
    NSData *kept = [NSData dataWithContentsOfFile:save];
    check(kept && ![kept isEqual:before], @"leaving the foreground saves");
    NSUInteger asked = box.asked;
    [box frames:30];
    check(box.asked == asked, @"in the background nothing runs or draws");
    [box pass:7200];
    box.playing = YES;
    [box frames:2];
    check([box find:@"Welcome back"] != nil, @"coming back after two hours pays for them");
    [box tap:[box middle:@"Claim"]];
    check([box find:@"Welcome back"] == nil, @"and the pay can be claimed");
    kept = [NSData dataWithContentsOfFile:save];
    [box frames:10];
    [box.surface save];
    check(![[NSData dataWithContentsOfFile:save] isEqual:kept], @"a warning of the end saves");
    for (NSString *file in [NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:nil])
        if ([file hasPrefix:@"damaged"]) check(NO, [@"no save is damaged: " stringByAppendingString:file]);
}

static CGContextRef bitmap(const char *path) {
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:@(path)], NULL);
    CGImageRef image = source ? CGImageSourceCreateImageAtIndex(source, 0, NULL) : NULL;
    if (source) CFRelease(source);
    if (!image) return NULL;
    size_t w = CGImageGetWidth(image), h = CGImageGetHeight(image);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef c = CGBitmapContextCreate(NULL, w, h, 8, w * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextDrawImage(c, CGRectMake(0, 0, (CGFloat)w, (CGFloat)h), image);
    CGImageRelease(image);
    return c;
}

static void same(const char *a, const char *b) {
    CGContextRef x = bitmap(a), y = bitmap(b);
    if (!x || !y || CGBitmapContextGetWidth(x) != CGBitmapContextGetWidth(y) || CGBitmapContextGetHeight(x) != CGBitmapContextGetHeight(y)) {
        check(NO, [NSString stringWithFormat:@"%s and %s have one size", a, b]);
        return;
    }
    const uint8_t *p = CGBitmapContextGetData(x), *q = CGBitmapContextGetData(y);
    size_t w = CGBitmapContextGetWidth(x), h = CGBitmapContextGetHeight(x), off = 0;
    int most = 0;
    for (size_t i = 0; i < w * h; i++) {
        int worst = 0;
        for (int c = 0; c < 3; c++) worst = MAX(worst, abs(p[i * 4 + c] - q[i * 4 + c]));
        if (worst) off++;
        most = MAX(most, worst);
    }
    // Text may differ by a hair between UIKit's and AppKit's fonts; anything that moved would differ by far more.
    check(off * 1000 < w * h, [NSString stringWithFormat:@"%s: %zu of %zu pixels differ, the worst by %d of 255", b, off, w * h, most]);
}

static int byNumber(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

static void report(const char *what, double *ms, size_t n) {
    qsort(ms, n, sizeof *ms, byNumber);
    printf("%s: %zu frames: median %.2f ms, 95%% under %.2f ms, worst %.2f ms\n", what, n, ms[n / 2], ms[n * 95 / 100], ms[n - 1]);
}

/// Both by the clock on the wall and by what the main thread spent, which other programs disturb far less.
static void timeFrames(NSString *folder, CGSize size, NSUInteger n) {
    CFTimeInterval began = CACurrentMediaTime();
    Box *box = [[Box alloc] initWithFolder:folder size:size];
    printf("from nothing to the first picture: %.0f ms\n", (CACurrentMediaTime() - began) * 1000);
    double *wall = calloc(n, sizeof *wall), *cpu = calloc(n, sizeof *cpu);
    size_t kept = 0;
    for (NSUInteger i = 0; i < n * 2; i++) {
        uint64_t t = clock_gettime_nsec_np(CLOCK_UPTIME_RAW), c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID);
        [box frames:1];
        double spent = (double)(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - c) / 1e6;
        double took = (double)(clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - t) / 1e6;
        // The battle steps on every second frame, and the others cost next to nothing.
        if (spent > 0.3 && kept < n) {
            wall[kept] = took;
            cpu[kept++] = spent;
        }
        // No faster than a screen would ask, or the frames would queue for the GPU.
        if (took < 16.6) usleep((useconds_t)((16.6 - took) * 1000));
    }
    if (kept) {
        report("a frame with a battle step, by the wall", wall, kept);
        report("a frame with a battle step, main thread", cpu, kept);
    }
    printf("memory: %.0f MB\n", megabytes());
    free(wall);
    free(cpu);
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        NSString *what = argc > 1 ? @(argv[1]) : @"";
        if ([what isEqual:@"play"] && argc == 3) play(@(argv[2]));
        else if ([what isEqual:@"same"] && argc == 4) same(argv[2], argv[3]);
        else if ([what isEqual:@"time"] && argc == 5) timeFrames(@(argv[2]), sizeOf(argv[3]), (NSUInteger)atoi(argv[4]));
        else if ([what isEqual:@"shot"] && argc == 7) {
            Box *box = [[Box alloc] initWithFolder:@(argv[2]) size:sizeOf(argv[3])];
            if (strcmp(argv[5], "Army")) [box tap:middle([box spoken:@(argv[5])])];
            [box frames:(NSUInteger)atoi(argv[4])];
            check(ui_metal_screenshot(box.surface.renderer, argv[6]), [NSString stringWithFormat:@"%s drawn", argv[6]]);
        } else {
            fprintf(stderr, "see the top of harness.m\n");
            return 2;
        }
    }
    return failures ? 1 : 0;
}
