---
date: 2026-12-01
status: emulator
areas: [grain, halation, films, tone-colour]
branch: feature/card-grain-radius
seq: 264
---

## Card grain cg1: Film Grain, Grain Size and Halation Radius in CURVES.BIN v2 (2026-12-01; emulator only; branch feature/card-grain-radius on v0.41-beta5)
- **Why (owner, via cad):** "When I go to export my lablooks to my sd card, it does not export everything (like grain
  for example)". LOOKS.BIN `+51` holds only the level Off / Low / Med / High (= Film Grain 2 / 3 / 5, Medium); Film
  Grain 1 / 4, Grain Size Fine / Coarse and the Halation Radius had no place in any card file (LookLab said "Set on
  the camera").
- **Format (docs/FORMATS.md):** CURVES.BIN **v2** = v1 with each entry's byte +18 = the film's G (the slot's grain byte,
  `0x80 | radius << 5 | size << 3 | strength`, 0 = from the level, Medium, Bloom). v0.30..v0.41-b5 refuse v2 (version 1
  and a zero byte +18 required), so LookLab writes v2 only with its new export choice "v0.41-beta6 or later"
  (Fw 41; LOOKS.BIN as Fw 28). `card/mkcurves.py`: a `"grain"` in the spec makes v2.
- **Firmware (curvesfile.inc):** `ck_valid` takes version 1 or 2 (v1: +18 zero; v2: G 0, or bit 7 with strength 0..5
  and size 0..2); `ck_mk` copies G to `ck_bi[j] +24` (CK_BSZ 24 -> 25). G is a third "part that follows the film", as
  the curves and the mix: slot flags (+24) bit 2; bit 6 says the flags know bit 2 (`ck_fl`: flags from older firmware,
  bit 7 set and bit 6 clear, get bit 6 and bit 2 when G is 0, so a film nobody set grain on follows the new file;
  a slot with its own G keeps it). `ck_fix` copies the film's G when bit 2 is set. Edits make G the user's own:
  `rz_wr` and `rz_gk` (the Film Grain, Grain Size and Halation Radius rows' stores) now go through `ck_gst` (store,
  then bit 2 off as `ck_own`). The whole-profile reset (`gs_zk`) now jumps to `ck_zx` with part 4: G 0, then with a
  file it follows the film again (as the curves / mix reset). The '*'s compare G with the film's: `ck_kset`,
  `ck_jset` (only a G that does not follow), `gs_def` (rewritten: the film as built = its level + its G through
  `gs_dc`, the decode half of `gs_eff` now callable), `rz_def` (the film's radius). Photo code: as built (`ex_rk` not
  this COLOR) carries the film's G (`ex_cd1`) and `ex_rz` reads the radius from the G in the code (was: Bloom).
  The debug log's "Curves / mix on COLOR 1-4" compares the 24 curve / mix bytes only (was CK_BSZ).
- **Space:** `ck_bi`, `ck_zero`, `ck_buf` (data, ~960 B) moved to `.ext16` (section 4's GX5 gap, data only, as the grid
  icons): .ext16 744 -> 1712 B, section 4 still loaded to 0x60a90000 (the end word unchanged). `gs_def` and `rz_def`
  moved to .ext11 (.ext12 and .ext14 were full). .ext11 64,8xx / 65,536, .ext12 130,888 / 131,072, .ext14 16,3xx /
  16,384. No new hook or patch site; nothing at start-up (CURVES.BIN is still read at the first half-press with a card;
  the copy in M at the films' load, as before).
- **Caught in om-emu while building it:** `rz_gk` was called with frame 0 (`call rz_gk,[],0`); its new call of
  `ck_gst` overwrote its own return address (trap at the Film Grain row's step). Now `call rz_gk,[],4`.
- **Behaviour that differs from v0.41-beta5 (owner's call):** (1) a film whose CURVES.BIN v2 entry has a G shows that
  grain / size / radius until changed on the camera; (2) the whole-profile reset puts the film's G back (was G 0:
  level Off by then, so only the radius shows the difference); (3) the rows' '*' and the film's '*' are against the
  film's G (was against 0); (4) an as-built photo code carries the film's G. With a v1 file, or none, all as beta5.
- **Tests:** `curves-file-grain-and-radius-follow-the-film` (LOOKS_GRAIN: FILM 2 with Grain High; CURVES_GRAIN: its G
  4 Coarse Wide -> taken, "4 Coarse" / "Wide"; CURVES_GRAIN_A (v1) -> "5 Medium" / "Bloom"; back to GRAIN; Radius and
  Film Grain changed on the camera -> "3 Coarse" / "Medium", kept when CURVES_GRAIN_A comes again) and
  `curves-file-grain-out-of-range-not-valid` (a G without bit 7; a G in a v1 file: not valid). The photo code test's
  as-built case now checks the film's G byte. LookLab: `webapp/tests/curvesbin-grain.test.ts` (9).
- **Suite (e6d88b6 built, E1479999 675efa19…014c):** 216 tests, 214 pass, 2 FAIL (`static:changed-bytes`,
  `static:hook-list`), word for word the same two as v0.41-beta5's run (no new hook or patch site here). `--without`
  v0.41-beta5 (8e027b0a…, rebuilt byte for byte): the follow test and the photo code test are caught; the
  out-of-range test passes there too (beta5 refuses those files as well: it checks what stays).
- **Not done / open:** the rows' held-OK Reset target is unchanged (whatever it was in beta5); the camera test
  (package `test-builds/2026-12-01-card-grain-1`, private).
