---
date: 2026-12-09
status: camera-tested
areas: [borders, screen-info]
branch: feature/border-127
issues: [127]
---

## Border band at viewfinder Styles 1 / 2: the gap, the eye switch, Border ±5
- **Styles 1 / 2 (camera 2026-12-09: still a gap around the band; om-emu reproduces it):** at Style 3 OSD1 and OSD2
  both scale the 800 x 600 GUI by 1.28 (RSZ1 `0x11`, steps `0xc7c`). At Style 1 OSD1's RSZ1 is 0 (not scaled) and OSD2
  scales with steps `0xe1c` / `0xde4` into 1020 x 690 at (2, 2). The band's rect from the thirds record is
  (14, 73) 995 x 549 there and draws 1:1 on OSD1; the stock 16:9 line sits at x 1..1023, y 59..634 on screen, so the
  band is about 13 px inside it on every side. Not fixed yet.
- **Styles 1 / 2 fix (om-emu; camera test pending):** at Styles 1 / 2 the band sat 13 / 14 px inside the picture on the
  sides and 12 / 14 px top and bottom at every stock aspect (3:2, 4:3, 16:9, 1:1, 3:4; Style 2 as Style 1). `bz_evi`
  (from `bl_band` and `bz_page`) widens the rects by that inset (L 13, R 14, T 14, B 12) within rows 0..689 (the Style 1
  info bar is on layer 0 too) when the viewfinder channel is on (VSC ch 1 DMAEN `0x9bb88060` != 0) and EVF Style
  (setting 453: 1, 2, 3) is not 3; `bz_evo` puts the grid's rects back for `bz_nol`. Not OSD1's RSZ1: the band draws
  as the menu closes, before the new style's registers are written. Tests `border-band-viewfinder-style-1-at-the-edges`
  (caught on 6d56fbe), `border-band-viewfinder-style-3-unchanged`.
- **Styles 1 / 2 on the camera (build 502c42f, 2026-12-09):** the gap was still there, the same size on all four sides
  (about 12 px; measured in four viewfinder photos, Styles 1 and 2, 4:3 and 16:9). It went away when the Border was
  changed with the eye at the viewfinder, and came back after the eye left and returned. Cause: when the eye moves, the
  band redraws before the viewfinder channel's DMAEN turns on, so `bz_evi` took it for the rear screen (om-emu shows
  the same with its live eye switch, `eye` / `tft` in `session_ed1.mjs`). Fix (om-emu; camera test pending): `bz_evi`
  reads `0xa32da62c`, the displays the GUI draws for (bit 0 rear screen, bit 1 viewfinder; already 2 at that redraw;
  found by RAM snapshots at the redraws, stock reads it at `0x601f1039`). Test
  `border-band-viewfinder-style-1-after-the-eye-moves` (caught on 502c42f).
- **Camera, build 34fd0f3 (2026-12-09):** start-up fine. At viewfinder Styles 1 / 2 Border ±5 showed no band: B is
  50 px there on 4:3 (the grid rect's short side about 680), over `BANDMAX` 48. Now 56 (B is at most 51 at rows
  0..689). Test `border-band-viewfinder-style-1-border-5` (caught on 34fd0f3). After the viewfinder at Style 2, the
  rear screen showed the band at the viewfinder's rect (left and top only, the rest off the screen): the band drew
  once with the other display's rect and the next draw left its outer parts. `bz_old` now clears the last band from
  both layer-0 records when the rect differs from the one drawn last (om-emu clears layer 0 at the switch itself, so
  it cannot show the leftover). Test `border-band-clears-the-last-band-at-another-rect`. The COLOR / FILM page in the
  viewfinder follows the EVF Style like live view (camera; its bottom row of icons is mostly empty), so `bz_page`
  takes the same Style 1 / 2 rect. Its band there is still to check on the camera (om-emu cannot open the page in an
  EVF boot).
