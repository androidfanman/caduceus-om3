---
date: 2026-12-23
status: camera-tested
areas: [tone-colour, menus, stock-reuse]
branch: feature/color-channels
issues: [233]
---

## Color Filter page and filter matrices on COLOR 1-4

Channel Swap is now Color Channels: Off, B&W, R-G, G-B, R-B, GBR, BRG. On B&W the camera's own Color Filter row (item
5396) shows right under it. Build sha256 2eb9ece000d2f849...

**The page**
- The row list is made again after a step on the row: our dial cases jump to the Picture Mode row's own cases
  (0x611c23ca, 0x611c2525, 0x611c2688, 0x611c27e9). `pm_color` then picks the list with or without item 5396, and
  `sl_get` 2148 answers our row once so the cursor stays.
- Two lookups by picture mode know MONO 1-4 only: 0x611c3058 (the page's object, table 0x615366cc) and 0x611d18c1 (the
  '*', table 0x6154cb70). `build.py` points both at ours with 8 entries.
- Settings: 1007 to 1010 the filter of MONO 1-4, 1012 to 1015 the level, 1011 the current level. (Corrected
  2026-12-24: 1016 is the current Shading, not a filter, [#252](2026-12-24-shading-row-showed-the-color-filter.md).)
  `cf_get` and `cf_set` answer them from the COLOR's own values, so MONO's stay as they are.
- **The page did not draw on COLOR.** The picture service 0x60b1ced8 (type 7) reads setting 989, the MONO profile, with
  0x603f039d. On COLOR that is 0, and it returns 0xF0000001. `cf_draw` takes its reads at 0x60b1d375, 0x60b1d391, and
  0x60b1d3f0: it answers profile 1 with the COLOR's level and filter.
- OK held on the row asks the camera's GetDefault (0x60b86e44) for the ids. On COLOR 1-4 `cf_deft` answers with
  the film's own filter and level, None and +2 without a film.

**The filters**
- 0x60514687 (d0 = id, returns a0 = a 3 x 3 matrix of s16, rows summing to 256, or 0) is the camera's own filter lookup,
  called by the matrix function 0x605147a2. Id = 0x80 | level << 4 | filter: filters 1 to 8, levels 1 to 3. Level 0 has none.
- `sw_bw` calls it and uses the matrix's brightness, w = (54, 183, 19) x matrix, for every row. So B&W keeps R = G = B, and
  split toning still tints it.
- The old guessed weights were close to the level +2: Yellow 77, 179, 0 against 77, 189, -10. Red 192, 64, 0 against
  195, 83, -22.
- Not the same as MONO by design: MONO takes the brightness after the tone curve, ours before it. Strong colors can
  differ. To check on the camera with one RAW developed both ways.

**Storage**
- The slot's +1: bits 0 to 3 the filter, bits 4 to 5 the level XOR 2. The saved record has 4 bits a value, so `cv_pk` puts
  the level in the unused value 7 and `cv_load` puts it back. The first build lost the level at power-off this way.
- CURVES.BIN, the photo code, and the XMP hold 6 + that byte. The values 0 to 10 mean what they did (docs/FORMATS.md).
- A filter kept while another choice is on does not count as a change (`ck_kset`, `ck_jset`).

**Tests:** `color-filter-*`, `channel-swap-*`. `channel-swap-bw-makes-every-row-the-same` checks all 36 filter and level
pairs against LookLab's `webapp/src/data/bwfilters.json`.

**Camera (2026-12-23, build d02d5755..., from the SD card):** used on a real OM-3 with no issue but see-through icon colors
([fixed](2026-12-23-left-column-colors-see-through.md)). This was general use, not a check of each step.

**Left:** each filter next to MONO's from one RAW, and the page in the viewfinder.
