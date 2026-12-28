#import <Foundation/Foundation.h>

/// What the phone and the player's other apps want of our sound. It never opens the device: game/native/audio_host.m
/// does that, with an ambient session, and lets it go whenever nothing is to be heard. Main thread only.
@interface HFSound : NSObject
/// The game is in front. Coming back to it ends whatever kept it silent.
@property(nonatomic) BOOL front;
/// Called after any of the rest may have changed.
@property(nonatomic, copy) void (^changed)(void);

/// The player can listen now: in front, and no call or alarm has taken the speaker.
@property(nonatomic, readonly) BOOL on;
/// Another app plays something that the player chose to hear.
@property(nonatomic, readonly) BOOL guest;
/// The headphones were pulled out, and the whole train would hear the game.
@property(nonatomic, readonly) BOOL unplugged;

/// Whether another app is playing; the harness has its own answer.
@property(nonatomic, copy) BOOL (^others)(void);
@end
