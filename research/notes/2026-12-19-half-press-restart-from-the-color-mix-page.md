---
date: 2026-12-19
status: emulator
areas: [bugs, tone-colour, menus, tooling]
branch: feature/imaging-perf
issues: [216]
---

## A restart at a half-press from the Color Mix page (open), and the camera's curve page flashing there (fixed, emulator only)
- **Seen on a camera**, twice, on builds of this branch (`out-perf-9`, `out-perf-11`; never released): red hue and
  saturation turned up on the Color Mix page (M, COLOR 1), a half-press right after, and the camera restarted.
- **Not seen since:** about ten tries on the branch's base, and two sessions on `out-perf-12` (as 11, with the crash
  note below). om-emu does not show it on any build.
- **The cause is not known, and not shown to be this branch.** Both sessions that crashed have `ev0 live 0` in the log
  (the first half-press came before the Fn lever went live at the end of start-up) and "entries on the camera's own
  values 1". The sessions without a crash have `live 1` and 0, the base's too, so the base was not tried that way.
- **The crash note** (`crashnote.s`, diagnostic): the camera's NMI entry (0x60030000 -> 0x60030114) prints the registers
  on its serial port through 0x6005b592 and waits for the watchdog. `.hook_nmi` (0x600301a5) first copies them, and the
  stack's first 16 words that may be code, to scratch RAM at 0x6103ef80, which a restart keeps. The next debug log
  prints them after the LEVEL line as CRASH NOTE. om-emu: a made-up fault gives the right words. Not yet seen on a camera.
- **The flash** (camera, `out-perf-12`): at such a half-press the camera's own tone curve page showed for a moment. The
  half-press first changes the GUI state to 0x0104, with the page still on the screen. `cv_gx` turned `cv_on` off there,
  so anything drawn again before the next state (0x0008) was the camera's page. `cv_gx` now leaves `cv_on` at 0x0104 and
  turns it off at the state after. The released code has the same fault. Whether it has to do with the restart is open.
- **Test:** `curve-pages-stay-ours-during-the-half-press`. It fails on `out-perf-12`.
- **Also seen** (camera, `out-perf-12`): right after switching on, Picture Mode takes a second or two to open, and the
  down arrow is slow. Not compared with the base yet.
