# Leukemia

`beil` (8051 IDE and debugger) and `broteus` (schematic simulator), written in Blood. Both are thin mains over the same `studio` package. `README.md` has setup and use.

## Layout

| Path | Owns |
| --- | --- |
| `pkg/mcs51` | CPU core, A51 assembler, disassembler, Intel HEX |
| `pkg/board` | Schematic format, parts, nets, HD44780, wire routing, board simulation |
| `pkg/lab` | Keil C translation, SDCC builds, the debugging session, JSON reports |
| `pkg/studio` | Methods, command line, JSON API, MCP, both looks, pictures, video, the window |
| `apps/preview` | Renders every view in both looks to `build/looks/` |
| `labs` | Sample labs, also used as test fixtures |

## Commands

```sh
. scripts/env                 # sets PATH and the C compiler wrapper
blood check                   # types and lint
blood test studio             # one package; run packages in parallel
scripts/build                 # both programs into build/
blood build preview.main -o build/preview && build/preview labs/lab2-lcd-16x2 "run 1s"
```

Run `blood pkg lock` after changing a `package.blood`.

## Rules that are easy to break

- **Methods:** add one to the table in `pkg/studio/methods.blood` and handle it in `dispatch.blood`. The command line, API, MCP and guide follow by themselves.
- **Legacy parity:** `plan/next/parity.md` lists what matches the original programs and what does not. Commands with no counterpart are `Cmd.Absent` and stay grey. Tick only what works.
- **Swapping looks keeps everything.** Both looks draw the same `Desk`; never keep lab state in one look.
- **Schematic edits** go through `Desk.apply`, which keeps the old plan for undo.
- **Windows paths:** Blood's `std.path` splits on `/` only. Pass paths from outside through `lab.slashes`.
- **Two looks:** `legacy*.blood` follows the lab programs; `modern*.blood`, `finder*.blood` and `assist*.blood` are our own design. Light is the default theme. Modern beil shows no board (`Desk.only_code`); modern broteus shows both. Its keys are in `modern_shortcut`, its commands in `commands`, and new colours belong in `Hue`, for dark and light.
- **Zoom:** event positions are shrunk by `Desk.size` before `handle`, so drawing code never needs to know it.
- **Captures are legacy only.** `Camera` always paints the legacy look, without pointer or open menu.
- **Captures must repeat exactly.** Nothing drawn may depend on wall-clock time. Only `window.blood` reads the real clock.
- **Redraws:** a scene keeps its old frame until `scene.invalidate()`. Call it when app data changes.
- **Drawing order** inside one node is boxes, triangles, then text. Something that must cover text needs its own sheet.
- **Whole pixels:** the window paints at the screen's own scale, such as 125%. `Paper.zoom` is pixels per point, and `stage.blood` puts edges on whole pixels. Never pass a fixed `1.0` for a live window.
- **Blood draws triangles with hard edges.** Use `p.line` and `p.tri`, which add a soft rim.
- **Pointer targets** are recorded while painting (`p.hit`), so what is drawn and what is clickable cannot drift apart.
- **`Desk` is linear.** Close it on every path; in tests, send keys and clicks instead of calling fallible commands.
- **Builds** run in a private temporary folder and only the `.hex` lands in the lab's `out/`, so parallel runs are safe.
- **Buttons with words** in the modern look come from `word_button`, tooltips from `draw_tip`. Do not draw your own.
- **Editor help** lives in `assist.blood` (what to offer, from the text alone) and `assist_view.blood` (how it looks), and is modern only. `window.blood` decides when typing or the pointer has paused.
- **Site pictures:** `build/preview site LAB` draws the modern ones to `build/looks/site-*.png`.
- **Small pictures of the interface** are real frames: paint a `Paper`, then `p.miniature` it. Never ship a screenshot inside the program.
- **Alt with a letter** arrives as a key on Windows but as text on Linux and Mac; see `from_input`.
- **`icons_modern.blood` is generated** by `scripts/icons.py`. Do not edit it.
- **Updates** are done by `install/install.sh --update` and `install/install.ps1`, served from the site, so old versions always run the newest ones: keep their arguments and the one-line state file working. `update.blood` only starts them and shows the card. `scripts/ci/update` checks them.
- **Pushing releases.** A push to `master` that touches the programs and passes every check becomes the latest public release. The version comes from the run number; leave `VERSION` at its development value.
- Never add vendor artwork, icons or code. Never name real students in labs.

After a visual change, render with `preview` and look at the pictures in both looks.
