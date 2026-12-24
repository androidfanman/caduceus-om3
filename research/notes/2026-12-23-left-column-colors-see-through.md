---
date: 2026-12-23
status: camera-tested
areas: [tone-colour, menus, stock-reuse]
branch: feature/color-channels
issues: [233]
---

## See-through colors in our left-column cells: fixed (camera-tested)
- **Seen on a camera** (build d02d5755...): the rightmost square of the B&W cell and the blue dot of the Color Mix cell were
  see-through.
- **Cause:** Picture Mode's left column draws in GUI palette 62 (ARGB words at 0x614a67f0), and some of its entries are not
  opaque: blue 53 is 0xcc3334ff (80%), orange 55 is 0xccff6900 (80%), and the grays 58, 59, 60, and 100 are 60 to 73%. The
  B&W cell's blue square was gray 58.
- **No other blue works there.** Entry 87 of the same table is the same blue, opaque, but the column shows it lime.
  Entries 47, 48, and 104 show lime too. How the column changes those is not known. A changed entry 53 does show (om-emu,
  a swatch build).
- **Fix:** `build.py` writes 0xff3334ff to entry 53. `cf_blue` (filterrow.s) sends it once through GPISetPalette when the row
  list is made, because the SD card build can come in after the camera has sent its palette. Our icons use orange 102
  (0xffcc5400) for 55, and opaque grays only (`mkicons.GREYS`).
- **Differs from stock:** any stock picture that draws with entry 53 of palette 62 gets the same blue, opaque. Which ones
  do is not known.
- **B&W cell:** laid out as the swap cells: the grays that red, green, and blue come out as, "B&W" at the right.
- **Tests:** `left-cells-have-no-see-through-colors` (caught on the build before the fix), and
  `a-control-panel-open-before-the-hooks-has-our-colors` for the SD card build.
- **Camera (2026-12-23, build 6f6f474d..., from the SD card):** the icons are solid. That build's B&W cell also had red, green, and
  blue squares above the grays. They are gone since, and the cell without them looks right on the camera too.
