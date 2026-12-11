---
date: 2026-11-17
status: camera-tested
areas: [screen-info, releases]
seq: 136
---

## Screen info build s2 on v0.40-alpha (2026-11-17; camera-tested: works)
Resumed (owner via cad, 2026-11-17: "Carry on"). `try/v0.40-alpha` (492c890) merged into `feature/screen-info`.
- **Merge changes:** GetValue now goes through `cv_get` (falls through to `sl_get`, whose id check stays); GetDefault
  `0x60e57510` -> `si_dfl` -> `cv_dflt` (was ed_default); SetValue `0x60e57478` -> `si_sv` as before.
- **Start-up gate:** v0.30's early load sets STATE before the first half-press, so `si_upd` also waits for `el_hold`
  to clear (the first shutter event), as border preview's `bl_gv` does. Before that: no record read (`si_ok` 0), stock
  screen (om-emu, test `screen-info-waits-for-the-first-half-press`).
- **Bug found and fixed in the emulator:** after the merge `si_tab` landed on an odd address and the walk's halfword
  read faulted (om-emu trap 3 at the first screen update after a menu). `.balign 4` before it. On a camera this would
  have frozen it: s1 only worked because its layout happened to be even.
- **om-emu comparisons with v0.40-alpha** (rebuilt from 492c890: E1479999.BIN fbef591d…, the release's bytes), same
  saved settings (Information 1 hides mode, shutter, EV, picture mode, shots left; 2 all 14; 3 aperture and ISO, and
  Information 3 ticked): identical before the first half-press, in video and S&Q, in the viewfinder (style 3, 1024 x
  768), in the menus (other pages and the viewfinder / movie Info Settings pages), in playback, with no card, and in
  Image Only. Information 1 / 2 / 3 differ only where items were hidden, in P, A, S, M, B and C1.
- **No card:** v0.40 loads no films without a card (STATE stays 0), so screen info stays off and the screen is stock.
- Masks round-trip over a power-off (M + 0x3C000: 0x104b / 0x3fff / 0x14).
- **Tests added** (`tools/test/emu_test.py`): `screen-info-hides-a-ticked-off-item`, `screen-info-waits-for-the-first-
  half-press`, `screen-info-not-in-video`; the first two are `caught` with `--without` the v0.40-alpha build.
- **Static checks:** `static:hook-list` (new hook `hook_si` at 0x6123043d, 6 B) and `static:changed-bytes` (SetValue
  word 0x60e57478, the three menu item-list entries 0x6156d0a4 / bc / d4 and row-list entries 0x6152a064 / 70 / 7c)
  fail until `tools/test/hooks.json` is updated; left for cad and the owner, as the rules say.
- **Test build s2:** "v0.41-dev (screen info s2)", E1479999.BIN 0bb89498…b467 (GUIDES / LABELS / TONES built in);
  suite 64 pass, 0 known, the two static FAILs above.
- **Camera (owner, 2026-11-17): "It works amazing!!!"** Debug log (cad's backup `2026-11-17-screen-info-s2-tested`):
  build "v0.41-dev (screen info s2)", nothing unusual, card files match, films from camera memory, 12 shutter events.
  Rear screen only; the viewfinder pages are the possible next step (owner's choice). The no-card limit and the items
  om-emu never drew were not reported on.
- Not shown by om-emu: the camera's own redraw timing, the viewfinder styles 1 / 2 (s2 does not touch the viewfinder),
  HDMI, battery / flash / Live ND icons, whether the touch shutter still works with its icon hidden.
