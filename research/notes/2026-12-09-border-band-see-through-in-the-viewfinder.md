---
date: 2026-12-09
status: camera-tested
areas: [borders, screen-info]
branch: feature/border-127
issues: [127]
---

## Border band: see-through in the viewfinder, fixed with OSD1 at full level
- **Viewfinder (camera-tested 2026-12-09, 16:9):** the band is see-through in the viewfinder at EVF Styles 1, 2 and 3,
  white and black alike. The rear screen shows it solid. Style 3 places it on the picture edges, as the rear screen
  does. Styles 1 and 2 place it off: a strip of picture, then the frame line, then the band. Not known whether
  earlier builds showed it solid in the viewfinder: the 2026-12-08 viewfinder check in `research/border/README.md`
  saw the band, not whether it was solid.
- **Why see-through (om-emu, E147 code):** the viewfinder's OSD level setter `0x601f3639` (DISPLAY cmd 30 mode 2, from
  `0x601f15e9` -> `0x601f350d`) writes level 89 (PLANC `0xb2`, 70 %) to OSD3, OSD2, OSD1 through `0x60211d01`
  (a0 level, d1 plane, d0 channel). om-emu's VSC spec section 9 has the same path on the OM-1. Stock v0.41-beta9.1 does
  the same in om-emu: not caused by the band.
- **Fix (camera-tested 2026-12-09, build 1b08af8):** `.hook_evl` at `0x601f368f` (9 B, the setter's OSD1 call) ->
  `bz_osd1`: OSD1 (GUI layer 0, only the band in live view) gets level 128; OSD2 / OSD3 keep the camera's. Camera: the
  band is solid in the viewfinder and still solid on the rear screen. Test `border-band-solid-in-the-viewfinder`.
