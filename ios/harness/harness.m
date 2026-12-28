// Plays the iPhone app's own view on this Mac, without a window, a phone or a simulator: the same Objective-C, the
// same exported entry points and the same Metal renderer, built for Mac Catalyst. `harness.sh` runs it.
//
//   harness play FOLDER            fingers, pinches, the life cycle and memory, on the save in FOLDER
//   harness hear FOLDER            the life of the sound, with a pretend device: this program can't make a noise
//   harness shot FOLDER WxH N TAB OUT.png    the picture after N frames, with nobody touching anything but a tab
//   harness same A.png B.png       how far two pictures are apart
//   harness time FOLDER WxH N      what N battle steps cost
#import "HFSurface+Test.h"
#import "audio_host.h"
#import <AVFAudio/AVFAudio.h>
#import <ImageIO/ImageIO.h>
#import <mach/mach.h>
#import <malloc/malloc.h>
#include <pthread.h>
#include <stdatomic.h>

// game.SAMPLE_NOW + 20 and one frame of game/offscreen.blood, so that both hosts see the same time.
static const int64_t kStart = 1750000020ll * 1000000000ll;
static const uint64_t kFrame = 16666667;

static int failures;
static void check(BOOL ok, NSString *what) {
    printf("%s  %s\n", ok ? "ok  " : "FAIL", what.UTF8String);
    if (!ok) failures++;
}

// The pretend device, in place of game/native/audio_host.m. It takes sound at the pace of a real one and counts.
static _Atomic int waits, pushes, loud, rests, renewals;
static _Atomic uint64_t made; // the CPU time that the recordings took, once they are done

int32_t horde_audio_wait(void) {
    waits++;
    usleep(10000);
    return 480;
}
void horde_audio_push(const float *lr, size_t n) {
    pushes++;
    for (size_t i = 0; i < n; i++)
        if (fabsf(lr[i]) > 0.001f) {
            loud++;
            break;
        }
}
void horde_audio_rest(void) { rests++; }
void horde_audio_renew(void) { renewals++; }
static void thread_ends(void *unused) {
    (void)unused;
    made = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID);
}
void horde_audio_yield(void) {
    // As on the phone.
    pthread_set_qos_class_self_np(QOS_CLASS_UTILITY, 0);
    pthread_key_t key;
    pthread_key_create(&key, thread_ends);
    pthread_setspecific(key, "recorder");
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
    _surface.sound.others = ^{ return NO; };
    _surface.sound.wired = ^{ return NO; };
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
        if (e.accessibilityTraits & UIAccessibilityTraitButton && [e.accessibilityLabel hasPrefix:@"Buy 1 level of Warrior"])
            buy = middle(e);
    check(first && buy.x > 0, @"VoiceOver finds the first unit and its button");
    NSString *level = [box find:@"Warrior, Level"].accessibilityLabel;
    [box tap:buy];
    check(level && ![[box find:@"Warrior, Level"].accessibilityLabel isEqual:level], @"a tap on the button buys a level");
    CGPoint tab = [box middle:@"Arsenal"];
    [box tap:tab];
    check([box find:@"Warrior. "] != nil, @"the Arsenal begins with the troops");
    [box tap:[box middle:@"Show skills"]];
    check([box find:@"Summon"] != nil && [box find:@"Battlefield"] == nil, @"a tap on a tab opens its page over the battle");
    [box tap:[box middle:@"Prestige"]];
    CGFloat top = [box middle:@"Prestige for"].y;
    [box drag:@[ pt(180, 560), pt(180, 540), pt(180, 500), pt(180, 460) ] every:0.016];
    [box still];
    UIAccessibilityElement *after = [box find:@"Prestige for"];
    check(!after || CGRectGetMidY(after.accessibilityFrameInContainerSpace) < top - 60, @"a drag scrolls the panel, and buys nothing");
    [box tap:[box middle:@"Back to the battle"]];
    check([box find:@"Battlefield"] != nil && [box find:@"Prestige for"] == nil, @"and its close button leads back");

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
    check([box find:@"Zoom"] == nil && [box find:@"Show the whole field"] != nil, @"there is a way out of the zoom, and no zoom buttons");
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
    check([box find:@"Show the whole field"] == nil, @"a pinch takes over from a finger already down");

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

static void tell(NSNotificationName name, NSDictionary *info) {
    [NSNotificationCenter.defaultCenter postNotificationName:name object:nil userInfo:info];
}

/// Plays on until something happens, for twenty seconds at most.
static BOOL comes(Box *box, BOOL (^happened)(void)) {
    for (int i = 0; i < 1200 && !happened(); i++) {
        [box frames:1];
        usleep(16000);
    }
    return happened();
}

/// Whether the device is let go of, and nothing asks for it again.
static BOOL silent(Box *box, int rested) {
    if (!comes(box, ^{ return (BOOL)(rests > rested); })) return NO;
    int before = pushes + waits;
    for (int i = 0; i < 40; i++) {
        [box frames:1];
        usleep(16000);
    }
    return pushes + waits == before;
}

static BOOL sounds(Box *box) {
    int before = loud;
    return comes(box, ^{ return (BOOL)(loud > before + 5); });
}

static void hear(NSString *folder) {
    double empty = heap();
    __weak HFSurface *gone;
    @autoreleasepool {
        Box *box = [[Box alloc] initWithFolder:folder size:CGSizeMake(375, 667)];
        gone = box.surface;
        usleep(300000);
        check([box pixels] && !waits && !made, @"the first picture is there before any sound is made");
        check(sounds(box), @"then the game is heard");
        CFTimeInterval from = CACurrentMediaTime();
        check(comes(box, ^{ return (BOOL)(made > 0); }), @"all the recordings are made");
        printf("      %.1f s of CPU on the recorder's thread, %.0f s after the first sound\n", (double)made / 1e9, CACurrentMediaTime() - from);
        double full = heap();
        [box.surface slim];
        printf("      heap: %.0f MB with the whole field in view and all recordings, %.0f MB after a memory warning, %.0f MB before the game\n", full, heap(), empty);

        int rested = rests;
        tell(AVAudioSessionInterruptionNotification, @{AVAudioSessionInterruptionTypeKey: @(AVAudioSessionInterruptionTypeBegan)});
        check(silent(box, rested), @"a call takes the speaker, and the game goes on without it");
        tell(AVAudioSessionInterruptionNotification, @{AVAudioSessionInterruptionTypeKey: @(AVAudioSessionInterruptionTypeEnded),
            AVAudioSessionInterruptionOptionKey: @(AVAudioSessionInterruptionOptionShouldResume)});
        check(sounds(box) && renewals == 1, @"after the call it is heard again, from a new device");

        rested = rests;
        tell(AVAudioSessionInterruptionNotification, @{AVAudioSessionInterruptionTypeKey: @(AVAudioSessionInterruptionTypeBegan)});
        check(silent(box, rested), @"another interruption silences it");
        tell(AVAudioSessionInterruptionNotification, @{AVAudioSessionInterruptionTypeKey: @(AVAudioSessionInterruptionTypeEnded)});
        [box frames:10];
        int still = pushes + waits;
        [box frames:30];
        check(pushes + waits == still, @"one that ends without leave to resume keeps it silent");
        box.playing = NO;
        box.playing = YES;
        check(sounds(box), @"until the player comes back to the game");

        rested = rests;
        box.playing = NO;
        // Without a tick from anyone: the fade alone takes half a second.
        for (int i = 0; i < 300 && rests == rested; i++) usleep(10000);
        int before = pushes + waits;
        usleep(300000);
        check(rests > rested && pushes + waits == before, @"out of sight the device is let go");
        tell(AVAudioSessionInterruptionNotification, @{AVAudioSessionInterruptionTypeKey: @(AVAudioSessionInterruptionTypeEnded),
            AVAudioSessionInterruptionOptionKey: @(AVAudioSessionInterruptionOptionShouldResume)});
        usleep(300000);
        check(pushes + waits == before, @"and the end of a call doesn't bring it back there");
        box.playing = YES;
        check(sounds(box), @"back in front it is heard again");

        rested = rests;
        tell(AVAudioSessionRouteChangeNotification, @{AVAudioSessionRouteChangeReasonKey: @(AVAudioSessionRouteChangeReasonOldDeviceUnavailable)});
        check(silent(box, rested), @"pulled headphones silence it");
        box.playing = NO;
        box.playing = YES;
        [box frames:10];
        still = pushes + waits;
        [box frames:30];
        check(pushes + waits == still, @"and still do after leaving and coming back");
        tell(AVAudioSessionRouteChangeNotification, @{AVAudioSessionRouteChangeReasonKey: @(AVAudioSessionRouteChangeReasonNewDeviceAvailable)});
        check(sounds(box), @"and headphones bring it back");
        box.surface.sound.wired = ^{ return YES; };
        box.playing = NO;
        box.surface.sound.wired = ^{ return NO; };
        box.playing = YES;
        [box frames:10];
        usleep(800000); // the fade
        still = pushes + waits;
        [box frames:30];
        check(box.surface.sound.unplugged && pushes + waits == still, @"headphones pulled while it was out of sight silence it too");
        box.playing = NO;
        box.surface.sound.wired = ^{ return YES; };
        box.playing = YES;
        check(sounds(box), @"and plugged in out of sight they bring it back");

        tell(AVAudioSessionSilenceSecondaryAudioHintNotification, @{AVAudioSessionSilenceSecondaryAudioHintTypeKey: @(AVAudioSessionSilenceSecondaryAudioHintTypeBegin)});
        check(box.surface.sound.guest && sounds(box), @"beside a podcast the effects are still heard");
        dispatch_sync(dispatch_get_global_queue(0, 0), ^{ tell(AVAudioSessionMediaServicesWereResetNotification, nil); });
        [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
        check(renewals == 3 && sounds(box), @"when the audio server dies, a new device is asked for");
        rested = rests;
        tell(AVAudioSessionInterruptionNotification, @{AVAudioSessionInterruptionTypeKey: @(AVAudioSessionInterruptionTypeBegan)});
        check(silent(box, rested), @"a call silences the new one too");
        tell(AVAudioSessionMediaServicesWereResetNotification, nil);
        [box frames:10];
        still = pushes + waits;
        [box frames:30];
        check(!box.surface.sound.on && pushes + waits == still, @"and the audio server dying in a call doesn't end the call");
        // UIKit keeps a view alive in places of its own, so take it down by hand.
        [box.surface removeFromSuperview];
    }
    int before = pushes + waits;
    usleep(300000);
    check(!gone && pushes + waits == before, @"closing the game ends its threads");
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
    // The gear is a system symbol, which UIKit and AppKit place a hair apart; anything that moved would differ by far more.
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
        else if ([what isEqual:@"hear"] && argc == 3) hear(@(argv[2]));
        else if ([what isEqual:@"same"] && argc == 4) same(argv[2], argv[3]);
        else if ([what isEqual:@"time"] && argc == 5) timeFrames(@(argv[2]), sizeOf(argv[3]), (NSUInteger)atoi(argv[4]));
        else if ([what isEqual:@"shot"] && argc == 7) {
            Box *box = [[Box alloc] initWithFolder:@(argv[2]) size:sizeOf(argv[3])];
            if (strcmp(argv[5], "Battle")) [box tap:middle([box spoken:@(argv[5])])];
            [box frames:(NSUInteger)atoi(argv[4])];
            check(ui_metal_screenshot(box.surface.renderer, argv[6]), [NSString stringWithFormat:@"%s drawn", argv[6]]);
        } else {
            fprintf(stderr, "see the top of harness.m\n");
            return 2;
        }
    }
    return failures ? 1 : 0;
}
