"use strict"
// Tabs, copying, looks and reveals. Started from Bloodcast's page.js.

const root = document.documentElement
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
  const tabs = [...list.children]
  choose(tabs[0])
  list.addEventListener("click", e => { const tab = e.target.closest("[role=tab]"); if (tab) choose(tab) })
  list.addEventListener("keydown", e => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key]
    if (!step) return
    e.preventDefault()
    choose(tabs[(tabs.indexOf(document.activeElement) + step + tabs.length) % tabs.length], true)
  })
}

if (/^win/i.test(navigator.userAgentData?.platform || navigator.platform)) choose(document.getElementById("t-win"))

{
  const button = document.querySelector(".copy")
  let timer
  button.addEventListener("click", async () => {
    const words = document.querySelector(".install [role=tabpanel]:not([hidden]) code")
    try { await navigator.clipboard.writeText(words.textContent) } catch {
      // Not allowed: select it, so that Ctrl+C does it.
      getSelection().selectAllChildren(words)
      return
    }
    button.textContent = "Copied"
    clearTimeout(timer)
    timer = setTimeout(() => { button.textContent = "Copy" }, 1600)
  })
}

// Ctrl+M switches looks here too.
const looks = document.getElementById("looks"), look = looks.querySelector(".look")
function flip() {
  const legacy = looks.classList.toggle("show-legacy")
  look.setAttribute("aria-pressed", String(legacy))
  look.querySelector("span").textContent = legacy ? "Show the modern look" : "Show the legacy look"
  looks.classList.add("wiping")
  setTimeout(() => looks.classList.remove("wiping"), 900)
}
look.addEventListener("click", flip)
addEventListener("keydown", e => {
  if (!e.ctrlKey || e.altKey || e.shiftKey || e.metaKey || e.key.toLowerCase() !== "m") return
  e.preventDefault()
  flip()
})

/** Calls back each time an element comes into view or leaves it. */
function watch(element, change, threshold = .25) {
  new IntersectionObserver(([e]) => change(e.isIntersecting), { threshold }).observe(element)
}

if (!still) {
  const eye = new IntersectionObserver(seen => {
    for (const s of seen) if (s.isIntersecting) { s.target.classList.add("seen"); eye.unobserve(s.target) }
  }, { rootMargin: "0px 0px -18% 0px" })
  for (const band of document.querySelectorAll(".band")) { band.classList.add("wait"); eye.observe(band) }

  const film = document.querySelector("video")
  film.removeAttribute("controls")
  film.addEventListener("click", () => { film.controls = true }, { once: true })
  watch(film, on => { if (on) film.play().catch(() => { film.controls = true }); else film.pause() })
}

// ---- the trace: one wire from the install box to the LED at the foot

const NS = "http://www.w3.org/2000/svg"
const make = (parent, name, attributes) => {
  const e = document.createElementNS(NS, name)
  for (const [k, v] of Object.entries(attributes)) e.setAttribute(k, v)
  parent.append(e)
  return e
}
const trace = make(document.body, "svg", { class: "trace", "aria-hidden": "true" })
const cold = make(trace, "path", { class: "cold" }), warm = make(trace, "path", { class: "warm" })
let vias = [], stops = [], length = 0, at = 0, moving = false
const bead = make(trace, "circle", { class: "bead", r: 8 })

/** Right angles with rounded corners through the given points. */
function route(points) {
  let d = `M${points[0]}`
  for (let i = 1; i < points.length - 1; i++) {
    const [a, b, c] = [points[i - 1], points[i], points[i + 1]]
    const toward = (p, r) => { const l = Math.hypot(p[0] - b[0], p[1] - b[1]) || 1, k = Math.min(r, l / 2) / l; return [b[0] + (p[0] - b[0]) * k, b[1] + (p[1] - b[1]) * k] }
    d += `L${toward(a, 18)}Q${b} ${toward(c, 18)}`
  }
  return `${d}L${points.at(-1)}`
}

function lay() {
  const page = document.body.getBoundingClientRect(), w = root.clientWidth
  const y = e => e.getBoundingClientRect().top - page.top
  const gutter = parseFloat(getComputedStyle(document.querySelector("main .band")).paddingLeft) / 2, narrow = w <= 1080
  const points = [[gutter, y(document.querySelector(".install")) + 20]], pads = []
  let x = gutter
  for (const band of document.querySelectorAll(".band")) {
    const next = band.classList.contains("flip") && !narrow ? w - gutter : gutter
    if (next !== x) points.push([x, y(band)], [next, y(band)])
    x = next
    // The reveal still holds the heading a little low; count from where it will rest.
    const h = band.querySelector("h2"), lift = new DOMMatrix(getComputedStyle(h.parentElement).transform).m42
    const pad = y(h) - lift + h.offsetHeight / 2
    pads.push([x, pad])
  }
  const led = document.querySelector(".beacon"), foot = y(led) + 24
  points.push([x, foot], [w / 2, foot], [w / 2, y(led) + led.offsetHeight - 40])
  trace.setAttribute("width", w)
  trace.setAttribute("height", document.body.offsetHeight)
  const d = route(points)
  cold.setAttribute("d", d); warm.setAttribute("d", d)
  length = cold.getTotalLength()
  for (const v of vias) v.remove()
  vias = pads.map(([cx, cy]) => { const v = make(trace, "circle", { class: "via", cx, cy, r: 6 }); trace.append(bead); return v })
  // The wire never runs upward, so a height on the page has one place on it.
  stops = []
  for (let l = 0; l <= length; l += 12) stops.push([cold.getPointAtLength(l).y, l])
  warm.style.strokeDasharray = `${length} ${length}`
  put(still ? length : at)
}
function put(l) {
  at = l
  const p = cold.getPointAtLength(l)
  warm.style.strokeDashoffset = length - l
  bead.setAttribute("cx", p.x); bead.setAttribute("cy", p.y)
  for (const v of vias) v.classList.toggle("lit", p.y >= v.cy.baseVal.value - 2)
}
function follow() {
  const low = scrollY + innerHeight * (.55 + .45 * scrollY / Math.max(1, root.scrollHeight - innerHeight))
  let to = 0
  for (const [y, l] of stops) { if (y > low) break; to = l }
  const gap = to - at
  put(Math.abs(gap) < 1 ? to : at + gap * .11)
  if (at !== to) requestAnimationFrame(follow); else moving = false
}
const stir = () => { if (!moving && !still) { moving = true; requestAnimationFrame(follow) } }
new ResizeObserver(() => { lay(); stir() }).observe(document.body)
addEventListener("scroll", stir, { passive: true })
