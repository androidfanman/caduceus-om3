---
date: 2026-12-24
status: analysis
areas: [buttons-dials, menus]
branch: claude/project-thread-1vdzig
issues: [250]
stock-index: none
---

## #250 Dial Swap and Picture Mode before Off in the Button Function lists (emulator run pending)
Owner's ask: the two choices we add come before Off, not after it. The order is now Dial Swap (3990), Picture Mode
(3991), Off (3200), in the stills and the movie lists.

- **Change:** `build.py` `dial_swap_menu` inserts the two codes at Off's place instead of the place after it, in the
  allowed codes, the pickers' name / picture / help lists and the rows' value pictures. The lists keep their length, and
  a button's setting is saved as a code, so buttons already set keep their function (analysis).
- **Side effect:** Off moves on by two places in the picker (4 wide), so walks that start from Off change. The test
  walks in `emu_test.py` and the tour's Delete walk (`research/showcase/make.sh`) were changed to match.
- The movie arrow pad's own short lists still have neither choice, as before.
