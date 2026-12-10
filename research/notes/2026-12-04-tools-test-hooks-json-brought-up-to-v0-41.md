---
date: 2026-12-04
status: analysis
areas: [releases, tooling]
seq: 267
---

## 2026-12-04: tools/test/hooks.json brought up to v0.41-beta7 (analysis + build; no firmware change)
The list was last written at fix97-1 (v0.40.3), so every v0.41 build failed `static:hook-list` and
`static:changed-bytes` on its own reviewed patch points. Each published build v0.40.3 .. v0.41-beta7 rebuilt byte for
byte; v0.40.3 passes the old list. Each new site was checked against the source that writes it and the stock bytes it
replaces (all as the source says), then the list was rewritten from a beta7 build (`static_check.py --write-hooks`):
- hooks `hook_rv` 0x610cd5c4 and `hook_rel` 0x60b0cdad (Film Rolls on the card, frcard.s; v0.41-beta2);
- the Split toning row's row-switch entries (key 5369 in the five Picture Mode switches, 0x615510cc and 0x6155124c; the
  wheel row's update case -> sp_whl) and the H / S / L bar's widget rectangles 0x61451e40 / 0x61451e50 (v0.41-alpha,
  sizes as a3 from v0.41-beta);
- #114 fix114-2's ART BKT list (0x603800b6, 0x61529a5e reordered; counts 48 -> 44 at 0x6163faf4, 0x6163fb00,
  0x61529fd8), framing lines #104 (validators of 155 / 2047, the Displayed Grid menu list's four references, section 4's
  loaded-end word 0x60045e94 0x60a8f800 -> 0x60a90000 over .ext16) (all v0.41-beta4).
Two listed runs are written in the tool's grouping now, no new bytes: 0x6061a468:3 -> 0x6061a469:2 (the arrow-key list
pointer moved; its low byte equals stock by chance) and 0x6155119c:2 joined with the new 0x61551198:4 as 0x61551198:6.
