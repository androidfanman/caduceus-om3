---
date: 2026-11-26
status: camera-tested
areas: [film-rolls, releases]
seq: 253
---

## Film Rolls release candidate 3 (fr9): + rt1 (2026-11-26; camera-tested, test 38 PASS)
- **Owner (2026-11-26):** "Add rt1 to this test build as well": rt1 (`feature/screen-info-rec-time` 05ed79e, the
  section above) added uncommitted to fr8 (Film Rolls + #105). Its si_upd hunk met Film Rolls' `jmp fc_upd` (fr8 ends
  si_upd there); rt1 only moves si_tab out, so the two sit together as they are.
- **Space:** rt1 put si_tab, si_str and its string in .ext4, which Film Rolls' frcard.s had filled (56 B free): 140 B
  over. si_tab now in .ext11 beside the row lists (read by si_upd, section 6), si_str and si_rmt in .ext13 beside
  fwver.s fv_chk, which jumps to it (both section 6; the string getter's hook is in section 7). Free: .ext4 56 B,
  .ext11 112, .ext12 96, .ext13 128. `static:section-order` passes.
- **With Film Rolls:** rl_upd writes the frames left into var 34 +8 only when the camera has a number there, so
  Remaining Files unticked (si_upd clears +8 / +9 / +12) hides it on a roll too; Remaining Movie Time is +16 only.
- **Build** `v0.41-fr9 (Film Rolls on the card, #105 crop, rt1 row, RC)`: E1479999.BIN `095df527…7902`, GUIDES.BIN
  `9843d32d…6594`, FILMROLL.BIN `12a0e47a…5e3b`; SCREENS / WINDOW as fr7. Two clean builds match. Suite **197 of
  199 pass**; the 2 FAILs as fr7's (`static:hook-list` .hook_rel / .hook_rv for the owner's review,
  `static:changed-bytes` v0.41-beta's 21 runs). rt1's two tests caught on fr8's build (`--without`).
- **Camera (test 38, fr9 flashed 2026-11-26): PASS.** Owner: XPan after an early half-press (#105) and the two
  Information rows (rt1) "Yes, both work"; the log: a 24 roll to its end, the shutter stopped, wound back and out, no
  restart. One change asked: the ISO from before the roll back after it (the section below, test 39, PASS).
