---
date: 2026-12-29
status: emulator
areas: [start-up, films, borders]
branch: fix/sd-late-start-leftovers
issues: [223, 286]
---

## SD and flashed starts compared (emulator)
The repairs that only a late load needed were removed again: the [start-up hold](2026-12-29-sd-build-start-up-hold-built.md)
made them unneeded. The Border band repairs (#286) stay, the flashed build needs them.

31 states were compared. Each state was set on the flashed build and saved. Both builds then started from the same
saved memory and card, and their screens were compared at nine points. The method finds the level line and Border
faults of [the late start entry](2026-12-29-sd-card-start-level-timer-and-band-level.md) on the older build.

### Faults found with the level line repairs in
- **Film name.** With a film on, the shooting screen reads "COLOR 1*" until the first half-press after the load. The
  flashed build loads the films at the GUI's first state change (`el_go`) and shows "FILM 1" from the first frame. On
  the SD build that change came before our code, and the camera's GUI gets no event until a key
  ([films at start-up](2026-11-14-films-at-start-up-from-the-camera-s-memory.md), camera logs). C1's film and Color
  Swap's mark are the same fault.
- **Info bar at viewfinder Styles 1 / 2.** It is on OSD1, which the camera had set to level 89. The earlier repair ran
  only when a Border was drawn, so without one the bar stayed dimmer than on the flashed build until the menu.

### The repair
- `k_wake` (`v41.s`) runs right after the hooks go in. On the shooting screen (GUI state 0x0108, photo and video) it now
  sends the camera's own event 0x971e with parameter 1, twice. Stock sends it at a half-press, and the screen asks for
  its labels again.
- `el_sd` (`earlyload.s`), once from `gx_map` at the first event: OSD1 to 128 with the viewfinder on. `gx_map` then
  loads the films (`el_go`). The second event draws the name with the films in. `el_late` is set only by
  CADUCEUS.BIN's word table.
- The flashed loader is unchanged (4a92c2f4). The flashed build pays one load and compare at each GUI event, and
  `gx_map` now saves its registers once, which is 156 bytes smaller.
- Trace: 0x971e, `el_sd`, `el_go`, `sd_load`, the name asked for (0x3d5e), 0x971e, asked for again (0x3d5a).

### After the repair
19 of 31 states are the same at all nine points. What still differs:
- Border: the wait for the first half-press was the flashed build's own rule. It is gone now, see below.
- The dial mark on the shutter speed with ISO-A Lowest S/S on a dial comes at the first half-press.
- Mode dial moved to C1 while the camera was off: the rear settings panel reads "FILM 2*" until the first half-press.
- Video: the blinking ISO value and the focal length shown for a moment, caught at different times.

### What to know
- om-emu loads the card at the first half-press, not by itself. A screen before that press is stock, not a fault.
- Saved cards hold the build's files. Put the new build's files on them before a run, or it tests the old code.
- The display chip's color tables have two banks. The SD start makes one more update, so it uses the other bank, with the
  same values.
- With XPan and a live picture (`scene:on`) om-emu shows the whole picture after an SD start. The camera shows the crop
  right ([scs1](2026-12-20-sd-card-build-scs1-on-the-camera.md), camera-tested).

### Tests (`tools/test/sdcard41_test.py`)
`film-name-right-after-the-load-with-nothing-pressed` and `viewfinder-style-bar-at-full-level-after-the-load`: both
fail without the repair and pass with it. Not yet on a camera.

## The Border band at switch-on (#286)

- **Camera-tested on package label 61f6452b, before this fix.** Border +3, eye at the viewfinder. Style 1: no band at 3
  of 5 starts, and no half-press brought it back. Style 3: a band at all 5 starts, 2 before the half-press, 3 after.
- **Lost band (emulator trace).** At Style 1 the camera draws the left frame line, `bl_band`'s trigger, only at the first
  half-press. A band lost or not drawn then stayed off. At Style 3 the line is drawn again at each half-press.
- om-emu never lost the band by itself. What took it on the camera is not known.
- Not known either: what ended `el_hold` before a half-press at 2 starts.
- **Fix.** `bl_gv` no longer waits for `el_hold`, only for the films (STATE, which `el_go` sets after all ten sections are in).
  `bb_due` makes `bl_band` draw the band at the next rect of a live-view screen, whichever rect it is. It is set at
  switch-on, after `bz_off` and at each shutter event (`lg_pr`). A half-press does not pass `gx_map`.
  Only on the live-view panel (10): Picture Mode's page draws its own band, and live view's would stay beside a narrower one.
  A full layer-0 clear at any live-view state now redraws the band, not only at 0x0108.
- **Emulator.** 233 screens after key presses, rear and Styles 1 and 3, old build against new: 232 the same. The other is
  the magnify frame at Style 1, where a half-press now fills the gap the stock overlay left in the band.
- **Camera, on that fix (package label e5e6ca73).** The Border shows from switch-on, in the viewfinder and on the rear
  screen. It goes on the menu, playback, control panel and video, and follows the Picture Mode page down to 0. One fault: a
  gap in the middle of the bottom band at the viewfinder.
- **The gap.** In om-emu the camera clears a 91 px wide column in layer 0 as the magnify frame opens at Style 1, across the
  bottom band. That the same clear makes the gap at switch-on is a guess. `bl_band` now draws the band again after any
  small layer-0 clear that crosses it, on the live-view panel. Camera-tested on the SD card build: no gap at Styles 1 and 3,
  five starts each, and the band still goes on the menu, playback and control panel.
- **Band after the overlay on some SD starts (camera).** The log puts our hooks in at 1.34 to 1.41 s on 8 of 11 starts, and at
  1.96, 1.98 and 2.51 s when the card opened late. The camera draws its overlay by itself before that. The band cannot come
  sooner without holding the camera's overlay in the flashed loader.
