// Checks game/native/audio_host.m against a pretend device, so that no test ever makes a sound. Built and run by
// tools/audio-host.sh. The pretend device is a thread that calls back for frames, as a real one does.
#include <AudioToolbox/AudioToolbox.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

static AURenderCallbackStruct callback;
static pthread_t device;
static _Atomic int running, stuck, missing, starts, stops;
static _Atomic uint64_t heard, holes;
static _Atomic uint32_t helping_size = 512;
static float expected;

// Every frame pushed is one more than the last, so a lost or repeated one shows.
static void *turn(void *arg) {
    (void)arg;
    static float data[4096 * 2];
    while (atomic_load(&running)) {
        uint32_t n = atomic_load(&helping_size);
        usleep(n * 1000000ull / 48000);
        if (atomic_load(&stuck)) continue;
        AudioBufferList list = {1, {{2, n * 8, data}}};
        AudioUnitRenderActionFlags flags = 0;
        AudioTimeStamp when = {0};
        callback.inputProc(callback.inputProcRefCon, &flags, &when, 0, n, &list);
        for (uint32_t i = 0; i < n; i++) {
            if (data[i * 2] == expected) {
                expected += 1;
                atomic_fetch_add(&heard, 1);
            } else {
                atomic_fetch_add(&holes, 1);
            }
        }
    }
    return NULL;
}

static AudioComponent fake_find(AudioComponent c, const AudioComponentDescription *d) {
    (void)c, (void)d;
    return atomic_load(&missing) ? NULL : (AudioComponent)1;
}
static OSStatus fake_new(AudioComponent c, AudioUnit *u) { (void)c; *u = (AudioUnit)1; return noErr; }
static OSStatus fake_set(AudioUnit u, AudioUnitPropertyID id, AudioUnitScope s, AudioUnitElement e, const void *p, UInt32 n) {
    (void)u, (void)s, (void)e, (void)n;
    if (id == kAudioUnitProperty_SetRenderCallback) callback = *(const AURenderCallbackStruct *)p;
    return noErr;
}
static OSStatus fake_ok(AudioUnit u) { (void)u; return noErr; }
static OSStatus fake_start(AudioUnit u) {
    (void)u;
    atomic_fetch_add(&starts, 1);
    atomic_store(&running, 1);
    return pthread_create(&device, NULL, turn, NULL);
}
static OSStatus fake_stop(AudioUnit u) {
    (void)u;
    atomic_fetch_add(&stops, 1);
    atomic_store(&running, 0);
    pthread_join(device, NULL);
    return noErr;
}

#define AudioComponentFindNext fake_find
#define AudioComponentInstanceNew fake_new
#define AudioUnitSetProperty fake_set
#define AudioUnitInitialize fake_ok
#define AudioUnitUninitialize fake_ok
#define AudioComponentInstanceDispose fake_ok
#define AudioOutputUnitStart fake_start
#define AudioOutputUnitStop fake_stop
#include "../game/native/audio_host.m"

static float next_frame;
static double longest;

// What the mixing thread does, for a while.
static uint64_t mix_for(double secs) {
    uint64_t made = 0;
    float block[128];
    for (double end = now() + secs; now() < end;) {
        double t = now();
        int32_t want = horde_audio_wait();
        if (now() - t > longest) longest = now() - t;
        for (; want > 0; want -= 64) {
            for (int i = 0; i < 64; i++, next_frame += 1) block[i * 2] = block[i * 2 + 1] = next_frame;
            horde_audio_push(block, 128);
            made += 64;
        }
    }
    return made;
}

static void check(int ok, const char *what) {
    printf("%s  %s\n", ok ? "ok  " : "FAIL", what);
    if (!ok) exit(1);
}

int main(void) {
    atomic_store(&missing, 1);
    uint64_t made = mix_for(0.5);
    check(starts == 0 && made > 12000 && made < 48000, "without a device frames are still asked for, at about the usual pace");
    horde_audio_rest();
    expected = next_frame;
    atomic_store(&missing, 0);
    mix_for(1.0);
    check(starts == 1 && heard > 12000, "a device that turns up is played on");
    uint64_t before = holes;
    atomic_store(&helping_size, 2048);
    mix_for(1.0);
    check(heard > 24000 && holes - before < 8192, "one that takes big helpings gets more in hand");
    before = heard;
    atomic_store(&stuck, 1);
    mix_for(2.0);
    check(stops == 1 && starts == 2, "one that goes quiet is started over");
    atomic_store(&stuck, 0);
    // Whatever was dropped meanwhile is gone for good.
    horde_audio_rest();
    check(stops >= 2 && !unit, "resting lets go of the device");
    int had = starts;
    usleep(200000);
    check(starts == had, "and nothing opens it while resting");
    expected = next_frame;
    before = heard;
    mix_for(0.6);
    check(starts == had + 1 && heard > before + 6000, "the next wait opens it again, from the newest frame");
    check(longest < 1.0, "waiting always comes back");
    horde_audio_rest();
    return 0;
}
