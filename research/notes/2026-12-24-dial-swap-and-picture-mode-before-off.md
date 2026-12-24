---
date: 2026-12-24
status: camera-tested
areas: [buttons-dials, menus]
branch: claude/project-thread-1vdzig
issues: [250]
stock-index: none
---

## #250 Dial Swap and Picture Mode before Off in the Button Function lists (new order camera-tested)
Owner's ask: the two choices we add come before Off, not after it. The order is now Dial Swap (3990), Picture Mode
(3991), Off (3200), in the stills and the movie lists.

- **Change:** `build.py` `dial_swap_menu` inserts the two codes at Off's place instead of the place after it, in the
  allowed codes, the pickers' name / picture / help lists and the rows' value pictures. The lists keep their length, and
  a button's setting is saved as a code, so buttons already set keep their function (analysis).
- **Side effect:** Off moves on by two places in the picker (4 wide), so walks that start from Off change. The test
  walks in `emu_test.py` and the tour's Delete walk (`research/showcase/make.sh`) were changed to match.
- The movie arrow pad's own short lists still have neither choice, as before.
- **Seen in om-emu:** the Delete row's picker opens on Off with Dial Swap, Picture Mode, Off on its last line, each with
  its own name, picture and help line. The tour's Delete walk still lands on the Digital Tele-converter.
- **Tests:** the 35 tests that walk the Delete, |o| or arrow rows and the 15 static checks pass. The 10 `dial-swap-*` and
  `picture-mode-button-*` tests with a changed walk and `lowest-ss-on-position-2-follows-dial-swap` are `caught` on the
  v0.42 build (the old order). That last one has its own walk to Dial Swap (`LS_DEL`), which the first full run found.

### The two labels on two lines
Owner: "dial swap and picture mode look really squished in their boxes".

- **Cause:** `mkicons.value_picture` draws one line with 31 px capitals and `word()` narrows it to 150 px. "Picture Mode"
  is about 200 px wide at the letter widths of the labels beside it, so it was squeezed by about a quarter.
- **The camera's own labels** (every page of the picker looked at): always one line, at most 158 px wide in a 170 x 62 box,
  long names shortened ("Focus BKT"). None has two lines.
- **Now:** `mkicons.value_picture2`, "Dial / Swap" and "Picture / Mode": 21 px capitals, lines 25 px apart, 60 px high,
  natural letter widths, filled from 0.25 coverage so that the thin strokes keep up with the labels beside them. The bold
  font looked too heavy, one line at natural widths needed 24 px capitals or less. The same picture serves the picker's box
  and the button's row (also 62 px high): nothing clipped in either.
- **Left alone:** the other `value_picture` labels (Normal, CRT, ART, COLOR, MONO, Lowest S/S, ISO Limit) are the same
  pixel for pixel. No new hook. `ds_buf` has about 2.8 KB free (0.4 KB before): the new pictures pack smaller.

### Camera test (2026-12-24): PASS
Test build 0.43-t1 (this branch combined with two other fixes, E1479999 e5f86436...). Owner: "everything else worked, the
slider and the changed positions of the dial swap and picture mode". Not said: which buttons, the movie list, the
viewfinder, how the two-line labels look, and whether buttons set before the update kept their function.
