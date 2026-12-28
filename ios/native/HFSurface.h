#import <UIKit/UIKit.h>

/// One moment, by the clocks that the game asks about.
typedef struct {
    uint64_t steady; // nanoseconds that only go forward
    int64_t wall;    // nanoseconds since 1970
    int64_t zone;    // seconds ahead of UTC
} HFMoment;

/// The game on the glass. Blood lays out and draws everything; this hands it touches, ticks and the time, and
/// its frames to the GPU. Main thread only, and one at a time.
@interface HFSurface : UIView
- (instancetype)initWithSaveFolder:(NSURL *)folder;
/// In front, lit and running. Setting it to NO saves the game and stops all drawing.
@property(nonatomic) BOOL playing;
/// Saves now, for the system is about to end the app.
- (void)save;
/// Gives back the memory that can be made again.
- (void)slim;
@end
