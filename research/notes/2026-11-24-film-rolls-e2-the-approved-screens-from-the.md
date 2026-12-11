---
date: 2026-11-24
status: emulator
areas: [film-rolls]
seq: 242
---

## Film Rolls E2: the approved screens from the card (2026-11-24; emulator: loading only, the drawing camera-only)

- **Owner approved** the three screens of `firmware/mkscreens.py` draft 1 (the end-of-roll slip, the rewind panel,
  "Not developed").
- **Size:** whole screens as one record were 9-15 KB (small lettering, quadratics flattened in 4 steps). Points within
  0.15 px of the outline are dropped (Douglas-Peucker on each closed contour; the S_16 grid is 0.25 px), ~45 % smaller,
  no visible change in the previews.
- **Pieces, not one record per state:** a screen's numbers, gold frames and bar change with the roll, so
  `OM3MOD/FILMROLL/SCREENS.BIN` (same 'OM3R' index as ROLLART.BIN; 443 pieces, 368 KB; entry numbers in the build's
  `frscreens.inc`) holds: slip per length, Not developed's base per length, its gold frames per (length, shot), the two
  counts ("17" right-aligned before "exposed ·", "19 to go" after it) per number 0..72, the rewind panel, its roll per
  film and length (the roll at 0.48), the big count per number, the bar per step 0..12.
- **frblock.s fb_art** chooses up to 4 entries and reads them into a page (SC_PAGE 10240 B, two heap buffers, the one
  not shown; +0 count, +4 1 = the roll's shared parts first, +8.. offsets, records from +24), publishes it, and fb_draw
  (CPU 1) draws the page. With DRAW.TXT: row step 1..11 → rewind (frames to wind back = shot - shot x step / 12, as
  x 5462 >> 16, exact to 792); fc_lock 2 → the slip; DRAW.TXT's first byte `N` and frames shot → Not developed (test
  only). Else the roll (ROLLART.BIN). fb_art now also runs from rl_idle (CADLOG, quiet polls) so a rewind step shows
  without a half-press; fb_abz (set under LOCK) keeps the two tasks apart.
- **Fixed on the way:** fb_art's frame was 32 with locals at (16) and (20), the saved registers' slots (the frame rule:
  locals 4..N-17); now 64.
- **Flash unchanged:** E1479999.BIN is fr6's (94730fcb…): only the card files change ("flash once").
- Test `film-roll-screens-from-the-card` (the choice and loading, through the log's "roll drawing K"). Whether the
  renderer draws them, and where on the screen: camera.
