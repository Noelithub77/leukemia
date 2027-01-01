#!/usr/bin/env python3
"""Rebuilds pkg/studio/icons_modern.blood from Lucide's outlines (ISC licence).

    npm pack lucide-static@0.468.0 && tar xzf lucide-static-0.468.0.tgz
    scripts/icons.py package/icon-nodes.json

Each icon becomes straight strokes on a 24 by 24 grid, in tenths: "x y x y;x y x y".
"""
import json, math, re, sys

ICONS = {
    "new": "file-plus", "open": "folder-open", "save": "save", "cut": "scissors", "copy": "copy", "paste": "clipboard-paste",
    "undo": "undo-2", "redo": "redo-2", "debug": "bug", "break": "circle-dot", "clear": "circle-x", "translate": "file-cog",
    "build": "hammer", "stop": "square", "options": "settings-2", "reset": "rotate-ccw", "run": "play", "pause": "pause",
    "into": "arrow-down-to-dot", "over": "redo-dot", "out": "arrow-up-from-dot", "cursor": "text-cursor-input",
    "command": "terminal", "disasm": "binary", "regs": "cpu", "stack": "list-tree", "memory": "memory-stick", "serial": "monitor",
    "select": "mouse-pointer-2", "wire": "spline", "add": "plus", "delete": "trash-2", "rotate": "rotate-cw",
    "zoom-in": "zoom-in", "zoom-out": "zoom-out", "fit": "maximize", "step": "step-forward", "light": "sun", "dark": "moon",
    "down": "chevron-down", "close": "x", "warn": "triangle-alert", "ok": "circle-check", "sheet": "circuit-board", "code": "code",
    "split": "columns-2", "camera": "camera", "video": "video", "look": "layers", "code-side": "panel-left", "info-side": "panel-right", "find": "search", "edit": "pencil", "film": "circle-dot",
    "lab": "flask-conical", "theme": "palette", "mark": "bookmark", "line": "hash", "swap": "replace", "part": "cpu", "about": "info", "update": "refresh-cw", "quit": "log-out",
    "plain": "scan", "pass": "circle-play", "enter": "corner-down-left",
    "kind-func": "square-function", "kind-var": "variable", "kind-bit": "toggle-right", "kind-type": "braces", "kind-word": "letter-text", "kind-block": "zap", "kind-file": "file-code", "kind-macro": "hash", "goto": "locate",
}

def num(v): return round(float(v) * 10)

def arc(x0, y0, rx, ry, turn, large, sweep, x1, y1):
    if rx == 0 or ry == 0: return [(x1, y1)]
    t = math.radians(turn); c, s = math.cos(t), math.sin(t)
    dx, dy = (x0 - x1) / 2, (y0 - y1) / 2
    px, py = c * dx + s * dy, -s * dx + c * dy
    k = px * px / rx / rx + py * py / ry / ry
    if k > 1: rx, ry = rx * math.sqrt(k), ry * math.sqrt(k)
    q = max(0, (rx * rx * ry * ry - rx * rx * py * py - ry * ry * px * px) / (rx * rx * py * py + ry * ry * px * px))
    q = math.sqrt(q) * (-1 if large == sweep else 1)
    cx, cy = q * rx * py / ry, -q * ry * px / rx
    ox, oy = c * cx - s * cy + (x0 + x1) / 2, s * cx + c * cy + (y0 + y1) / 2
    a = math.atan2((py - cy) / ry, (px - cx) / rx); b = math.atan2((-py - cy) / ry, (-px - cx) / rx)
    d = b - a
    if sweep and d < 0: d += 2 * math.pi
    if not sweep and d > 0: d -= 2 * math.pi
    n = max(2, math.ceil(abs(d) * max(rx, ry) / 1.1))
    out = []
    for i in range(1, n + 1):
        u = a + d * i / n
        ex, ey = rx * math.cos(u), ry * math.sin(u)
        out.append((c * ex - s * ey + ox, s * ex + c * ey + oy))
    return out

def path(d):
    # Arc flags may be written without separators, as in "a2 2 0 012 2".
    toks = re.findall(r"[MmLlHhVvCcSsAaZz]|-?(?:\d+\.\d+|\.\d+|\d+)", d)
    i, x, y, sx, sy, cmd, lines, cur, last = 0, 0, 0, 0, 0, None, [], [], None
    def take(n):
        nonlocal i
        v = [float(t) for t in toks[i:i + n]]; i += n; return v
    while i < len(toks):
        if toks[i].isalpha(): cmd = toks[i]; i += 1
        rel, c = cmd.islower(), cmd.upper()
        bx, by = (x, y) if rel else (0, 0)
        if c == "Z":
            cur.append((sx, sy)); x, y = sx, sy; continue
        if c == "M":
            if cur: lines.append(cur)
            a, b = take(2); x, y = bx + a, by + b; sx, sy = x, y; cur = [(x, y)]; cmd = "l" if rel else "L"; continue
        if not cur: cur = [(x, y)]
        if c == "L": a, b = take(2); x, y = bx + a, by + b; cur.append((x, y))
        elif c == "H": x = bx + take(1)[0]; cur.append((x, y))
        elif c == "V": y = by + take(1)[0]; cur.append((x, y))
        elif c in "CS":
            if c == "C": a = take(6); p1 = (bx + a[0], by + a[1]); a = a[2:]
            else: a = take(4); p1 = (2 * x - last[0], 2 * y - last[1]) if last else (x, y)
            p2, p3 = (bx + a[0], by + a[1]), (bx + a[2], by + a[3])
            for k in range(1, 7):
                t = k / 6; m = 1 - t
                cur.append(tuple(m ** 3 * o + 3 * m * m * t * p + 3 * m * t * t * q + t ** 3 * r for o, p, q, r in zip((x, y), p1, p2, p3)))
            x, y = p3; last = p2; continue
        elif c == "A":
            a = []
            for k in range(7):
                if k in (3, 4) and len(toks[i]) > 1: a.append(float(toks[i][0])); toks[i] = toks[i][1:]
                else: a.append(float(toks[i])); i += 1
            ex, ey = bx + a[5], by + a[6]
            cur += arc(x, y, a[0], a[1], a[2], a[3] != 0, a[4] != 0, ex, ey); x, y = ex, ey
        last = None
    if cur: lines.append(cur)
    return lines

def strokes(tag, a):
    f = lambda k, o=0: float(a.get(k, o))
    if tag == "path": return path(a["d"])
    if tag == "line": return [[(f("x1"), f("y1")), (f("x2"), f("y2"))]]
    if tag in ("polyline", "polygon"):
        v = [float(t) for t in re.findall(r"-?[\d.]+", a["points"])]
        pts = list(zip(v[::2], v[1::2])); return [pts + pts[:1] if tag == "polygon" else pts]
    if tag == "circle":
        x, y, r = f("cx"), f("cy"), f("r"); return path(f"M{x - r} {y}A{r} {r} 0 0 1 {x + r} {y}A{r} {r} 0 0 1 {x - r} {y}")
    if tag == "rect":
        x, y, w, h, r = f("x"), f("y"), f("width"), f("height"), f("rx", a.get("ry", 0))
        return path(f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}")
    raise SystemExit(f"unknown shape {tag}")

nodes = json.load(open(sys.argv[1]))
out = ["/// Line icons for the modern look, from Lucide (ISC licence, see licenses/lucide.txt).",
       "/// Generated by scripts/icons.py; edit that instead.", "namespace studio", "",
       "priv struct Outline { name: str, lines: str }", "", f"const OUTLINES: [Outline; {len(ICONS)}] = ["]
for name, source in ICONS.items():
    parts = []
    for tag, attrs in nodes[source]:
        for line in strokes(tag, attrs):
            if len(line) == 2 and math.dist(*line) < 0.2: line = [line[0], (line[0][0] + 0.2, line[0][1])]
            parts.append(" ".join(f"{num(x)} {num(y)}" for x, y in line))
    out.append(f'    Outline {{ name: "{name}", lines: "{";".join(parts)}" }}')
out += ["]", ""]
open("pkg/studio/icons_modern.blood", "w").write("\n".join(out))
