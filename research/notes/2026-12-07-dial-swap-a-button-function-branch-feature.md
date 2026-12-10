---
date: 2026-12-07
status: emulator
areas: [buttons-dials, releases]
branch: feature/dial-swap
seq: 272
---

## 2026-12-07: Dial Swap, a Button Function (branch `feature/dial-swap` on `try/v0.41-beta8`; emulator only, not camera-tested)

Owner's ask: a button function that switches the dials' jobs exactly as the Fn lever does in mode1 ("the swap should
be switching as in mode 1"), the lever still working and the two never out of step. Code: `firmware/src/dialswap.s`
(its header has the whole design), `build.py` `dial_swap_menu`, two lines in `editor.s` (strings and pictures chain),
`call ds_lev` in `fnlever.s` `fnl_flip` / `fnl_mv`.

What was found (analysis + emulator):
- The camera chooses the dial jobs in one place, `0x610835de` (called at `0x61083554`): position 2's tables only with
  Fn Lever Function mode1 (534 = 8) and the lever on 2. `ds_res` flips the answer while the swap is on; `ds_sel`
  (`0x610836d8`) does the same for exposure compensation's dial set-up.
- The shooting screen does not ask it. Two layers choose position 1 or 2 with the same stock test (534 in {4, 0},
  or the lever on 1, or `0x61246c97` = 1 -> position 1): three marks builders (`0x6124433d`, `0x61244ae3`,
  `0x61245084`) and the screen's state filler `0x6122d04b` (nine per-mode blocks: movie `0x6122d5b9 d67c d73f d802`,
  stills `0x6122d8c5 d986 da47 db08 db7e`). The filler writes the dial-job fields with a memcpy om-emu runs as HLE
  (a write watch does not see it). After a press in P, the filler takes its position-2 branch (`0x6122db53`) and the
  screen then uses the camera's own position-2 marks builder (`0x6124560a`), not the hooked ones.
- Redraw at once: a press sends what a lever move sends (object `0x612fcefd`, vtable +536, d0 = the lever position read
  through `0x612fcee9` +236), GUI message 65929.
- Button Function lists: 18 validator records (`0x6061912c` table) and 26 picker variants (11 stills, 15 movie) get
  copies with code 3990 just after Off (2026-12-07: after, not before, so every stock entry keeps its place). The movie arrow-pad lists 1281 / 1283 (7 codes) are left alone.
- om-emu: boots with Fn Lever Function = mode2 (534 = 4) and the lever on 2 (`lever:0`); Delete reaches the button
  functions (#97's note). In mode2 the Dial Function screen's position 2 can be edited with INFO there (no patch).
- Gotcha: `jmp 0x6122d65c` with a number assembles as a relative offset (the emulator crashed at boot). Use linker
  symbols (`DS_F_xxxx` in `editor.ld`).
- Every power-on starts unswapped (the owner did not say; the default chosen, theirs to change).

Tests (emulator): `dial-swap-press-switches`, `-front-dial-takes-position-2-job`, `-second-press-switches-back`,
`-screen-follows-at-a-press`, `-ended-by-the-lever`, `-not-assigned-leaves-the-dials`. Static check: 78 new menu-table
runs reviewed and added to `hooks.json`; the 18 validator records' pointers into `ds_buf` (section 5, before section 6
where the released `ar_list` already lives) listed in `LATE_RELEASED` as data words.

Not covered by the emulator: other buttons than Delete (om-emu's Fn / AF-ON keys do not reach the button functions),
S / M / A with real dials, movie, playback, the menu entry in movie, any timing. Open: the movie screen's special path
(`0x6122d2c9` / `0x6122d2ee`, lever id 1) is not hooked.

**Camera-tested 2026-12-07: PASS** (package dial-swap-1, a build of 9abf12f; owner: "that works amazing!!!"). Which of the
checklist's items (buttons, modes, movie, playback) were tried was not said; the card's log was written before any press.
