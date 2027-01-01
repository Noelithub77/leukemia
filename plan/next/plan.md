# What comes next

In this order. Settled choices are marked **[chosen]**.

## 1. Modern look

- **[chosen]** Code on the left, board on the right, one floating run bar, nothing else.
- **[chosen]** Code and inspector are sidebars that open and close. The inspector holds registers, memory, serial and disassembly.
- **[chosen]** `Ctrl+K` reaches everything: commands, labs, parts, and any method line. It shows each command's key.
- **[chosen]** Light by default, with a dark mode in matte black, blood red and muted gold. Remembered.
- **[chosen]** Modern beil is the code and the inspector, without the board.
- **[chosen]** broteus opens as one full workspace, with the code editor beside the board.
- **[chosen]** The code editor suggests, explains and checks as you type.
- Keyboard first, with the keys below. `Ctrl+M` switches looks **[chosen]**.
- `Ctrl` with `+`, `-` and `0` zooms the whole interface, in both looks.
- The first-run note follows the same style.

| Keys | Do |
| --- | --- |
| Ctrl+K | Find a command, lab or part |
| Ctrl+Enter, Space on the board | Run or pause |
| F10, F11, Shift+F11 | Step over, into, out |
| Ctrl+Space, F12 | Suggest, go to declaration |
| Ctrl+B or Alt+S, Ctrl+I or Alt+D | Code, inspector |
| Ctrl+1, 2, 3, 4 | Registers, memory, serial, disassembly |
| A, W, R, Del on the board | Add, wire, rotate, delete |
| Ctrl+Shift+D | Dark or light |

## 2. Legacy look: full parity with the originals

Measured from µVision 5.38 running the LCD lab, and from Labcenter's manuals. See [parity.md](parity.md).

## 3. Release

- Public repository, with releases built by GitHub for Linux, macOS and Windows.
- **[chosen]** Every change to the programs on `master` that passes all checks is released by itself as `0.1.N`, so the installers always give the latest.
- **[chosen]** Installed programs update themselves in the background once a day, then a card offers to restart.
- One command installs on Linux and macOS, with a small terminal menu: both programs are selected by default. An `.exe` installer on Windows.
- A site forked from Bloodcast's landing page.
