#import "HFSound.h"
#import "../../game/native/audio_host.h"
#import <AVFAudio/AVFAudio.h>

@implementation HFSound {
    BOOL _taken; // by a call, Siri or an alarm
    BOOL _wasWired; // when the game was last in front
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _others = ^{ return AVAudioSession.sharedInstance.secondaryAudioShouldBeSilencedHint; };
    _wired = ^{
        for (AVAudioSessionPortDescription *port in AVAudioSession.sharedInstance.currentRoute.outputs)
            if (![port.portType isEqual:AVAudioSessionPortBuiltInSpeaker]) return YES;
        return NO;
    };
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(heard:) name:AVAudioSessionInterruptionNotification object:nil];
    [center addObserver:self selector:@selector(heard:) name:AVAudioSessionRouteChangeNotification object:nil];
    [center addObserver:self selector:@selector(heard:) name:AVAudioSessionSilenceSecondaryAudioHintNotification object:nil];
    [center addObserver:self selector:@selector(heard:) name:AVAudioSessionMediaServicesWereResetNotification object:nil];
    return self;
}

- (BOOL)on { return _front && !_taken; }

- (void)setFront:(BOOL)front {
    if (_front && !front) _wasWired = _wired();
    _front = front;
    if (front) {
        // The end of an interruption isn't always announced, and nothing is announced to an app in the background.
        _taken = NO;
        // Nor are headphones that came or went meanwhile, so the phone is asked. Pulled ones stay pulled.
        BOOL wired = _wired();
        _unplugged = !wired && (_unplugged || _wasWired);
        _wasWired = wired;
        _guest = _others();
    }
    if (_changed) _changed();
}

// The system sends some of these from threads of its own.
- (void)heard:(NSNotification *)note {
    if (NSThread.isMainThread) [self take:note];
    else dispatch_async(dispatch_get_main_queue(), ^{ [self take:note]; });
}

- (void)take:(NSNotification *)note {
    if ([note.name isEqual:AVAudioSessionInterruptionNotification]) {
        if ([note.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] == AVAudioSessionInterruptionTypeBegan) _taken = YES;
        // Without the word to resume, the player chose something else: silent until they come back to the game.
        else if ([note.userInfo[AVAudioSessionInterruptionOptionKey] unsignedIntegerValue] & AVAudioSessionInterruptionOptionShouldResume) {
            _taken = NO;
            horde_audio_renew();
        }
    } else if ([note.name isEqual:AVAudioSessionRouteChangeNotification]) {
        NSUInteger why = [note.userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue];
        if (why == AVAudioSessionRouteChangeReasonOldDeviceUnavailable) _unplugged = YES;
        else if (why == AVAudioSessionRouteChangeReasonNewDeviceAvailable) _unplugged = NO;
        else return;
    } else if ([note.name isEqual:AVAudioSessionSilenceSecondaryAudioHintNotification]) {
        _guest = [note.userInfo[AVAudioSessionSilenceSecondaryAudioHintTypeKey] unsignedIntegerValue] == AVAudioSessionSilenceSecondaryAudioHintTypeBegin;
    } else {
        // The system's audio server died, and every device opened before is dead with it. A call goes on regardless.
        horde_audio_renew();
    }
    if (_changed) _changed();
}

@end
