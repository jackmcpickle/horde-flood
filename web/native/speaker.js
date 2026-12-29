// The browser's sound thread: it plays what the mixer sends, and tells it how much it has played.
class Speaker extends AudioWorkletProcessor {
  constructor() {
    super()
    this.queue = []
    this.at = 0
    this.taken = 0
    this.rounds = 0
    this.last = [0, 0]
    this.port.onmessage = ({ data: mixer }) => {
      this.mixer = mixer
      mixer.onmessage = ({ data }) => this.queue.push(data)
    }
  }

  process(_inputs, [out]) {
    const left = out[0], right = out[1] ?? out[0]
    for (let i = 0; i < left.length; i++) {
      const block = this.queue[0]
      if (block) {
        this.last = [block[this.at], block[this.at + 1]]
        this.at += 2
        this.taken++
        if (this.at >= block.length) {
          this.queue.shift()
          this.at = 0
        }
      } else {
        // Run dry without a click.
        this.last[0] *= 0.98
        this.last[1] *= 0.98
      }
      left[i] = this.last[0]
      right[i] = this.last[1]
    }
    if (++this.rounds % 8 === 0) this.mixer?.postMessage(this.taken)
    return true
  }
}
registerProcessor('speaker', Speaker)
