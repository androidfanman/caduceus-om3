---
date: 2026-12-24
status: emulator
areas: [stock-reuse]
branch: feature/om-emu-bump-2
---

## Playback's film label after a step, and the level line in the selfie position (emulator only)
- **Label, the bug:** photo 1 on COLOR 1 with no film, photo 2 on COLOR 1 with FILM 2. One step back from photo 2 left
  "FILM 2" and "COLOR 1" mixed. The detailed info screen sets the label through the choice setter 0x6128abe0, at
  0x61152282. The choice is COLOR 1 for both photos, and the setter draws nothing for a choice the widget holds. The
  clock's new area (from x 184) then draws the right part of the label only.
- **Do not confuse:** the calls at 0x61150a16 and 0x61152608 set the quality label ("M2 F"). The plain info screen has
  no picture mode label.
- **Label, the fix:** `.hook_pbl` calls `pb_lbs` (playfilm.s). When the photo's film (`pb_fn`) is not the last one,
  it goes on in `cr_lbs`' code (crop.s, `cr_lbr`), which sets another choice first. The crop label has worked this way
  on the camera since cb14.
- **Level line, the bug:** the camera's own gauge leans the other way in the selfie position. Our line did not.
- **Level line, the stock rule** (0x60b9cd86, in getSlope): the side tilt changes its sign when all of these hold.
  - 0x60aeb531 with d0 = 1 and d1 = 0 returns 1. It did in both monitor positions.
  - 0x60ae907a is not 0. It is 1 in the selfie position only.
  - Setting 678 is 1.
- **Level line, the fix:** `hz_mir` (level.s) makes the same three calls, and `hz_upd0` turns the side tilt round. This
  covers landscape and portrait. The forward / back tilt stays as it is, as in stock.
- **Tests:** `playback-label-follows-the-film-between-photos`, `level-horizon-line-in-the-selfie-position` and
  `level-line-in-portrait-in-the-selfie-position` fail on the build before the fixes.
- **Not checked:** neither fix has run on a camera.
