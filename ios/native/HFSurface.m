// Grown from Blood's own ui/ios/BloodViewController.m (MIT, © Anomaly). It leaves out the keyboard, for the game
// has no text fields, and adds pictures, a pinch, a fling and the game's life cycle.
#import "HFSurface.h"
#import "HFSound.h"
#import "HordeFlood.h"
#import "HFSurface+Test.h"
#import "ui_abi.h"
#import <QuartzCore/QuartzCore.h>
#import <malloc/malloc.h>

// ui.engine.HostEvent on the wire. The rest are UI_EV_* in ui_host_abi.h.
enum { Tick = 1, Resize, Move, Down, Up, Scroll };

// A finger that wanders this far, in points, is not pressing a button any more.
static const CGFloat kSlop = 7;
// How a flung panel slows down, each second, and the speed at which it stands still, in points a second.
static const double kDrag = 2.0, kStill = 12;
// Screen readers don't need sixty updates a second, and each makes many strings.
static const CFTimeInterval kSpeakEvery = 0.25;

static int32_t fixed(CGFloat x) { return (int32_t)lrint(x * 16); }

@interface HFElement : UIAccessibilityElement
@property(nonatomic) uint64_t node;
@end

@interface HFSurface ()
- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b;
@end

@implementation HFSurface {
    NSURL *_folder;
    uint64_t _phone;
    HFSound *_sound;
    UiMetal *_renderer;
    CADisplayLink *_link;
    CGSize _size;
    CGFloat _scale;
    BOOL _painted; // the root's colour has been carried past the safe area

    __weak UITouch *_finger;
    CGPoint _origin, _previous;
    CFTimeInterval _movedAt;
    BOOL _dragging, _scrolling;
    double _speed; // of a scrolling panel, in points a second

    NSDictionary<NSNumber *, HFElement *> *_elements;
    CFTimeInterval _spokeAt;
}

// The surface that Blood is drawing to right now. Its number is only good during a call.
static HFSurface *current;

static HFSurface *surface(uint64_t host) { return NSThread.isMainThread && current && current->_phone == host ? current : nil; }

#pragma mark - What Blood asks of its host

float blood_ui_measure_text(uint64_t host, const uint8_t *text, uint64_t len, float size, uint64_t weight,
                            const uint8_t *family, uint64_t family_len) {
    HFSurface *s = surface(host);
    return s ? ui_metal_measure_text(s->_renderer, text, len, size, (uint32_t)weight, family, family_len) : 0;
}

uint64_t blood_ui_font_metrics(uint64_t host, float size, uint64_t face, float *out, uint64_t cap) {
    HFSurface *s = surface(host);
    float m[4] = {0};
    if (!s || !out || cap < 4 || face > UINT32_MAX || !ui_metal_font_metrics(s->_renderer, size, (uint32_t)face, m)) return 0;
    memcpy(out, m, sizeof m);
    return 4;
}

uint64_t blood_ui_image(uint64_t host, uint64_t image, const uint8_t *rgba, uint64_t len, uint64_t w, uint64_t h) {
    HFSurface *s = surface(host);
    if (!s || image > UINT32_MAX || w > UINT32_MAX || h > UINT32_MAX) return 0;
    return ui_metal_upload_image(s->_renderer, (uint32_t)image, rgba, len, (uint32_t)w, (uint32_t)h);
}

uint64_t blood_ui_present_frame(uint64_t host, const QuadInst *quads, uint64_t nq, const TriInst *tris, uint64_t nt,
                                const IconRun *icons, uint64_t ni, const TextRun *runs, uint64_t nr,
                                const uint8_t *text, uint64_t nb, const StrokeInst *lines, uint64_t nl,
                                const ImageInst *images, uint64_t nm, const ClipRect *clips, uint64_t nc,
                                uint64_t flags, uint64_t sidebar) {
    (void)flags;
    HFSurface *s = surface(host);
    if (!s || sidebar || (nq | nt | ni | nr | nl | nm | nc) > UINT32_MAX) return 0;
    if (!s->_painted && nq && quads[0].fill[3] == 1) {
        // The first quad is the root's, in linear sRGB. Around the safe area the window goes on in its colour.
        CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceLinearSRGB);
        CGColorRef color = CGColorCreate(space, (CGFloat[]){quads[0].fill[0], quads[0].fill[1], quads[0].fill[2], 1});
        s.superview.backgroundColor = [UIColor colorWithCGColor:color];
        CGColorRelease(color);
        CGColorSpaceRelease(space);
        s->_painted = YES;
    }
    return ui_metal_render_frame(s->_renderer, quads, (uint32_t)nq, tris, (uint32_t)nt, icons, (uint32_t)ni, runs, (uint32_t)nr,
                                 text, nb, lines, (uint32_t)nl, images, (uint32_t)nm, clips, (uint32_t)nc, 0, 0);
}

static NSString *span(const uint8_t *text, uint64_t len, uint32_t at, uint32_t n) {
    if (!n || at > len || n > len - at) return nil;
    return [[NSString alloc] initWithBytes:text + at length:n encoding:NSUTF8StringEncoding];
}

static UIAccessibilityTraits traits(const UiA11yNode *node) {
    BOOL button = node->role == UI_A11Y_ROLE_BUTTON || node->role == UI_A11Y_ROLE_SWITCH;
    UIAccessibilityTraits t = button ? UIAccessibilityTraitButton : UIAccessibilityTraitStaticText;
    if (node->flags & UI_A11Y_FLAG_DISABLED) t |= UIAccessibilityTraitNotEnabled;
    if (node->flags & (UI_A11Y_FLAG_SELECTED | UI_A11Y_FLAG_CHECKED)) t |= UIAccessibilityTraitSelected;
    return t;
}

uint64_t blood_ui_a11y_update(uint64_t host, const UiA11yNode *nodes, uint64_t count, const uint64_t *removed, uint64_t nremoved,
                              const uint8_t *text, uint64_t len, uint64_t focus, uint64_t focus_changed) {
    (void)removed, (void)nremoved, (void)focus, (void)focus_changed;
    HFSurface *s = surface(host);
    if (!s || (count && !nodes) || (len && !text)) return 0;
    CFTimeInterval now = CACurrentMediaTime();
    if (now - s->_spokeAt < kSpeakEvery) return 1;
    s->_spokeAt = now;
    NSMutableArray *order = [NSMutableArray arrayWithCapacity:count];
    NSMutableDictionary *next = [NSMutableDictionary dictionaryWithCapacity:count];
    BOOL changed = s->_elements.count != count;
    for (uint64_t i = 0; i < count; i++) {
        const UiA11yNode *node = &nodes[i];
        HFElement *e = s->_elements[@(node->id)];
        if (!e) {
            e = [[HFElement alloc] initWithAccessibilityContainer:s];
            e.node = node->id;
            changed = YES;
        }
        e.accessibilityLabel = span(text, len, node->label_at, node->label_len);
        e.accessibilityValue = span(text, len, node->value_at, node->value_len);
        e.accessibilityTraits = traits(node);
        e.accessibilityFrameInContainerSpace = CGRectMake(node->x, node->y, node->w, node->h);
        next[@(node->id)] = e;
        [order addObject:e];
    }
    s->_elements = next;
    s.accessibilityElements = order;
    if (changed) UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, nil);
    return 1;
}

#pragma mark - Life

+ (Class)layerClass { return CAMetalLayer.class; }

- (instancetype)initWithSaveFolder:(NSURL *)folder {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _folder = folder;
    self.multipleTouchEnabled = YES;
    _sound = [HFSound new];
    __weak HFSurface *weak = self;
    _sound.changed = ^{ [weak tune]; };
    UIPinchGestureRecognizer *pinch = [[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(pinch:)];
    [self addGestureRecognizer:pinch];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(powerChanged:)
                                               name:NSProcessInfoPowerStateDidChangeNotification object:nil];
    return self;
}

- (void)dealloc {
    [_link invalidate];
    if (_phone) hf_close(_phone);
    if (_renderer) ui_metal_destroy(_renderer);
}

- (HFSound *)sound { return _sound; }

- (UiMetal *)renderer { return _renderer; }

- (HFMoment)moment {
    if (_clock) return _clock();
    return (HFMoment){
        .steady = clock_gettime_nsec_np(CLOCK_UPTIME_RAW),
        .wall = (int64_t)clock_gettime_nsec_np(CLOCK_REALTIME),
        .zone = NSTimeZone.localTimeZone.secondsFromGMT,
    };
}

- (void)setPlaying:(BOOL)playing {
    if (_playing == playing) return;
    _sound.front = playing;
    if (!playing) {
        [self letGo];
        _speed = 0;
        [self save];
    }
    _playing = playing;
    _link.paused = !playing;
    // The next frame pays for the time away, and a new size is only looked at while playing.
    if (playing) [self setNeedsLayout];
}

/// Passes on what the phone says about sound.
- (void)tune {
    if (!_phone) return;
    hf_sound(_phone, (_sound.on ? 1u : 0) | (_sound.guest ? 2u : 0) | (_sound.unplugged ? 4u : 0));
    [self check];
}

- (void)save {
    if (!_phone) return;
    HFMoment at = [self moment];
    hf_leave(_phone, at.steady, at.wall, at.zone);
    [self check];
}

- (void)slim {
    if (!_phone) return;
    hf_slim(_phone);
    [self check];
    // `free` keeps large blocks at hand for the next `malloc`. Now the system wants them more.
    malloc_zone_pressure_relief(NULL, 0);
}

/// Blood stops a call that breaks a rule. The game is in pieces then, and the save is at most seconds old, so the
/// honest thing is to end with a crash report rather than to stand still.
- (void)check {
    if (!blood_last_trap_code()) return;
    NSLog(@"Horde Flood stopped: %s", blood_last_trap_msg());
    abort();
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [_link invalidate];
    _link = nil;
    if (!self.window) return;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    _link.paused = !_playing;
    [self pace];
    // Common modes: a finger on the glass must not stop the battle.
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

/// A battle moves 30 times a second. The frames between are for scrolling and buttons, and the first to go when
/// the battery is low.
- (void)pace {
    float rate = NSProcessInfo.processInfo.lowPowerModeEnabled ? 30 : 60;
    _link.preferredFrameRateRange = CAFrameRateRangeMake(rate, rate, rate);
}

- (void)powerChanged:(NSNotification *)note {
    (void)note;
    dispatch_async(dispatch_get_main_queue(), ^{ [self pace]; });
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = CGSizeMake(floor(self.bounds.size.width), floor(self.bounds.size.height));
    CGFloat scale = self.traitCollection.displayScale;
    if (!_playing || size.width < 1 || size.height < 1 || scale <= 0) return;
    if (_renderer && CGSizeEqualToSize(_size, size) && _scale == scale) return;
    [self letGo];
    if (!_phone) {
        const char *folder = _folder.fileSystemRepresentation;
        HFMoment at = [self moment];
        _phone = hf_open((const uint8_t *)folder, strlen(folder), at.steady, at.wall, at.zone);
        [self check];
        [self tune];
    }
    if (_renderer) ui_metal_resize(_renderer, (uint32_t)size.width, (uint32_t)size.height, (float)scale);
    else _renderer = ui_metal_create((__bridge void *)self.layer, (uint32_t)size.width, (uint32_t)size.height, (float)scale, false);
    if (!_renderer) {
        NSLog(@"Horde Flood can't use Metal");
        return;
    }
    _size = size;
    _scale = scale;
    _painted = NO;
    [self send:Resize mods:0 a:fixed(size.width) b:fixed(size.height)];
}

- (void)tick:(CADisplayLink *)link {
    if (_speed != 0 && !_finger) {
        double dt = link ? link.targetTimestamp - link.timestamp : 1.0 / 60;
        [self scroll:_speed * dt];
        _speed *= exp(-kDrag * dt);
        if (fabs(_speed) < kStill) _speed = 0;
    }
    [self send:Tick mods:0 a:0 b:0];
}

/// Hands Blood one event. True while a finger drags something.
- (BOOL)send:(uint32_t)kind mods:(uint32_t)mods a:(int32_t)a b:(int32_t)b {
    if (!_playing || !_phone || !_renderer || current) return NO;
    HFMoment at = [self moment];
    current = self;
    BOOL dragging = hf_event(_phone, kind, mods, a, b, at.steady, at.wall, at.zone);
    current = nil;
    [self check];
    return dragging;
}

#pragma mark - Fingers

- (BOOL)point:(uint32_t)kind at:(CGPoint)p { return [self send:kind mods:0 a:fixed(p.x) b:fixed(p.y)]; }

- (void)scroll:(CGFloat)dy { [self send:Scroll mods:0 a:0 b:fixed(dy)]; }

/// Forgets the finger, and takes back whatever it was pressing.
- (void)letGo {
    if (!_finger) return;
    _finger = nil;
    [self point:UI_EV_BLUR at:_origin];
}

// Two fingers zoom, wherever they are on the field. UIKit takes the first finger away when it sees a pinch.
- (void)pinch:(UIPinchGestureRecognizer *)pinch {
    if (_playing && _phone && pinch.numberOfTouches >= 2 && pinch.state != UIGestureRecognizerStateEnded) {
        [self letGo];
        CGPoint p = [pinch locationInView:self];
        hf_pinch(_phone, (float)p.x, (float)p.y, (float)pinch.scale);
        [self check];
    }
    pinch.scale = 1;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    if (_finger) return;
    _finger = touches.anyObject;
    _origin = _previous = [_finger locationInView:self];
    _movedAt = _finger.timestamp;
    _speed = 0;
    _scrolling = NO;
    _dragging = [self point:Down at:_origin];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    UITouch *finger = _finger;
    if (!finger || ![touches containsObject:finger]) return;
    CGPoint p = [finger locationInView:self];
    if (_dragging) {
        [self point:Move at:p];
        return;
    }
    if (!_scrolling) {
        if (hypot(p.x - _origin.x, p.y - _origin.y) <= kSlop) return;
        _scrolling = YES;
        [self point:UI_EV_BLUR at:_origin];
    }
    CGFloat dy = p.y - _previous.y;
    CFTimeInterval dt = finger.timestamp - _movedAt;
    if (dt > 0) _speed = 0.6 * dy / dt + 0.4 * _speed;
    _previous = p;
    _movedAt = finger.timestamp;
    [self scroll:dy];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *finger = _finger;
    if (!finger || ![touches containsObject:finger]) return;
    BOOL rested = finger.timestamp - _movedAt > 0.1;
    [self touchesMoved:touches withEvent:event];
    _finger = nil;
    // A finger that rested before it left throws nothing.
    if (!_scrolling || rested) _speed = 0;
    if (!_scrolling) [self point:Up at:[finger locationInView:self]];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    if (_finger && [touches containsObject:_finger]) [self letGo];
}

- (BOOL)accessibilityScroll:(UIAccessibilityScrollDirection)direction {
    if (direction != UIAccessibilityScrollDirectionDown && direction != UIAccessibilityScrollDirectionUp) return NO;
    [self point:Move at:CGPointMake(_size.width / 2, _size.height * 0.8)];
    [self scroll:_size.height / 4 * (direction == UIAccessibilityScrollDirectionDown ? -1 : 1)];
    UIAccessibilityPostNotification(UIAccessibilityPageScrolledNotification, nil);
    return YES;
}

@end

@implementation HFElement

- (BOOL)accessibilityActivate {
    if (!(self.accessibilityTraits & UIAccessibilityTraitButton)) return NO;
    [(HFSurface *)self.accessibilityContainer send:UI_EV_A11Y_ACTION mods:UI_A11Y_ACT_PRESS a:(int32_t)_node b:(int32_t)(_node >> 32)];
    return YES;
}

@end
