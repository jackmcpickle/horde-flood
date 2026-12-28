// The way out for sound, on macOS and iOS. Called only from the thread that mixes; see game/audio.blood.
#pragma once
#include <stddef.h>
#include <stdint.h>

// Opens the device if it isn't open, sleeps until it wants frames, and returns how many: 0 after a while without
// need, -1 where nothing can ever play. Without a device it asks for frames at the usual pace and drops them.
int32_t horde_audio_wait(void);
// Hands over frames at 48 kHz, left and right by turns; `n` counts floats.
void horde_audio_push(const float *lr, size_t n);
// Lets go of the device until the next wait, because there is nothing to hear.
void horde_audio_rest(void);
// The calling thread does long work that nobody waits for. On a phone it must leave the fast cores to the picture.
void horde_audio_yield(void);
// Starts over with a new device at the next wait. Any thread may call this, when the system says the old one is lost.
void horde_audio_renew(void);
