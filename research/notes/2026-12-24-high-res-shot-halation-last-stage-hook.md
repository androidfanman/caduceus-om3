---
date: 2026-12-24
status: analysis
areas: [halation, borders, shading, stock-reuse]
branch: claude/project-thread-6c80yy
issues: [229]
---

## High Res Shot has no Halation: our pass hooks a stage its photos do not have
- **Wrong cause, failed on the camera (2026-12-24):** High Res Shot jobs never reach this work list. See
  `2026-12-24-high-res-shot-has-its-own-development-route.md`. The big-photo drawing below still stands (emulator).
- **Seen on the camera (#229):** a combined High Res Shot photo (8160x6120) has no glow, and the debug log counts none of our
  passes on it. A normal photo, or a High Res Shot that failed to combine (5184x3888), has the glow.
- **Cause (analysis):** the work-list builder (0x604b8c80, called at 0x604b9293 for Soft Focus) takes a pair of routines for
  each effect: one for "more stages follow", one for "last stage". For Soft Focus they are 0x604be2aa (word at 0x604b9288,
  our `g_sf`) and 0x604be445 (word at 0x604b928e, never hooked). A COLOR still has job flag 0x80000 (set at 0x604b3bf4), which
  adds a stage after Soft Focus. A nonzero request byte +45, +49 or +52 clears that flag (0x604b3c17..0x604b3c55). +45 is set
  at 0x60555bff for composite developments, so Soft Focus is then the last stage. Not proven: which sequence number High Res
  Shot has. Other composites (HDR, focus stacking, Live ND) may take the same path.
- **Side effect (analysis):** the camera's own Shading was already taken over for these photos (`xb_sh`), but our vignette
  never ran, nor did the Border.
- **Fix:** the word at 0x604b928e points at `g_sl`. `sl_run` runs `xb_gs` on the blend's sharp input, buffer 0x1000, in place,
  then goes on to the stock 0x604be445. The buffer is complete by then: the blur stage waited for it. Running the stock
  setup 0x604be2aa there instead would ask for a second full-size buffer (100 to 161 MB). CPU writes to that input reach the
  JPEG (camera probe g2, 2026-11-05). No CPU grain there: too slow at 50 MP. With Glow or Clarity on, the glow of Halation
  is mixed with the blend, so a little weaker than on a normal photo.
- **Big photos:** above 5184x3888 the map has 32 px cells, sampled every 2nd row and pair, with D, GAIN and the bright-frame
  grid by size (`hr_sizes`). Pass C makes its 16 px rows from it (`hr_up`), so the drawing is the same code. A row across the
  bus window's edge is drawn in two parts (`hr_ed`): an 80 MP photo is over 128 MB and always has one.
- **Match (model, `hr_match.py`, three made-up scenes):** against a normal photo of the same scene the whole glow has 0.84 to 1.01
  of the light at 5760x4320, 0.93 to 1.15 at 8160x6120 and 0.98 to 1.02 at 10368x7776. Single small lights vary more (0.4 to 2.3).
  The issue's numbers alone gave about half at 8160 and almost none at 5760: the bright-frame decision's cells were too
  large for the photo, and a small light was diluted in its cell.
- **Border and Shading** now take widths to 10368 (were 8192).
- **Debug log:** `photo-passes: ... last_stage=N` counts the photos that took the new path.
- **Left:** emulator tests, then the camera: does the hook run on a real High Res Shot, how long the pass takes, handheld and
  tripod, several in a row.
