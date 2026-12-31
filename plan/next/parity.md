# Legacy parity checklist

`x` is done, `~` is partly done. Sizes are in logical pixels.

## beil

Measured in the running original. Left out on purpose: entries that need Arm's own services, shown grey as the original shows what is unavailable.

### Look

- [x] Rows: menu 23, toolbar 28, pane title 20, document tabs 27, register header 21, source, register and memory rows 16, status bar 19, splitters 4. Left dock 205 wide.
- [x] Debug layout: disassembly 146 high above the source; below, command and call stack share the width equally, 166 high. Build output 146.
- [x] Editor colours: margin `E8E8E8`, fold margin `F8F8F8`, current line `DEFEE6`, keywords `0000FF`, `sbit` and similar `B00040`, comments `007F00`, numbers `007F7F`, strings `7F007F`, preprocessor `7F7F00`.
- [x] Changed registers `0078D7` with white text. Current disassembly line `FFFF00`. Source lines in the disassembly are red-brown.
- [x] Coverage: executed `008000`, not executed `C0C0C0`.
- [x] Red breakpoint with a dark border, still visible under the yellow arrow. Hollow when disabled.

### Menus and toolbars

- [x] File, Edit, View, Project, Flash, Debug, Peripherals, Tools, SVCS, Window, Help. Entries that make no sense here stay grey.
- [~] File toolbar: new, open, save, save all, cut, copy, paste, undo, redo, back, forward, four bookmark buttons, indent, unindent, comment, uncomment, find in files, search field, find, debug, breakpoint buttons. Back, forward and find in files are grey.
- [~] Build toolbar (editing only): translate, build, rebuild, batch, stop, download, target box, options, manage. Batch, stop, download and manage are grey.
- [x] Debug toolbar (debugging only): reset, run, stop, into, over, out, to cursor, show statement, then the panes.

### Editing

- [x] Find `Ctrl+F`, replace `Ctrl+H`, find next `F3`, go to line `Ctrl+G`.
- [x] Bookmarks: `Ctrl+F2`, next `F2`. Diagnostics: `F4`, `Shift+F4`, and a double click on an output line.
- [x] Folding for blocks. An asterisk on a changed document's tab.
- [x] Project tree: project, target, source group, file, with plus and minus boxes.

### Debugging

- [x] Registers in the original's order: r0 to r7; a, b, sp, sp_max, dptr, PC $, states, sec (8 decimals), psw. `psw` opens to show its flags. A double click edits a value.
- [x] Break list `Ctrl+B`, disable `Ctrl+F9`, remove all `Ctrl+Shift+F9`.
- [x] Call stack with locals: name, location or value, type.
- [x] Watch window with editable names.
- [~] Memory fills the width with as many bytes as fit. `D:`, `I:`, `X:`, `C:`. One memory window, not four.
- [x] Command window with a strip of matching commands.
- [ ] Logic analyzer beside the disassembly. Not built; `trace_start` writes a waveform file instead.
- [x] Stepping by instruction while the disassembly has focus.

### Dialogs

- [x] Port 208 x 115: latch and pins, each with a value and eight boxes.
- [x] Interrupt system 343 x 294, serial channel 204 x 213, timer 0 and 1, 210 x 275.
- [~] Options for target 640 x 475, `Alt+F7`: device, target (Xtal), output (create HEX file), debug. Device and clock can be changed; the rest shows what the toolchain does.

### Status bar

- [x] Help text, Simulation, `t1: 0.00039400 sec`, `L:8 C:1`, CAP NUM SCRL OVR R/W.

## broteus

From the maker's manuals. Not compared with the running program.

- [x] Colours: sheet `E0E0D0`, bodies `C9C9AB`, outlines `810101`, wires `014101`, border `0000C0`.
- [x] Menus: File, Edit, View, Tool, Design, Graph, Debug, Library, Template, System, Help.
- [~] Mode strip: selection, component, junction, wire label, text, bus, subcircuit, terminals, pins, graph, popup, generator, probe, instruments, then the drawing tools; rotation and mirror buttons beside it. Selection, component, wire branching, label, terminals, instruments, rotation and both mirrors work. The other modes are grey. A horizontal reflection saves as `mirror: x`. A vertical reflection combines it with a half turn.
- [x] Overview becomes a preview of the chosen part. Blue sheet edge, green visible area; a click moves the view.
- [x] Device picker with search, categories, results and a preview. A double click adds to the device list; the picker stays open.
- [~] Wiring straight from a pin, with corner anchors, right click to undo one, `Ctrl` for free lines, junction dots, wire labels. A pin can join an existing wire. In wire mode a branch can also start on a wire. Routes are automatic, with no hand-placed corners or free lines.
- [x] Edit component: reference, value, program file with a browse button, clock.
- [~] Undo and redo, block select, copy, move and delete. Dragging empty sheet moves it, as people expect today; `Shift` with a drag draws the block. Right click menu. Ctrl+X/C/V use a private sheet clipboard. Internal nets and rails survive paste, external signal connections do not. A block containing the processor cannot be copied because a lab has one processor.
- [~] Keys: `P`, `G` grid (dots, lines, off), `R` redraw, `F5` centre, `F6`, `F7`, `F8` zoom, `F12` run, `Ctrl+F12` debug, `Pause`, `Shift+Pause` stop. Middle button pans. `Pause` is not reported by Blood, so `Esc` and `Shift+F12` stand in.
- [x] Play, advance by a set time, pause, stop. Yellow pins when two outputs fight.
- [~] Status bar: sheet, messages, coordinates; simulated time and load while running. Two rows separate transport from sheet coordinates. The live load is the share of wall time spent advancing the simulation, sampled over at least 250 ms. It is not system CPU usage.

## Runs measured against Keil

On 31 December 2026 the three sample labs were built unchanged with C51 9.60.7 and run in µVision 5.38's simulator. The same HEX files were then replayed in `mcs51`, comparing the cycle, port latches and address of each port write.

| Lab | Writes compared | Result |
| --- | --- | --- |
| LED blink | 3 over 1.2 s | Same cycle, ports and final registers |
| 16x2 LCD | 100 | Same cycle, ports and final registers; the text is out at cycle 95,134 in both |
| Keypad and serial | 24 | Original scan intervals matched. After the serial fix, writes to SBUF at cycles 429 and 1,417, scan at 7,348 and PC 0x084F at cycle 20,528 match the Keil capture |

[chosen] For serial modes 1 and 3 with internally clocked, ungated Timer 1 in mode 2, use the nominal reload period from the frame start. The keypad program leaves TL1 at zero, which previously delayed the second write to cycle 1,641. Timer 1 itself still counts from zero, with its first overflow at cycle 256. Timer 2 and external clocks retain their own timing.

The replay used the original captured binaries. The LCD sample text has since changed. The Windows builds of both apps embed their own icon so the title bar does not depend on a shortcut.

Proteus has not been measured. The LCD and the board follow the HD44780 datasheet and the vendor's manuals.
