---
date: 2026-11-17
status: emulator
areas: [crop, code-space, bugs, releases]
branch: try/v0.40-alpha
issues: [76]
seq: 130
---

## v0.40 alpha test 1: crop modes + section gates + PR #76 (2026-11-17; emulator + analysis, camera test pending; branch try/v0.40-alpha)

- **What.** `feature/crop-modes` 1a3e6e2 (crop round 10, camera-tested) + `try/section-gates-blv` a5936e2 (gates
  G1..G3, main 78a809e) + PR #76 de8f59a (crombach: Picture Mode waits 30 s, #75). The owner names it v0.40 alpha.
- **Code space.** Both branches' gates in `.ext1` came to 1816 / 1744. `pf_cnt` / `pf_vbi` moved to `.ext11` next to
  `sl_cnt` / `sl_vbi`, their only callers (the facade words point at `sl_*`): `.ext1` 1704 / 1744.
- **Section order.** The gates branch's `static:section-order` (floor past a crossing) found `hook_shutter` ->
  `lg_pr` / `nm_ex` -> `cr_hp` -> `cr_rst` calling `ar_getv` / `ar_setv` (section 7) unchecked; the crop branch's own
  check did not follow a path on past section 6. Each of the three calls now checks SEC_READY bit 0x40; not ready:
  `cr_on` back to 0, the tag kept, the next shutter event tries again. Camera-tested rounds 7b..10 started normally
  with the unchecked calls (a half-press comes long after section 7 is in), so this is a guard, not a fix of a seen
  fault.
- **Suite** on 760fe6b: 61 pass, 2 known fails (`static:hook-list`: the seven crop hooks; `static:changed-bytes`:
  crop's patch sites, both a subset of crop round 10's, waiting for the owner's OK). Package
  `test-builds/2026-11-17-v0.40-alpha-test1` (private folder): E1479999.BIN `5f092548…d635`, rebuilt byte for byte from
  760fe6b; go-back crop round 10 `5f910b23…23c4`.
- **Camera, 2026-11-17 (owner: "everything worked amazing").** Test 1 `5f092548…d635` flashed; start-ups, Picture
  Mode, crops, films, video all as expected (owner). Last power-on's log: build "v0.40-alpha-dev (crops + gates +
  PR #76, test 1)", nothing unusual, card files match; the crop came back at the first half-press through the new
  section 7 check (tag 43520006: XPan saved, Image Aspect 3 -> 6). Photos: 4:3 / 16:9 / 3:2 / 1:1 / 3:4 / 5:4 / XPan /
  21:9 at their sizes. Log and photos in `card-backups/2026-11-17-v0.40-alpha-test1-tested` (private folder).
  **Camera-tested.**
- **v0.40-alpha release files (2026-11-17, owner: "Hell yeah!!" to preparing the pre-release):** merged `try/v0.30.4`
  (v0.30.4-alpha as published); crop's hooks recorded (`hooks.json`); VERSION "v0.40-alpha (crop modes, start-up
  gates, PR #76)" (48 characters as test 1's: main.bin differs only in the name, the code-block tag and the GUIDES CRC,
  42 bytes). `releases/v0.40-alpha`: E1479999.BIN `fbef591d…72a2`, `patch.py --release v0.40-alpha` makes it byte for
  byte; static checks (release-rebuild included), boot-smoke, video boot and patch-audit pass on it. Not pushed or
  published yet.
- **Published 2026-11-17 (owner: "Yes, publish it"):** `try/v0.40-alpha` pushed at a2551d0; GitHub pre-release
  v0.40-alpha (target a2551d0; NOTES.md as its text; assets: the photo code kit, CURVES.BIN from v0.30, DEBUG.TXT,
  LOOKS.BIN, patch.json, SHA256SUMS; patch.json and SHA256SUMS downloaded back and identical). v0.30.3 stays Latest.
  PR #76 is still open on GitHub (not merged into main).
