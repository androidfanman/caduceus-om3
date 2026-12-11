---
date: 2026-12-09
status: emulator
areas: [borders, menus]
branch: feature/border-127
issues: [127]
---

## Border band: flicker past ±5 at viewfinder Style 3, the clear goes round the band (emulator only)
- **Flicker past -5 / +5 at viewfinder Style 3 (camera 2026-12-09, build 502c42f; none at Style 1):** stock's full
  layer-0 clear on the Picture Mode screen erased the band and `bz_tr` drew it again after. Fix (om-emu; the flicker
  itself is camera-only): with the page's band drawn, `bz_spl` clears the four strips outside the band and the clear's
  own call clears only inside it, so the band never leaves the screen; `bz_tr` still draws it again after, the same
  pixels. om-emu runs that clear at page open, not on a press. Test `border-band-page-clear-goes-round-the-band`
  (caught on 502c42f).
