<img src="assets/icon.svg" width="64" height="64" alt="">

# Leukemia

Two native 8051 lab tools, for people and for agents.

- **`beil`** is a C and assembly workbench with a debugger.
- **`broteus`** is a schematic editor that runs the board: LCD, LEDs, digits, keypads, buttons and a serial terminal.

They open the same lab folder, share one simulator, and need no Wine or Windows.

![broteus running the LCD lab](docs/broteus.png)

![beil stopped at a breakpoint](docs/beil.png)

## Why the name

The 8051 toolchains taught in most labs are heavy, Windows-only programs that need a virtual machine or Wine on Linux. These are light, native replacements that leave the rest of your system alone. The name is a playful nod to that: both tools are written in [Blood](https://github.com/anomalyco/blood), and nothing invasive is involved.

## Set up

| Needed | For |
| --- | --- |
| [Blood](https://github.com/anomalyco/blood) 0.0.28 and Clang | building the tools |
| [wgpu-native](https://github.com/gfx-rs/wgpu-native/releases) v29, in `~/.local/wgpu-native` or `/usr/local` | drawing |
| [SDCC](https://sdcc.sourceforge.net) 4.x | compiling 8051 C and assembly |
| ffmpeg with H.264 | recording video |
| Liberation Sans and Liberation Mono | text on Linux |

Set `WGPU_NATIVE` when wgpu-native is in another folder. Then:

```sh
scripts/build --release
build/broteus labs/lab2-lcd-16x2
```

On Linux, `scripts/install` builds both, puts them on your path in `~/.local/bin`, and adds them to the app launcher. Launched that way, labs live in `~/.local/share/leukemia/labs`. Run it again to update; your labs are kept.

Clang 23.1.0 to 23.1.7 can miscompile loops. The build works around it, and a newer Clang is better.

## Use the window

`build/beil LAB` or `build/broteus LAB` opens a lab. Either program can switch to the other view, or show both.

| Key | Does |
| --- | --- |
| Ctrl+B | Build (also F7 in `beil`) |
| F5 or F12 | Run, building first if needed |
| Esc | Stop |
| F11, F10, Ctrl+F11 | Step into, over, out |
| F9 | Breakpoint on this line |
| Ctrl+F5 | Enter or leave the debugger |
| Ctrl+P, Ctrl+R | Save a picture, start or stop a video |
| Ctrl+M | Switch between the legacy and modern look, also a button at the top right |

Both programs open in the modern look and remember your choice. The legacy look follows the layout students know from the lab. The modern look shows the same things with fewer controls. Pictures and videos always use the legacy look, so they match lab manuals.

## Use it from a script or an agent

Everything in the window is also a method. One table defines them all, so the command line, the JSON API and the MCP server always match.

```sh
# Build, run two simulated seconds, read the display, save a picture
build/broteus do labs/lab2-lcd-16x2 "run 2s" lcd "screenshot lcd.png"

# A 1080p, 30 fps H.264 video of the first five simulated seconds
build/broteus record labs/lab2-lcd-16x2 lcd.mp4 5s fps=30 width=1920 height=1080

# Press keys and read what the program prints
build/broteus do labs/keypad-serial "run 50ms" "tap K1 5" terminal

build/beil guide      # every method and its arguments
build/beil api LAB    # JSON lines on standard input and output
build/beil mcp LAB    # Model Context Protocol server
```

To add the server to an MCP client:

```json
{ "mcpServers": { "8051-lab": { "command": "/path/to/build/beil", "args": ["mcp", "/path/to/lab"] } } }
```

Video frames come from simulated time, not from a screen recording. The same lab gives the same file every time, however busy the computer is. For a longer film, `record_start`, any other steps, `hold` and `record_stop` record exactly what those steps do.

## A lab is a folder

```yaml
# labs/lab1-led-blink/lab.yaml, shortened
source: main.c
clock: 12MHz
parts:
  - {id: U1, type: AT89C51, at: [28, 8]}
  - {id: D1, type: LED-BLUE, at: [14, 32]}
nets:
  LED: [U1.P1.0, D1.A]
  GND: [GND, D1.K]
```

`build/broteus new labs/my-lab` creates a blank one. Add `from=lab1` or `from=lab2` to start from a ready lab. Wires are routed automatically. `build/broteus catalog LAB` lists the parts.

| Lab | Shows |
| --- | --- |
| [`lab1-led-blink`](labs/lab1-led-blink) | Lab 1: LED on P1.0, half a second on and off, timed by timer 0 |
| [`lab2-lcd-16x2`](labs/lab2-lcd-16x2) | Lab 2: a string on a 16x2 LCD at 12 MHz, data on P2, control on P3.2 to P3.4 |
| [`keypad-serial`](labs/keypad-serial) | Keypad, digit, 9600 baud terminal, external interrupt |

![The keypad lab](docs/keypad.png)

## What to expect

- **Timing** is counted in machine cycles, 12 clocks each, at the lab's own clock. The core is checked against uCsim for time, registers and program counter.
- **The compiler is SDCC, not Keil's.** Common Keil C (`sbit`, `code`, `interrupt`, `reg51.h`) is translated for you. Software delay loops take a different time than under Keil C51, because the compiled code differs. Use a timer when the time matters.
- **Empty delay loops are kept.** SDCC normally deletes calls to functions that do nothing but wait. The build turns that off.
- **The board is digital.** Levels, pull-ups and drive strength are modelled. Analogue voltages and currents are not, and capacitors and crystals are only drawn.
- **Fractional screen scales** such as 125% look soft on Wayland with Blood 0.0.28. Blood has merged [the fix](https://github.com/anomalyco/blood/pull/13545) for a later release.
- **Tested on Linux only.** It is written to be portable, but macOS and Windows have not been built or run yet.

## Credits

Modern icons are from [Lucide](https://lucide.dev), under the [ISC licence](licenses/lucide.txt). This project is not affiliated with Arm, Keil or Labcenter Electronics, and contains none of their code or artwork.
