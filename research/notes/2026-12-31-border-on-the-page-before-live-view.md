---
date: 2026-12-31
status: emulator
areas: [borders, stock-reuse]
branch: feature/films-native
---

## First Border on a settings page

**Reported (camera, SD card build):** a Border set on a film's page shows only after a half-press. The same on COLOR 1 to 4
(om-emu). It is older than the films' own values.

**Cause:** `bz_page` drew the page's band at the rect `bl_binit` had kept, and `bl_binit` runs only when live view draws a
band. There was no rect in two cases: no Border on since switch-on, or a changed Image Aspect.

**Fix:** `bz_rect` takes the picture's place from the camera's own grid tables when there is no rect for this aspect. In a photo mode only.
- One table per display: rear screen 0x615b6af4, viewfinder Styles 1 / 2 0x615b6b6c, Style 3 0x615b6c84. Each has 6 records
  {u32 aspect, u32 pointer, u32 count, u32 line records, u32 count}. The grid builder 0x612380bf picks between them.
- A line record is 68 B, {u32 value, 5 + 3 rects}. The one with value 1 (thirds) has the picture's edges, as `bl_tail` reads them.
- A crop takes 4:3's (5:4) or 16:9's (XPan, 21:9) place, then `cr_strp`, split off `cr_gx`, gives the strip.
- `bz_qrc` turns the place into the band's rect for live view and the page.

**Checked (om-emu, rear screen):** the page's rect is live view's at all eight aspects. Tests `border-band-page-with-none-before`,
`-at-xpan`, `border-band-film-page-with-none-before`, `border-band-page-not-in-video`.
om-emu cannot open the page in the viewfinder, so those two tables are analysis on the page.
