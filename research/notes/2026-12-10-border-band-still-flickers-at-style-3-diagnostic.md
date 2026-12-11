---
date: 2026-12-10
status: camera-tested
areas: [borders, debug-log]
branch: feature/border-127
issues: [127]
---

## Border band: build 4927520 on the camera, and a diagnostic for the Style 3 flicker
- **Camera, build 4927520:** start-up fine. Styles 1 / 2 show the band at Border ±5, at the picture edges, also
  after the eye moves. The rear screen keeps the band in place after the viewfinder. At viewfinder Style 3 a press
  past -5 or +5 on the COLOR / FILM page still flickers the band. Everything else tested passed.
- **Cause not known (analysis):** the clear that `bz_spl` goes round (layer 0, 1024 wide, from
  `2026-12-09-border-band-flicker-past-5-at-viewfinder-style-3.md`) is not the one that flickers on the camera. om-emu
  also clears layer 0 900 wide (0,0 900 x 600) on the Picture Mode screen. `bl_band` now takes any layer-0 clear 800
  wide or wider (`CLR_MINW`) on that screen as a whole-screen one, so the 900-wide clear goes round the band too
  (emulator only). om-emu makes no redraw at all on a press past the end of the slider, so it cannot show the flicker.
- **Diagnostic build (branch `experiment/border-127-flicker-log`, not for main):** counters since power-on, written
  to `DEBUG.TXT` at each half-press on their own line, which starts `DIAG #127`. They count whole-screen layer-0
  clears on the Picture Mode screen and how many `bz_spl` went round, narrower layer-0 clears and the last one's rect,
  `bz_tr` redraws, `bz_page` calls, band found gone and band draws, `bz_old` clears, and `bz_osd1` (the OSD level
  setter). Camera test pending: open the Border row at Style 3, press past +5 five times, half-press, read the line.
