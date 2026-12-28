#import "HFSound.h"
#import "HFSurface.h"
#import "ui_abi.h"

/// What the harness reaches into. The app itself never sets any of it.
@interface HFSurface ()
/// Tells the time instead of the system's clocks, so that a run can be repeated.
@property(nonatomic, copy) HFMoment (^clock)(void);
@property(nonatomic, readonly) UiMetal *renderer;
@property(nonatomic, readonly) HFSound *sound;
- (void)tick:(CADisplayLink *)link;
- (void)pinch:(UIPinchGestureRecognizer *)pinch;
@end
