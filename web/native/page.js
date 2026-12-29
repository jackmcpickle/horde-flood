// The browser's side of the game: it passes on input and time, draws what Blood lays out, and keeps the save.
// The modules in `ui` are the browser host of Blood's own `ui.web`, copied at build time from the locked package.
// Its renderer has no pictures yet and the battle is one, so the layers are put together here.
import { EV, FACE, STRIDE, QUAD } from './ui/abi.js'
import { ensureHostStyle, semantics } from './ui/host.js'
import { decodeHalf, drawQuads2d, labels } from './ui/render.js'
import { openWindow } from './ui/window.js'
import { openSound } from './sound.js'

const SAVE = 'horde-flood.save'
const LARGEST_SAVE = 4 * 1024 * 1024
const PICTURE_W = 600, PICTURE_H = 800
const LARGEST_ICON = 256
const OVERLAY = 4, CLIP_INDEX = 32, BAND_SHIFT = 8
const WEIGHTS = { [FACE.medium]: 500, [FACE.semibold]: 600, [FACE.bold]: 700, [FACE.light]: 300 }

const el = id => document.getElementById(id)
const surface = el('game'), screen = el('screen'), access = el('access'), accessOverlay = el('access-overlay')
const ctx = screen.getContext('2d', { alpha: false })

const steady = () => BigInt(Math.round(performance.now() * 1e6))
const wall = () => BigInt(Date.now()) * 1000000n
const zone = () => BigInt(-new Date().getTimezoneOffset() * 60)

function fail(err) {
  console.error(err)
  el('error').hidden = false
  el('error').textContent = `The game stopped: ${err?.message ?? err}. Reload the page to go on from the last save.`
}

// The save is base64 text, since localStorage only keeps strings. A browser may refuse to keep anything.
function readSave() {
  try {
    const text = localStorage.getItem(SAVE)
    return text ? Uint8Array.from(atob(text), c => c.charCodeAt(0)) : new Uint8Array(0)
  } catch { return new Uint8Array(0) }
}

function writeSave(bytes) {
  let text = ''
  for (let i = 0; i < bytes.length; i += 8192) text += String.fromCharCode(...bytes.subarray(i, i + 8192))
  try {
    localStorage.setItem(SAVE, btoa(text))
    el('trouble').hidden = true
  } catch { el('trouble').hidden = false }
}

// `openWindow` knows the calls of any Blood page. Ours also want the clocks, and the save at the start, so the module
// it gets is wrapped to add them.
async function open(bytes, w, h, reduced) {
  const real = WebAssembly.instantiate
  let game, code, page = 0
  WebAssembly.instantiate = async (...args) => {
    const { module, instance } = await real.apply(WebAssembly, args)
    game = instance.exports
    code = module
    const open_surface = (w, h, reduced) => {
      const save = readSave()
      const at = game.blood_alloc(Math.max(save.length, 1), 16) >>> 0
      new Uint8Array(game.memory.buffer, at, save.length).set(save)
      page = game.open_surface(w, h, reduced, at, save.length, steady(), wall(), zone())
      game.blood_free(at, Math.max(save.length, 1))
      return page
    }
    const step_surface = (...a) => game.step_surface(...a, wall(), zone())
    return { module, instance: { exports: { ...game, open_surface, step_surface } } }
  }
  try {
    const ui = await openWindow(bytes, w, h, reduced)
    return { ui, game, code, page }
  } finally { WebAssembly.instantiate = real }
}

async function start() {
  ensureHostStyle()
  const response = await fetch('horde-flood.wasm')
  if (!response.ok) throw Error(`horde-flood.wasm: HTTP ${response.status}`)
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches
  const { ui, game, code, page } = await open(await response.arrayBuffer(), surface.clientWidth, surface.clientHeight, reduced)
  // A save that this version can't read is put aside, not lost.
  if (game.hw_refused(page)) {
    try { localStorage.setItem(`${SAVE}.damaged-${Date.now()}`, localStorage.getItem(SAVE)) } catch {}
  }
  if (matchMedia('(pointer: coarse)').matches) game.hw_fingers(page, 1)

  // Pictures by the names that Blood gives them. An icon is drawn when it is first shown.
  const pictureId = game.hw_picture_id() >>> 0
  const roomFor = Math.max(PICTURE_W * PICTURE_H * 4, LARGEST_ICON * LARGEST_ICON * 4, LARGEST_SAVE)
  const room = game.blood_alloc(roomFor, 16) >>> 0
  if (!room) throw Error('out of memory')
  const pictures = new Map()
  function put(id, w, h) {
    let canvas = pictures.get(id)
    if (!canvas) {
      canvas = document.createElement('canvas')
      canvas.width = w
      canvas.height = h
      pictures.set(id, canvas)
    }
    canvas.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(game.memory.buffer, room, w * h * 4), w, h), 0, 0)
    return canvas
  }
  function picture(id) {
    if (id === pictureId || pictures.has(id)) return pictures.get(id)
    const side = game.hw_icon(id, room, roomFor) >>> 0
    return side ? put(id, side, side) : undefined
  }

  let width = 0, height = 0, scale = 1

  function clipTo(d, at, flags, frame) {
    let box = [0, 1, 2, 3].map(i => d.getFloat32(at + i * 4, true)), radii = 0
    if (flags & CLIP_INDEX) {
      const c = new DataView(frame.clips.buffer, frame.clips.byteOffset + (flags >>> 16) * STRIDE.clip, STRIDE.clip)
      box = [0, 1, 2, 3].map(i => c.getFloat32(i * 4, true))
      radii = [4, 5, 6, 7].map(i => Math.max(c.getFloat32(i * 4, true), 0))
    }
    // All zeros means no clip.
    if (box.every(v => v === 0)) return
    ctx.beginPath()
    ctx.roundRect(box[0], box[1], Math.max(box[2], 0), Math.max(box[3], 0), radii)
    ctx.clip()
  }

  function drawPictures(frame, overlay, band) {
    const d = new DataView(frame.images.buffer, frame.images.byteOffset, frame.images.byteLength)
    ctx.setTransform(scale, 0, 0, scale, 0, 0)
    ctx.imageSmoothingQuality = 'high'
    for (let i = 0; i < frame.imageCount; i++) {
      const at = i * STRIDE.image, flags = d.getUint32(at + 60, true)
      if (!!(flags & OVERLAY) !== overlay || ((flags >>> BAND_SHIFT) & 255) !== band) continue
      const from = picture(d.getUint32(at + 56, true))
      if (!from) continue
      const [x, y, w, h] = [0, 1, 2, 3].map(n => d.getFloat32(at + n * 4, true))
      const [u0, v0, u1, v1] = [8, 9, 10, 11].map(n => d.getFloat32(at + n * 4, true))
      ctx.save()
      clipTo(d, at + 16, flags, frame)
      // A picture is tinted by how opaque it is, and by nothing else.
      ctx.globalAlpha = Math.min(Math.max(decodeHalf(d.getUint16(at + 54, true)), 0), 1)
      ctx.drawImage(from, u0 * from.width, v0 * from.height, (u1 - u0) * from.width, (v1 - v0) * from.height, x, y, w, h)
      ctx.restore()
    }
  }

  // Symbols are the system's on a Mac. The game has one, the gear of the sound settings.
  function drawGears(frame, overlay, band) {
    const d = new DataView(frame.icons.buffer, frame.icons.byteOffset, frame.icons.byteLength)
    ctx.setTransform(scale, 0, 0, scale, 0, 0)
    for (let i = 0; i < frame.iconCount; i++) {
      const at = i * STRIDE.icon, kind = d.getUint8(at + 42)
      if (!!(kind & 128) !== overlay || iconBand(d, at) !== band) continue
      const [x, y, w, h] = [0, 1, 2, 3].map(n => d.getFloat32(at + n * 4, true))
      const [r, g, b, a] = [44, 45, 46, 47].map(n => d.getUint8(at + n))
      ctx.save()
      ctx.translate(x + w / 2, y + h / 2)
      ctx.strokeStyle = ctx.fillStyle = `rgba(${r},${g},${b},${a / 255})`
      ctx.lineWidth = w * 0.2
      ctx.beginPath()
      ctx.arc(0, 0, w * 0.25, 0, 7)
      ctx.stroke()
      for (let n = 0; n < 8; n++) {
        ctx.rotate(Math.PI / 4)
        ctx.fillRect(-w * 0.075, -h * 0.46, w * 0.15, h * 0.14)
      }
      ctx.restore()
    }
  }
  const iconBand = (d, at) => ((d.getUint8(at + 42) >>> 2) & 15) | (d.getUint8(at + 43) & 240)

  // The highest band in use: what lies in a higher one covers all of a lower one.
  function bands(frame) {
    let top = 0
    const scan = (view, count, stride, at) => {
      const d = new DataView(view.buffer, view.byteOffset, view.byteLength)
      for (let i = 0; i < count; i++) top = Math.max(top, (d.getUint32(i * stride + at, true) >>> BAND_SHIFT) & 255)
    }
    scan(frame.quads, frame.count, STRIDE.quad, QUAD.flags)
    scan(frame.images, frame.imageCount, STRIDE.image, 60)
    const icons = new DataView(frame.icons.buffer, frame.icons.byteOffset, frame.icons.byteLength)
    for (let i = 0; i < frame.iconCount; i++) top = Math.max(top, iconBand(icons, i * STRIDE.icon))
    for (const r of frame.runs) top = Math.max(top, r.band || 0)
    return top
  }

  // Blood lays a page out by estimated letters, and the browser's are often wider. What would be cut off is written smaller.
  function fit(run) {
    // On a Mac this face is the system's own, and only its digits are all as wide.
    const face = run.face === FACE.tabularMono ? FACE.medium : run.face
    ctx.font = `${WEIGHTS[face] ?? 400} ${run.size}px ${face === FACE.mono ? 'ui-monospace,monospace' : 'system-ui,sans-serif'}`
    const wide = ctx.measureText(run.text).width
    return { ...run, face, size: wide > run.w ? run.size * run.w / wide : run.size }
  }

  function paint(frame) {
    // Drawing an icon may move Blood's memory, and these are windows into it.
    for (const plane of ['quads', 'images', 'icons', 'clips']) frame[plane] = frame[plane].slice()
    if (game.hw_picture(page, room, PICTURE_W * PICTURE_H * 4)) put(pictureId, PICTURE_W, PICTURE_H)
    ctx.setTransform(1, 0, 0, 1, 0, 0)
    ctx.clearRect(0, 0, screen.width, screen.height)
    const top = bands(frame)
    const runs = frame.runs.map(fit)
    for (const layer of ['base', 'overlay']) {
      for (let band = 0; band <= top; band++) {
        drawQuads2d(ctx, frame, width, height, scale, layer, false, band)
        drawPictures(frame, layer === 'overlay', band)
        drawGears(frame, layer === 'overlay', band)
        labels(ctx, runs, width, height, scale, layer, false, band)
      }
    }
  }

  const sound = openSound(code)
  const MOST_WORDS = 4096
  function speak() {
    const n = game.hw_says(page, room, MOST_WORDS) >>> 0
    if (n) sound.say(new Float32Array(game.memory.buffer, room, n).slice())
  }

  let pointed = false, broken = false, request = 0, turns = 0
  let sync = () => {}

  function send(kind, mods = 0, a = 0, b = 0) {
    if (broken) return
    try {
      const frame = ui.step(performance.now(), kind, mods, a, b)
      frame.pointerFocus = pointed
      paint(frame)
      sync(frame, kind === EV.down)
      speak()
      const n = game.hw_save(page, room, roomFor) >>> 0
      if (n) writeSave(new Uint8Array(game.memory.buffer, room, n).slice())
    } catch (err) {
      broken = true
      fail(err)
    }
  }

  function leave() {
    if (broken) return
    try {
      game.hw_leave(page, steady(), wall(), zone())
      game.hw_listen(page, 0)
      speak()
      sound.rest()
      const n = game.hw_save(page, room, roomFor) >>> 0
      if (n) writeSave(new Uint8Array(game.memory.buffer, room, n).slice())
    } catch (err) {
      broken = true
      fail(err)
    }
  }

  sync = semantics(access, accessOverlay, send, () => false, () => pointed)

  function resize() {
    const w = surface.clientWidth, h = surface.clientHeight, s = Math.min(devicePixelRatio || 1, 3)
    if (!w || !h || (w === width && h === height && s === scale)) return
    width = w
    height = h
    scale = s
    screen.width = Math.round(w * s)
    screen.height = Math.round(h * s)
    send(EV.resize, 0, Math.round(w * 16), Math.round(h * 16))
  }

  const place = e => {
    const box = surface.getBoundingClientRect()
    return [e.clientX - box.left, e.clientY - box.top]
  }
  const point = (kind, [x, y]) => send(kind, 0, Math.round(x * 16), Math.round(y * 16))

  // One finger or the mouse plays. A second finger takes the first away and pinches.
  const touches = new Map()
  let holder = null, apart = 0
  const spread = () => {
    const [p, q] = [...touches.values()]
    return Math.max(Math.hypot(p[0] - q[0], p[1] - q[1]), 1)
  }
  surface.addEventListener('pointerdown', e => {
    if (e.button !== 0) return
    e.preventDefault()
    pointed = true
    access.classList.add('pointer-focus')
    accessOverlay.classList.add('pointer-focus')
    touches.set(e.pointerId, place(e))
    try { surface.setPointerCapture(e.pointerId) } catch {}
    if (touches.size === 1) {
      holder = e.pointerId
      point(EV.down, place(e))
    } else if (touches.size === 2) {
      if (holder !== null) send(EV.blur)
      holder = null
      apart = spread()
    }
  })
  surface.addEventListener('pointermove', e => {
    if (touches.has(e.pointerId)) touches.set(e.pointerId, place(e))
    if (touches.size === 2 && holder === null) {
      const [p, q] = [...touches.values()], now = spread()
      game.hw_pinch(page, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2, now / apart)
      apart = now
    } else if (touches.size === 0 || e.pointerId === holder) point(EV.move, place(e))
  })
  const lift = kind => e => {
    if (!touches.delete(e.pointerId) || e.pointerId !== holder) return
    holder = null
    if (kind === EV.up) point(EV.up, place(e))
    else send(EV.blur)
  }
  surface.addEventListener('pointerup', lift(EV.up))
  surface.addEventListener('pointercancel', lift(EV.blur))
  surface.addEventListener('pointerleave', () => { if (touches.size === 0) send(EV.move, 0, -16, -16) })
  surface.addEventListener('wheel', e => {
    e.preventDefault()
    const lines = e.deltaMode === 1 ? 24 : e.deltaMode === 2 ? height : 1
    point(EV.move, place(e))
    send(EV.scroll, 0, Math.round(-e.deltaX * lines * 16), Math.round(-e.deltaY * lines * 16))
  }, { passive: false })
  addEventListener('keydown', e => {
    if (e.metaKey || e.ctrlKey || e.altKey || e.isComposing || e.defaultPrevented) return
    if (e.key === 'Tab' || e.key === 'Enter' || e.key === ' ') {
      pointed = false
      access.classList.remove('pointer-focus')
      accessOverlay.classList.remove('pointer-focus')
      return
    }
    const code = e.key === 'Escape' ? 27 : e.key.length === 1 ? e.key.codePointAt(0) : 0
    if (!code || e.repeat) return
    e.preventDefault()
    send(EV.key, e.shiftKey ? 2 : 0, code)
  })

  const turn = () => {
    request = 0
    if (broken || document.hidden) return
    send(EV.tick)
    // web/check.sh waits for this.
    if (++turns === 60 && !broken) console.info('Horde Flood is playing')
    request = requestAnimationFrame(turn)
  }
  const wake = () => {
    if (broken || request || document.hidden) return
    game.hw_listen(page, 1)
    sound.wake(false)
    request = requestAnimationFrame(turn)
  }
  // A browser starts no sound but in answer to one of these.
  for (const kind of ['pointerup', 'keydown']) addEventListener(kind, () => sound.wake(true), { capture: true })
  // The browser may end a hidden page without another word, so everything is kept as soon as it hides.
  document.addEventListener('visibilitychange', () => { if (document.hidden) leave(); else wake() })
  addEventListener('pagehide', leave)
  addEventListener('blur', () => { touches.clear(); holder = null; send(EV.blur) })
  new ResizeObserver(resize).observe(surface)
  addEventListener('resize', resize)
  resize()
  wake()
  document.documentElement.dataset.ready = 'true'
}

start().catch(fail)
