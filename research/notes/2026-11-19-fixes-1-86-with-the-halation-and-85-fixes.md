---
date: 2026-11-19
status: emulator
areas: [halation, films, bugs, releases]
issues: [85, 86]
seq: 163
---

## fixes-1: #86 with the Halation and #85 fixes (2026-11-19; emulator, camera test pending)
- **glow-shots-2 camera (owner, 2026-11-19: "that works well"):** 35 Halation photos, quick single shots fire; log:
  Halation last 335 ms (pass A 283, map 50, pass C 0), longest 1763; our code at shutter events 1 ms (longest 83 at
  event 1); log writes 14 ms (longest 77); no pauses on the last photo. fix85-1 camera-tested earlier the same day.
- Owner: "for the #86 test, I want the halation/glow fixe and debug fix with it". `try/v0.40-fixes` = fix/86-custom-mode-films
  (c6e2ad6) + fix/glow-halation-shots (99b3fe2), merge 4a15ab6 (conflicts: VERSION, these notes; both kept).
- Build "v0.40-dev fixes-1 (#85 + #86 + Halation h7)": E1479999.BIN `02c56b35…2bd8`, GUIDES.BIN `940d439e…5030`;
  ext12 262,016 of 262,144, ext13 73,664 of 81,920. Full suite (with --stock): **112 of 112 pass**.
- Still to do before a release: LookLab's Halation preview (`webapp/src/preview.ts`) still draws h8's tail: back to h7.
- **Camera-tested 2026-11-19 (fixes-1, 02c56b35…):** Set A taken at the first half-press (films the camera never had),
  C4 assigned on it (films 5 6). Set B taken (18 of 20 films changed; 2 COLORs made from the new films, 2 looks
  marked); P and the new custom mode (C3, owner's pick of slot) on FILM 5 "B Superia 400". Owner: in C4, COLOR 1 showed
  "B Superia 400" with no "*" (v0.40-beta2: the B name with a "*" and Set A's colours). Back-to-standard taken: COLOR 1
  "ColorPlus 200", FILM 6 Ektar 100 kept the owner's change ("Films with changes: 6"). Logs clean ("nothing unusual").
  #86 fixed on the camera; #85 and Halation h7 rode along (no shots held up).
