// Sound for the page. A browser lets nothing play before the player first touches the page, so until then only the
// recordings are made.
const RATE = 48000
// Every word to the mixer has this many numbers, and the first says what it is; see web/mixer.blood.
const WORD = 11, AIR = 1

export function openSound(module) {
  let worker
  try { worker = new Worker(new URL('mixer.js', import.meta.url)) } catch (err) {
    console.warn('No sound:', err.message)
    return { say() {}, wake() {}, rest() {} }
  }
  const wire = new MessageChannel()
  worker.onerror = e => console.warn('No sound:', e.message)
  worker.postMessage({ module, port: wire.port1 }, [wire.port1])
  let context = null, resting = 0

  async function begin() {
    context = new AudioContext({ sampleRate: RATE, latencyHint: 'interactive' })
    await context.audioWorklet.addModule(new URL('speaker.js', import.meta.url))
    const speaker = new AudioWorkletNode(context, 'speaker', { numberOfInputs: 0, outputChannelCount: [2] })
    speaker.port.postMessage(wire.port2, [wire.port2])
    speaker.connect(context.destination)
  }

  return {
    // Passes on what the game says. What nobody could hear isn't played later, but how loud all is must arrive.
    say(words) {
      if (context?.state !== 'running') {
        const kept = []
        for (let i = 0; i < words.length; i += WORD) if (words[i] === AIR) kept.push(...words.subarray(i, i + WORD))
        words = Float32Array.from(kept)
      }
      if (words.length) worker.postMessage(words, [words.buffer])
    },
    // The player touched the page, or came back to it.
    wake(touched) {
      clearTimeout(resting)
      if (!context && touched) begin().catch(err => console.warn('No sound:', err.message))
      else if (context && context.state !== 'running') context.resume().catch(() => {})
    },
    // Out of sight: lets go of the device once the sound has faded.
    rest() {
      clearTimeout(resting)
      resting = setTimeout(() => context?.suspend().catch(() => {}), 400)
    },
  }
}
