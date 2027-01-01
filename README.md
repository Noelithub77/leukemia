<p align="center">
  <img src="assets/beil.svg" width="112" height="112" alt="beil">
  <img src="assets/broteus.svg" width="112" height="112" alt="broteus">
</p>

<h1 align="center">Leukemia</h1>

<p align="center">Keil and Proteus, but for every platform.</p>

- **`beil`** takes the place of Keil µVision: a C and assembly IDE with a debugger.
- **`broteus`** takes the place of Proteus: a schematic editor that runs the board, with LCDs, LEDs, digits, keypads, buttons and a serial terminal.

They open the same lab folder and share one simulator. No Wine and no virtual machine.

## Install

Linux and macOS:

```sh
curl -fsSL https://leukemia.allpyq.in/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://leukemia.allpyq.in/install.ps1 | iex
```

The programs are not signed, so Windows and macOS may ask before the first start.

![broteus running the LCD lab](docs/broteus.webp)

![beil stopped at a breakpoint](docs/beil.webp)

## Updates

Installed programs look for a new version once a day and install it in the background. A small card then offers to restart, which saves your work and reopens the same lab; if you leave it, the new version is there next time. "Check for updates" is in `Ctrl+K`, and in the Help menu of the legacy look.

Set `LEUKEMIA_UPDATE=off` in your environment to stop the automatic checks. Copies built from source never update themselves.

## Use

`beil LAB` or `broteus LAB` opens a lab. `beil` is the code and the debugger alone. `broteus` has the same editor beside the board, so there one window does everything.

The modern editor suggests names, registers and whole blocks as you type, shows what a call expects, and marks mistakes before you build. Rest the pointer on a word to see what it means, and its value while stopped.

| Key | Does |
| --- | --- |
| Ctrl+K | Find a command, lab or part |
| Ctrl+Enter | Run or pause |
| F10, F11 | Step over, into |
| Ctrl+Space, F12 | Suggest, go to declaration |
| Ctrl+B or Alt+S, Ctrl+I or Alt+D | Code, inspector |
| Ctrl+Shift+T, Ctrl+Shift+D | Pick a theme, dark or light |
| Ctrl with +, - or 0 | Zoom everything |
| Ctrl+M | Legacy or modern look |

On the board: `A` adds a part, `W` wires, `R` rotates, `E` edits, `F` fits, Space runs. On a Mac, Cmd works for all but Ctrl+M.

Both programs open in the modern look and remember your choice. `Ctrl+M` changes only the look: the lab, unsaved code, breakpoints and the running board stay as they are. The legacy look follows the menus, windows and keys students know from the lab. Pictures and videos always use it, so they match lab manuals.

Each program is a 4 MB file. With a lab open it uses about 73 MB of memory, and nearly half of that is the graphics driver. Measured on Linux as proportional set size, which splits shared libraries fairly between programs, on a fresh `broteus` window with nothing swapped out.

## Use it from a script or an agent

Everything in the window is also a method. One table defines them all, so the command line, the JSON API and the MCP server always match.

```sh
# Build, run two simulated seconds, read the display, save a picture
broteus do labs/lab2-lcd-16x2 "run 2s" lcd "screenshot lcd.png"

# A 1080p, 30 fps H.264 video of the first five simulated seconds
broteus record labs/lab2-lcd-16x2 lcd.mp4 5s fps=30 width=1920 height=1080

# Press a key and read what the program prints
broteus do labs/keypad-serial "run 50ms" "tap K1 5" terminal

beil guide      # every method and its arguments
beil api LAB    # JSON lines on standard input and output
beil mcp LAB    # Model Context Protocol server
```

To add the server to an MCP client:

```json
{ "mcpServers": { "8051-lab": { "command": "beil", "args": ["mcp", "/path/to/lab"] } } }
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

`broteus new my-lab` creates a blank one. Add `from=lab1` or `from=lab2` to start from a ready lab. Wires are routed automatically. `broteus catalog LAB` lists the parts.

| Lab | Shows |
| --- | --- |
| [`lab1-led-blink`](labs/lab1-led-blink) | LED on P1.0, half a second on and off, timed by timer 0 |
| [`lab2-lcd-16x2`](labs/lab2-lcd-16x2) | A string on a 16x2 LCD at 12 MHz, data on P2, control on P3.2 to P3.4 |
| [`keypad-serial`](labs/keypad-serial) | Keypad, digit, 9600 baud terminal, external interrupt |

![The keypad lab](docs/keypad.webp)

## What to expect

- **Timing** is counted in machine cycles, 12 clocks each, at the lab's own clock. The core is checked against uCsim for time, registers and program counter.
- **The compiler is SDCC, not Keil's.** Common Keil C (`sbit`, `code`, `interrupt`, `reg51.h`) is translated for you. Software delay loops take a different time than under Keil C51, because the compiled code differs. Use a timer when the time matters.
- **Empty delay loops are kept.** SDCC normally deletes calls to functions that do nothing but wait. The build turns that off.
- **The board is digital.** Levels, pull-ups and drive strength are modelled. Analogue voltages and currents are not, and capacitors and crystals are only drawn.
- **Every change is checked** on Linux, Windows Server 2025, and Apple silicon Macs with macOS 15 and 26. Intel Macs need a build of your own.
- **SDCC for Windows** 4.5 and 4.6 ship without a working preprocessor name. The programs keep a corrected copy in their own folder, so nothing needs doing.

## Build from source

| Needed | For |
| --- | --- |
| [Blood](https://github.com/anomalyco/blood) 0.0.30 and Clang | building the tools |
| [wgpu-native](https://github.com/gfx-rs/wgpu-native/releases) v29, in `~/.local/wgpu-native` or `/usr/local` | drawing |
| [SDCC](https://sdcc.sourceforge.net) 4.x | compiling 8051 C and assembly |
| ffmpeg with H.264 | recording video |
| Liberation Sans and Liberation Mono | text on Linux |

Set `WGPU_NATIVE` when wgpu-native is in another folder. Then:

```sh
scripts/build --release
build/broteus labs/lab2-lcd-16x2
```

On Linux and macOS, `scripts/install` builds both and installs them the way the one-line installer does. Installed programs keep labs in `~/.local/share/leukemia/labs`. Run it again to update; your labs are kept.

Clang 23.1.0 to 23.1.7 can miscompile loops. The build works around it, and a newer Clang is better.

## Why the name

Blood cancer starts with a mutation. So did these: Keil became **b**eil and Proteus became **b**roteus. Rewritten in [Blood](https://github.com/anomalyco/blood), they survive anything.

The illness itself is no joke. If you can, give blood.

<sub>Flow, converge, pierce.</sub>

## Licence

[GPL-3.0](LICENSE).

## Credits

Modern icons are from [Lucide](https://lucide.dev), under the [ISC licence](licenses/lucide.txt). The [web page](https://leukemia.allpyq.in/) credits its sources in [NOTICE](NOTICE). This project is not affiliated with Arm, Keil or Labcenter Electronics, and contains none of their code or artwork.
