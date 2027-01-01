"use strict"
// Tabs, copying, the two looks and the keypad. Started from Bloodcast's page.js.

const still = matchMedia("(prefers-reduced-motion: reduce)").matches

function choose(tab, focus) {
  for (const other of tab.parentElement.children) {
    const on = other === tab
    other.setAttribute("aria-selected", String(on))
    other.tabIndex = on ? 0 : -1
    document.getElementById(other.getAttribute("aria-controls")).hidden = !on
  }
  if (focus) tab.focus()
}

for (const list of document.querySelectorAll("[role=tablist]")) {
  list.addEventListener("click", e => { const tab = e.target.closest("[role=tab]"); if (tab) choose(tab) })
  list.addEventListener("keydown", e => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key]
    if (!step) return
    e.preventDefault()
    const tabs = [...list.children]
    choose(tabs[(tabs.indexOf(document.activeElement) + step + tabs.length) % tabs.length], true)
  })
}

// Your own system's command comes first.
{
  const system = navigator.userAgentData?.platform || navigator.platform || ""
  const mine = document.getElementById(/^win/i.test(system) ? "t-win" : /^mac/i.test(system) ? "t-mac" : "t-linux")
  mine.parentElement.prepend(mine)
  choose(mine)
}

for (const prompt of document.querySelectorAll(".prompt")) {
  const words = prompt.querySelector(".words"), said = prompt.querySelector(".copy")
  let timer
  prompt.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(words.textContent)
      said.textContent = "copied"
      prompt.dataset.copied = ""
    } catch {
      // Not allowed: select it, so that Ctrl+C does it.
      getSelection().selectAllChildren(words)
      return
    }
    clearTimeout(timer)
    timer = setTimeout(() => { said.textContent = "copy"; delete prompt.dataset.copied }, 1600)
  })
}

// Bands come up as they are reached. Without this they are simply there.
if ("IntersectionObserver" in window && !still) {
  const eye = new IntersectionObserver(seen => {
    for (const s of seen) if (s.isIntersecting) { s.target.classList.add("seen"); eye.unobserve(s.target) }
  }, { rootMargin: "0px 0px -12% 0px" })
  for (const band of document.querySelectorAll(".band")) { band.classList.add("wait"); eye.observe(band) }
}

// A name in the first screen opens its own picture.
for (const link of document.querySelectorAll("[data-open]")) link.addEventListener("click", () => choose(document.getElementById(link.dataset.open)))

// Both programs change look together. Ctrl+M does it here too.
const looks = [...document.querySelectorAll("[data-look]")]
function wear(name) {
  document.querySelector("#programs").classList.toggle("classic", name === "legacy")
  for (const b of looks) b.setAttribute("aria-pressed", String(b.dataset.look === name))
}
for (const b of looks) b.addEventListener("click", () => wear(b.dataset.look))
addEventListener("keydown", e => {
  if (!e.ctrlKey || e.altKey || e.shiftKey || e.metaKey || e.key.toLowerCase() !== "m") return
  e.preventDefault()
  say("tab", 4)
  wear(looks.find(b => b.getAttribute("aria-pressed") === "false").dataset.look)
})

/** Calls back each time an element comes into view or leaves it. */
function watch(element, change, threshold = .25) {
  new IntersectionObserver(([e]) => change(e.isIntersecting), { threshold }).observe(element)
}

// The keypad: what `tap K1 key` and `devices` answer in labs/keypad-serial for each of the sixteen keys.
{
  const KEYS = "123A456B789C*0#D"
  const P2 = [0xF9, 0xA4, 0xB0, 0x88, 0x99, 0x92, 0x82, 0x83, 0xF8, 0x80, 0x90, 0xC6, 0xBF, 0xC0, 0x89, 0xA1]
  const rig = document.querySelector(".rig"), pad = rig.querySelector(".pad4"), typed = rig.querySelector(".typed"), latch = rig.querySelector(".latch em")
  const lines = (svg, count, bend) => Array.from({ length: count }, (_, i) => {
    const from = 44 + i * 33, to = bend(i)
    const wire = document.createElementNS("http://www.w3.org/2000/svg", "path")
    wire.setAttribute("d", `M0 ${from}H${30 + i * 5}V${to}H100`)
    svg.append(wire)
    return wire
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
      latch.textContent = "0x" + value.toString(16).toUpperCase()
      // Segments light when their pin is low.
      rig.querySelectorAll(".digit path").forEach((s, n) => s.classList.toggle("on", !(value >> n & 1)))
      typed.textContent = (typed.textContent + KEYS[i]).slice(-60)
    }, still ? 0 : 150)
  }
  for (const [i, key] of [...KEYS].entries()) {
    const b = document.createElement("button")
    b.type = "button"
    b.textContent = key
    b.addEventListener("click", () => { clearInterval(show); say("key", i); press(i) })
    pad.append(b)
  }
  // Shows how it works once, unless you got there first.
  let show, shown = false
  watch(pad, on => {
    if (!on || shown || typed.textContent) return
    shown = true
    const demo = [...(still ? "8" : "2048")]
    if (still) return press(KEYS.indexOf(demo[0]))
    show = setInterval(() => { if (demo.length) press(KEYS.indexOf(demo.shift())); else clearInterval(show) }, 650)
  }, .6)
}
