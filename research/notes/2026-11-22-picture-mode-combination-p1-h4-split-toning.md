---
date: 2026-11-22
status: emulator
areas: [split-tone, tone-colour, menus]
seq: 207
---

## 2026-11-22: Picture Mode combination p1 (h4 + Split toning row s2 + five-point curve c4; emulator only)

`try/picture-mode-1` = `feature/split-tone-row` (s2, camera-tested) with `feature/curve-5-points` (c4, camera-tested)
merged in. Nothing new in behaviour. The joins:
- `pm_list`: the Split toning row stays, the Blacks / Whites row is out (19 rows). Highlight & Shadow is the eighth.
- `cv_inf` (curve5.inc, the curve's) also takes the Split toning row (ST_IT) to the row's panel, as the wheel's.
- **.ext15 was 2680 B over** (141944 of 139264) with both. Made to fit (139152, 112 B free), nothing removed:
  `hb_pal` holds 3 bytes a colour (B, G, R) and `hb_spal` adds the 0xff (1716 B); `sp_pay`'s room is the picture's
  size, 952 B, not 2048. The next feature in section 6 needs space found first (the curve's 75 greyed header pictures
  are 62 KB, the bar's tokens 40 KB).
- Tests: row counts for the 19-row list. Suite: 143 pass, the one FAIL is `static:changed-bytes` with s2's sites
  (hooks.json not updated: before a release, with the owner's OK).
