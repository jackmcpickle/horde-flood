// A worker with a copy of the game's module of its own, in which only the mixing desk runs. It makes the recordings one
// by one, hears what the game says, and stays a little ahead of the speaker.
const BLOCK = 64, WORDS = 4096
// Frames in hand. More while recordings are made, since one of them may take a while.
const AHEAD = 4096, AHEAD_MAKING = 14400

let game, desk = 0, room = 0, speaker, making = true, sent = 0, taken = 0

function pump() {
  const want = (making ? AHEAD_MAKING : AHEAD) - (sent - taken)
  if (want < BLOCK * 4) return
  const blocks = Math.floor(want / BLOCK), out = new Float32Array(blocks * BLOCK * 2)
  let n = 0
  while (n < blocks && game.mixer_render(desk, room, BLOCK * 2)) {
    out.set(new Float32Array(game.memory.buffer, room, BLOCK * 2), n++ * BLOCK * 2)
  }
  if (!n) return
  sent += n * BLOCK
  const part = n === blocks ? out : out.slice(0, n * BLOCK * 2)
  speaker.postMessage(part, [part.buffer])
}

function make() {
  making = !!game.mixer_make(desk)
  pump()
  // In turns with the messages.
  if (making) setTimeout(make, 0)
}

async function open(module, port) {
  game = (await WebAssembly.instantiate(module, {})).exports
  game.__wasm_call_ctors?.()
  room = game.blood_alloc(WORDS * 4, 16) >>> 0
  desk = game.mixer_open()
  if (!room || !desk) throw Error('the mixer has no memory')
  speaker = port
  speaker.onmessage = ({ data }) => {
    taken = data
    pump()
  }
  make()
}

let opened
onmessage = ({ data }) => {
  if (data.module) {
    opened = open(data.module, data.port)
    return
  }
  opened.then(() => {
    new Float32Array(game.memory.buffer, room, data.length).set(data)
    game.mixer_hear(desk, room, data.length)
    pump()
  })
}
