"use strict"
// The boards on this page. The numbers come from running the sample labs in broteus and beil.

const hex = (n, digits = 2) => "0x" + n.toString(16).toUpperCase().padStart(digits, "0")

// ---- lab2-lcd-16x2: every byte sent to the display, from `trace_start`: microsecond, P2, RS

const SENT = [[430,56,0],[3558,14,0],[6685,1,0],[9812,128,0],[12964,72,1],[16114,101,1],[19264,108,1],[22414,108,1],[25564,111,1],[28714,44,1],[31864,32,1],[35014,56,1],[38164,48,1],[41314,53,1],[44464,49,1],[47614,33,1],[50759,192,0],[53911,69,1],[57061,109,1],[60211,98,1],[63361,101,1],[66511,100,1],[69661,100,1],[72811,101,1],[75961,100,1],[79111,32,1],[82261,83,1],[85411,121,1],[88561,115,1],[91711,116,1],[94861,101,1],[98011,109,1],[101161,115,1]]
const LATCH = 1045 // E stays high this long, and the display takes the byte as it falls
const END = 104292, SLOWER = 100, REST = 4500

const live = document.querySelector(".live")
{
  const nets = Object.fromEntries([...live.querySelectorAll(".net")].map(n => [n.dataset.net, n]))
  const cells = [...live.querySelector(".ink").children], cursor = live.querySelector(".cursor")
  const clock = live.querySelector(".clock"), byte = live.querySelector(".byte b"), play = live.querySelector(".play")
  let time = END, last = 0, rest = REST - 1800, running = false, wanted = !still, seen = false

  const draw = t => {
    let now = -1, shown = 0, spot = 0, on = false
    SENT.forEach(([at, value, rs], i) => {
      if (at <= t) now = i
      if (at + LATCH > t) return
      if (rs) { shown++; spot++ }
      else if (value === 14) on = true
      else if (value >= 128) spot = value & 0x40 ? 16 : 0
    })
    const [at, value, rs] = SENT[now] ?? [0, 255, 1]
    for (let i = 0; i < 8; i++) nets["D" + i].classList.toggle("hi", (value >> i & 1) === 1)
    nets.RS.classList.toggle("hi", rs === 1)
    nets.RW.classList.toggle("hi", now < 0)
    nets.E.classList.toggle("hi", now < 0 || t < at + LATCH)
    cells.forEach((c, i) => c.classList.toggle("off", i >= shown))
    cursor.classList.toggle("off", !on || spot === 32) // past the last column
    cursor.setAttribute("x", 466 + spot % 16 * 10.6)
    cursor.setAttribute("y", spot < 16 ? 84.3 : 104.3)
    clock.textContent = (t / 1e6).toFixed(4) + " s"
    byte.textContent = hex(value)
  }
  const frame = ms => {
    if (!running) return
    const gone = Math.min(100, ms - last)
    last = ms
    if (time < END) time = Math.min(END, time + gone * 1000 / SLOWER)
    else if ((rest += gone) > REST) { time = 0; rest = 0 }
    draw(time)
    requestAnimationFrame(frame)
  }
  const go = () => {
    const on = wanted && seen
    live.classList.toggle("paused", !wanted)
    play.setAttribute("aria-label", wanted ? "Pause" : "Run")
    if (on && !running) { running = true; last = performance.now(); requestAnimationFrame(frame) }
    running = on
  }
  play.addEventListener("click", () => { wanted = !wanted; if (wanted && time === END) rest = REST; go() })
  watch(live, on => { seen = on; go() })
}

// ---- keypad-serial: what `tap K1 key` and `devices` answer for each of the sixteen keys

{
  const KEYS = "123A456B789C*0#D"
  const P2 = [0xF9, 0xA4, 0xB0, 0x88, 0x99, 0x92, 0x82, 0x83, 0xF8, 0x80, 0x90, 0xC6, 0xBF, 0xC0, 0x89, 0xA1]
  const rig = document.querySelector(".rig"), pad = rig.querySelector(".pad4"), typed = rig.querySelector(".typed"), latch = rig.querySelector(".latch em")
  const lines = (svg, count, bend) => Array.from({ length: count }, (_, i) => {
    const from = 44 + i * 33, to = bend(i)
    return make(svg, "path", { d: `M0 ${from}H${30 + i * 5}V${to}H100` })
  })
  const into = lines(rig.querySelector(".in"), 8, i => 60 + i * 26), out = lines(rig.querySelector(".outs"), 7, i => 50 + i * 20)
  const light = (wires, ms) => { for (const w of wires) { w.classList.add("on"); setTimeout(() => w.classList.remove("on"), ms) } }

  const press = i => {
    const value = P2[i], button = pad.children[i]
    button.classList.add("down")
    setTimeout(() => button.classList.remove("down"), 140)
    light([into[i >> 2], into[4 + i % 4]], 260)
    setTimeout(() => {
      light(out.filter((_, n) => !(value >> n & 1)), 420)
      latch.textContent = hex(value)
      // Segments light when their pin is low.
      rig.querySelectorAll(".digit path").forEach((s, n) => s.classList.toggle("on", !(value >> n & 1)))
      typed.textContent = (typed.textContent + KEYS[i]).slice(-60)
    }, still ? 0 : 150)
  }
  for (const [i, key] of [...KEYS].entries()) {
    const b = document.createElement("button")
    b.type = "button"
    b.textContent = key
    b.addEventListener("click", () => { clearInterval(show); press(i) })
    pad.append(b)
  }
  rig.querySelector(".push").addEventListener("click", () => rig.querySelector(".int .led").classList.toggle("on"))

  // Shows how it works once, unless you got there first.
  let show, shown = false
  watch(pad, on => {
    if (!on || shown || typed.textContent) return
    shown = true
    const demo = [...(still ? "8" : "8051")]
    if (still) return press(KEYS.indexOf(demo[0]))
    show = setInterval(() => { if (demo.length) press(KEYS.indexOf(demo.shift())); else clearInterval(show) }, 650)
  }, .6)
}

// ---- lab2-lcd-16x2 in beil: `step over` from the top of main, with `regs` and `lcd` after each

{
  const STEPS = [
    { line: 43, time: 415, pc: 0x10E, dptr: 0, r6: 0, r7: 0, p2: 0x20, p3: 0xFF },
    { line: 44, time: 417, pc: 0x111, dptr: 0, r6: 0, r7: 0, p2: 0x20, p3: 0xFF },
    { line: 45, time: 3544, pc: 0x11A, dptr: 2, r6: 255, r7: 255, p2: 0x38, p3: 0xE3 },
    { line: 46, time: 6671, pc: 0x123, dptr: 2, r6: 255, r7: 255, p2: 0x0E, p3: 0xE3 },
    { line: 47, time: 9798, pc: 0x12C, dptr: 2, r6: 255, r7: 255, p2: 0x01, p3: 0xE3 },
    { line: 48, time: 12925, pc: 0x135, dptr: 2, r6: 255, r7: 255, p2: 0x80, p3: 0xE3 },
    { line: 49, time: 50745, pc: 0x13B, dptr: 349, r6: 93, r7: 1, p2: 0x21, p3: 0xE7, text: ["Hello, 8051!"] },
    { line: 50, time: 53872, pc: 0x144, dptr: 2, r6: 255, r7: 255, p2: 0xC0, p3: 0xE3, text: ["Hello, 8051!"] },
    { line: 51, time: 104292, pc: 0x14A, dptr: 366, r6: 110, r7: 1, p2: 0x73, p3: 0xE7, text: ["Hello, 8051!", "Embedded Systems"] }
  ]
  const bug = document.querySelector(".bug"), code = [...bug.querySelectorAll("li")], mini = bug.querySelector(".mini")
  let at = 0, auto, touched = false
  const draw = () => {
    const s = STEPS[at]
    code.forEach((l, i) => l.classList.toggle("now", i + 42 === s.line))
    mini.textContent = [0, 1].map(i => (s.text?.[i] ?? "").padEnd(16)).join("\n")
    for (const cell of bug.querySelectorAll("[data-r]")) {
      const r = cell.dataset.r, said = r === "time" ? (s.time / 1000).toFixed(3) + " ms" : hex(s[r], r === "pc" || r === "dptr" ? 4 : 2)
      cell.classList.toggle("new", at > 0 && said !== cell.textContent)
      cell.textContent = said
    }
  }
  const step = () => { at = (at + 1) % STEPS.length; draw() }
  draw()
  bug.querySelector(".step").addEventListener("click", () => { touched = true; clearInterval(auto); step() })
  if (!still) watch(bug, on => {
    clearInterval(auto)
    if (on && !touched) auto = setInterval(() => { if (at < STEPS.length - 1) step(); else clearInterval(auto) }, 1300)
  }, .5)
}

// ---- the name: a core that gathers while held, and lets go in one line

if (!still) {
  const part = document.getElementById("name"), core = part.querySelector(".core")
  const sky = document.createElement("canvas"), c = sky.getContext("2d")
  sky.className = "sky"
  sky.setAttribute("aria-hidden", "true")
  part.append(sky)
  part.classList.add("alive")
  let w = 0, h = 0, x = 0, y = 0, size = 0, held = 0, holding = false, shot = 9, seen = false, last = 0
  const turn = -.42, TAU = Math.PI * 2
  const drops = Array.from({ length: 120 }, (_, i) => ({ ring: i % 2, turn: Math.random() * TAU, off: (Math.random() - .5) * .16, r: 1 + Math.random() ** 3 * 5, pace: .35 + Math.random() * .3, far: Math.random() }))
  const splash = []
  const fit = () => {
    const box = part.getBoundingClientRect(), b = core.getBoundingClientRect(), sharp = Math.min(devicePixelRatio, 2)
    const lift = new DOMMatrix(getComputedStyle(core.parentElement).transform).m42
    w = box.width; h = box.height; size = b.width / 2
    x = b.left - box.left + size; y = b.top - box.top - lift + size
    sky.width = w * sharp; sky.height = h * sharp
    c.setTransform(sharp, 0, 0, sharp, 0, 0)
  }
  /** A place on one of the two crossed orbits. */
  const orbit = (ring, a, scale) => {
    const tilt = ring ? Math.PI / 4 : -Math.PI / 4, u = Math.cos(a) * size * .86 * scale, v = Math.sin(a) * size * .36 * scale
    return [x + u * Math.cos(tilt) - v * Math.sin(tilt), y + u * Math.sin(tilt) + v * Math.cos(tilt)]
  }
  const ring = n => {
    c.beginPath()
    for (let i = 0; i <= 90; i++) c.lineTo(...orbit(n, i / 90 * TAU, 1 - held * .25))
    c.strokeStyle = `rgb(201 164 100 / ${.75 - held * .45})`; c.lineWidth = Math.max(1.5, size * .012); c.stroke()
  }
  const draw = dt => {
    c.clearRect(0, 0, w, h)
    ring(0); ring(1)
    const back = Math.min(1, Math.max(0, shot - .35) / 1.2), out = back * back * (3 - 2 * back)
    c.fillStyle = "#c4122f"
    for (const d of drops) {
      d.turn += d.pace * (1 + held * 7) * dt
      // Held, each falls inward at its own time. After the shot they flow out again.
      const pull = Math.max(0, Math.min(1, held * 1.7 - d.far * .7)), scale = (1 + d.off) * (1 - pull * .92) * out
      const [px, py] = orbit(d.ring, d.turn, scale)
      c.beginPath(); c.arc(px, py, d.r * size / 210 * (1 - pull * .5), 0, TAU); c.fill()
    }
    const beat = 1 + .035 * Math.sin(last / 190) ** 8, r = size * .3 * beat * (1 - held * .52) * (.35 + .65 * out)
    const sx = held * (Math.random() - .5) * 5, sy = held * (Math.random() - .5) * 5
    c.shadowColor = "#ff2a4a"; c.shadowBlur = 12 + held * 60
    c.fillStyle = `rgb(${196 + held * 59} ${18 + held * 80} ${47 + held * 60})`
    c.beginPath(); c.arc(x + sx, y + sy, r, 0, TAU); c.fill()
    c.shadowBlur = 0
    const [bx, by] = orbit(0, last / 1600, 1 - held * .25)
    c.fillStyle = "#e8c88e"; c.beginPath(); c.arc(bx, by, size * .045, 0, TAU); c.fill()
    if (shot < .55) {
      const far = Math.hypot(w, h), from = Math.max(0, (shot - .16) / .34) * far, to = Math.min(1, shot / .11) * far
      const at = l => [x + Math.cos(turn) * l, y + Math.sin(turn) * l]
      const line = c.createLinearGradient(...at(0), ...at(far))
      line.addColorStop(0, "#c4122f"); line.addColorStop(.5, "#ff4a5e"); line.addColorStop(1, "#ffe3dc")
      c.strokeStyle = line; c.lineCap = "round"; c.lineWidth = size * .05 * (1 - shot / .6)
      c.beginPath(); c.moveTo(...at(from)); c.lineTo(...at(to)); c.stroke()
    }
    for (let i = splash.length; i--;) {
      const s = splash[i]
      s.vy += 900 * dt; s.x += s.vx * dt; s.y += s.vy * dt
      c.fillStyle = "#c4122f"; c.beginPath(); c.arc(s.x, s.y, s.r, 0, TAU); c.fill()
      if (s.y > h + 20) splash.splice(i, 1)
    }
  }
  const frame = now => {
    if (!seen) return
    const dt = Math.min(.04, (now - last) / 1000)
    last = now; shot += dt
    if (holding) held = Math.min(1, held + dt / .9)
    draw(dt)
    requestAnimationFrame(frame)
  }
  const fire = () => {
    if (!holding) return
    // A quick tap still gathers before it goes.
    if (held < .7) return setTimeout(fire, 60)
    holding = false; held = 0; shot = 0
    for (let i = 0; i < 46; i++) {
      const a = turn + (Math.random() - .5) * 1.3, v = 120 + Math.random() * 640
      splash.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, r: 1 + Math.random() ** 3 * 6 })
    }
  }
  core.addEventListener("pointerdown", e => { core.setPointerCapture(e.pointerId); holding = true })
  core.addEventListener("pointerup", fire)
  core.addEventListener("pointercancel", () => { holding = false; held = 0 })
  core.addEventListener("contextmenu", e => e.preventDefault())
  core.addEventListener("keydown", e => { if (e.key === " " || e.key === "Enter") { e.preventDefault(); holding = true } })
  core.addEventListener("keyup", e => { if (e.key === " " || e.key === "Enter") fire() })
  new ResizeObserver(fit).observe(part)
  watch(part, on => { if (on && !seen) { seen = true; last = performance.now(); fit(); requestAnimationFrame(frame) } else if (!on) seen = false }, .1)
}
