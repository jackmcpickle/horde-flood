// Blood mixes on a thread of its own and pushes frames into a ring; the system's audio thread only copies them out,
// and neither ever waits for the other. The same file serves macOS and iOS. Elsewhere it says so and nothing plays.
//
// An iOS app links AudioToolbox and AVFAudio; the options below ask for them. The session is ambient: it keeps
// quiet when the phone is set to silent, and leaves the player's own music playing.
#include "audio_host.h"
#ifdef __APPLE__
#include <AudioToolbox/AudioToolbox.h>
#include <TargetConditionals.h>
#include <pthread.h>
#include <stdatomic.h>
#include <string.h>
#include <time.h>
#if TARGET_OS_IPHONE
#import <AVFAudio/AVFAudio.h>
__asm__(".linker_option \"-framework\", \"AVFAudio\"");
__asm__(".linker_option \"-framework\", \"AudioToolbox\"");
#define OUTPUT kAudioUnitSubType_RemoteIO
#else
// Follows the system's choice of output by itself.
#define OUTPUT kAudioUnitSubType_DefaultOutput
#endif

enum { RATE = 48000, FRAMES = 16384, MASK = FRAMES - 1, MOST = 4096 };

static float ring[FRAMES * 2];
// Frames ever written and ever read. Only the mixing thread writes the first, only the audio thread the second,
// except while no unit runs, when the mixing thread has both.
static _Atomic uint64_t written, taken;
// The biggest helping the device has asked for: slow ones, such as Bluetooth, need more in hand.
static _Atomic uint32_t helping;
static float last[2];  // the audio thread's own, to run dry without a click

// The audio thread: no locks, no memory, no calls into the system.
static OSStatus feed(void *ctx, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *when, UInt32 bus, UInt32 n,
                     AudioBufferList *io) {
    (void)ctx, (void)flags, (void)when, (void)bus;
    if (io->mNumberBuffers != 1 || !io->mBuffers[0].mData) return noErr;
    float *out = io->mBuffers[0].mData;
    uint64_t at = atomic_load_explicit(&taken, memory_order_relaxed);
    uint64_t have = atomic_load_explicit(&written, memory_order_acquire) - at;
    uint32_t get = have < n ? (uint32_t)have : n;
    for (uint32_t i = 0; i < get * 2; i++) out[i] = ring[(at * 2 + i) & (FRAMES * 2 - 1)];
    if (get) memcpy(last, out + get * 2 - 2, sizeof last);
    for (uint32_t i = get; i < n; i++) {
        out[i * 2] = last[0] *= 0.98f;
        out[i * 2 + 1] = last[1] *= 0.98f;
    }
    if (n > atomic_load_explicit(&helping, memory_order_relaxed)) atomic_store_explicit(&helping, n, memory_order_relaxed);
    atomic_store_explicit(&taken, at + get, memory_order_release);
    return noErr;
}

// Everything below belongs to the mixing thread.
static AudioUnit unit;
static double moved_at, retry_at, idle_at;
static uint64_t moved_to;
static _Atomic int lost;  // set by any thread

static double now(void) { return (double)clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-9; }

static void stop(void) {
    if (!unit) return;
    AudioOutputUnitStop(unit);
    AudioUnitUninitialize(unit);
    AudioComponentInstanceDispose(unit);
    unit = NULL;
}

static int start(void) {
#if TARGET_OS_IPHONE
    AVAudioSession *session = [AVAudioSession sharedInstance];
    // During a call this fails, and the next try comes two seconds later.
    if (![session setCategory:AVAudioSessionCategoryAmbient error:nil] || ![session setActive:YES error:nil]) return 0;
#endif
    AudioComponentDescription want = {kAudioUnitType_Output, OUTPUT, kAudioUnitManufacturer_Apple, 0, 0};
    AudioComponent found = AudioComponentFindNext(NULL, &want);
    if (!found || AudioComponentInstanceNew(found, &unit)) {
        unit = NULL;
        return 0;
    }
    AudioStreamBasicDescription f = {RATE, kAudioFormatLinearPCM, kAudioFormatFlagsNativeFloatPacked, 8, 1, 8, 2, 32, 0};
    AURenderCallbackStruct call = {feed, NULL};
    UInt32 most = MOST;
    OSStatus bad = AudioUnitSetProperty(unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &f, sizeof f);
    if (!bad) bad = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &call, sizeof call);
    if (!bad) bad = AudioUnitSetProperty(unit, kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitScope_Global, 0, &most, sizeof most);
    if (!bad) bad = AudioUnitInitialize(unit);
    atomic_store(&helping, 0);
    if (!bad) bad = AudioOutputUnitStart(unit);
    if (bad) stop();
    return !bad;
}

// Opens the device, or starts over when it has gone quiet: unplugged, asleep, stuck, or taken by a phone call.
static void tend(double t) {
    if (atomic_exchange(&lost, 0)) {
        stop();
        retry_at = 0;
    }
    if (unit) {
        uint64_t at = atomic_load_explicit(&taken, memory_order_acquire);
        if (at != moved_to) {
            moved_to = at;
            moved_at = t;
        } else if (t - moved_at > 1.0) {
            stop();
            retry_at = t + 0.5;
            idle_at = t;
        }
    } else if (t >= retry_at) {
        if (start()) {
            moved_at = now();
            moved_to = atomic_load(&taken);
        } else {
            retry_at = now() + 2.0;
        }
        idle_at = now();
    }
}

int32_t horde_audio_wait(void) {
    static int known;
    if (!known) {
        known = 1;
        pthread_setname_np("sound");
        pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    }
    // Comes back at least every 50 ms, so that the game can always end this thread.
    for (int naps = 0; naps < 25; naps++) {
        double t = now();
        tend(t);
        if (!unit) {
            // Nobody is listening, but the band keeps time.
            uint64_t due = t > idle_at ? (uint64_t)((t - idle_at) * RATE) : 0;
            uint64_t have = atomic_load(&written) - atomic_load(&taken);
            atomic_fetch_add(&taken, due < have ? due : have);
            idle_at = t;
        }
        uint32_t ask = atomic_load_explicit(&helping, memory_order_relaxed);
        uint64_t keep = ask + ask / 2 + 768;
        uint64_t have = atomic_load_explicit(&written, memory_order_relaxed) - atomic_load_explicit(&taken, memory_order_acquire);
        if (have < keep) return (int32_t)(keep - have);
        nanosleep(&(struct timespec){0, 2000000}, NULL);
    }
    return 0;
}

void horde_audio_push(const float *lr, size_t n) {
    uint64_t at = atomic_load_explicit(&written, memory_order_relaxed);
    uint64_t room = FRAMES - (at - atomic_load_explicit(&taken, memory_order_acquire));
    uint64_t frames = n / 2 < room ? n / 2 : room;
    for (uint64_t i = 0; i < frames; i++) memcpy(ring + ((at + i) & MASK) * 2, lr + i * 2, 2 * sizeof *lr);
    atomic_store_explicit(&written, at + frames, memory_order_release);
}

void horde_audio_rest(void) {
    stop();
#if TARGET_OS_IPHONE
    [[AVAudioSession sharedInstance] setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
#endif
    // What is left in the ring is old by the time anyone listens again.
    atomic_store(&taken, atomic_load(&written));
    last[0] = last[1] = 0;
    retry_at = 0;
}

void horde_audio_yield(void) {
#if TARGET_OS_IPHONE
    pthread_set_qos_class_self_np(QOS_CLASS_UTILITY, 0);
#endif
}

void horde_audio_renew(void) { atomic_store(&lost, 1); }

#else
int32_t horde_audio_wait(void) { return -1; }
void horde_audio_push(const float *lr, size_t n) { (void)lr, (void)n; }
void horde_audio_rest(void) {}
void horde_audio_yield(void) {}
void horde_audio_renew(void) {}
#endif
