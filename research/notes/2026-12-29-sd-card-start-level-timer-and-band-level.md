---
date: 2026-12-29
status: camera-tested
areas: [start-up, screen-info, borders]
branch: fix/sd-late-start-leftovers
issues: [223]
---

## Level line and Border band (camera-tested)
The repairs that only a late load needed were removed again: the [start-up hold](2026-12-29-sd-build-start-up-hold-built.md) made them unneeded.

The card's code goes in after the camera has started. Three things the camera had set up by then stayed as stock.

### Faults on the SD build of `main`
Seen in om-emu at 67f606d8, unless a line says otherwise.
- **Level line.** The camera makes refresh timer 11 when live view starts, at 200 ms. `.hook_lvt` came too late, so
  the line moved at the camera's pace until live view started again: 0 extra refreshes with the line on the screen.
- **Border band at the viewfinder.** The camera had set OSD1 to its own level 89. The first half-press after the load
  drew the band at that level, see-through. It stayed until the menu, playback or the eye sensor set the level again.
- **Level line flickers, with a short line low in the center (camera, on some starts).** The line alternates between
  widgets 12105 and 12095. Read over USB while it flickered: 12095 had the line's box (110,40,680,520), 12105 the
  camera's (446,402,17,52), 53 pictures drawn and one box put right. So every second picture was a scrap. om-emu shows
  it when the body is 1 degree off level at power-on, to either side, and not at 0.5, 2 or 4. The camera's own gauge
  then has that widget lit, and never sets its picture again, so `hzc_rep` did not see it. The menu remakes the panel,
  which ends it. The same code is on `main`.

### The repairs
- `hz_late` is 0 in the build. Only CADUCEUS.BIN's word table sets it to 1 (`build_sd.py`, `marks`), as
  `cr_sdl`. The flashed build pays one load and compare. The flashed loader is unchanged (4a92c2f4).
- `hz_remk` (`level.s`), called once from `pm_look`: when the timer runs, it stops it, then makes and starts it as the
  camera does, with `hz_tcb` at 50 ms. When it does not run, the next live view makes it through `.hook_lvt`.
- `hzc_rep` (`levelmenu.s`) also checks the box when the widget is drawn: the picture lookup called at 0x610daa18, MDR
  0x610daa1f, the widget at (16,sp). That draw is cut to the old box, so it gets the empty picture, and `hz_qm` = -1
  makes the next update swap widgets.
- The band, as camera-tested below: `bz_evi` set OSD1 to 128 at its first draw in the viewfinder. `el_sd` has since
  replaced that and sets it right after the start, emulator only: see [SD start
  compared](2026-12-29-sd-card-start-compared-with-the-flashed-build.md).

### What to know
- The timer's argument is the state machine. `pm_look`'s (40,sp) is another object, seen in om-emu,
  so `hz_remk` reads the argument from the timer's own record, before the stop frees it.
- `pm_look` runs in the task that starts and stops the timer, so the camera cannot stop it halfway through. In om-emu
  0x610ba015, 0x6109ff56 and 0x6109ffb1 ran only in task 165, over live view, menu, playback and the panel.
- None of our hooks run in that task on a plain refresh. With no button pressed after the load, the line keeps the 200 ms
  pace until the first press. Doing it from another task could leave the timer running after live view ends.
- om-emu, 1 degree to the left and held still: the camera's gauge stays until the first move of 0.2 degree.
- Trace: made again once, with the camera's argument. The menu stops it, and leaving the menu makes it through
  `.hook_lvt`.

### Camera, 2026-12-29, SD build of this branch: passed
Started several times about 1 degree off level, to both sides: the line stays whole, and follows faster after the first
press. The Border band is solid at the viewfinder after a start. The camera's own gauge still shows briefly first: it is
on the screen before the card's code is in.

### Tests (`tools/test/sdcard41_test.py`)
- `level-line-refreshed-faster-after-the-load`: fails on the build of `main`, passes with the repair. The band's level
  is now checked by `viewfinder-style-bar-at-full-level-after-the-load`.
- `level-line-whole-when-the-cameras-gauge-had-its-widget-lit`: fails without the draw check, passes with it.
- `hooks-wait-for-a-page-being-drawn` failed on `main` too: since the om-emu update its OK press at 190 ms came at the
  wrong moment. At 100 to 140 ms the GUI is drawing when the hooks are due, so the test now presses at 120 ms.
