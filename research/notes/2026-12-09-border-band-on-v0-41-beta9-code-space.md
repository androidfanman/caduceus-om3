---
date: 2026-12-09
status: emulator
areas: [borders, code-space]
branch: feature/border-127
issues: [127]
---

## Border band on v0.41-beta9: code space (emulator only; camera test pending)
- On v0.41-beta9.1 the band no longer fits: `.ext13` 448 B over (into `.ext14`), `.ext12` 32 B over (the band's
  edits to `bl_gv` / `bl_tail` / `bl_cg2`), and `.ext15` is full in the release itself (139,232 of 139,264 B). The
  loader end word stays 0x60fbd000 (#124; `static_check.py` START_COPY_END).
- **`dg_rix` to scratch RAM:** the diagrams' row starts (9 x 894 = 8,046 B, in `.ext12`) now sit after HR_END
  (0x6103be30, not loaded). No zero start needed: `dg_prep` writes all 447 rows of a picture before `dg_rok` marks it,
  `dg_rok` stays in `.ext12`, and every source a program reads is in its header (`firmware/diagrams.py` pack). The
  band's blocks moved into `.ext12` (128,440 of 131,072 B); `.ext15` 139,120 B.
- **HR_MAXC 81,920 -> 78,732 cells (analysis):** 324 x 243 = the largest frame, 5,184 x 3,888. A bigger frame took
  Bloom before and still does. Frees 12,752 B of scratch for `dg_rix`.
- `dg_pgs` / `dg_sb` cannot move: build.py writes the diagram programs and stamps into them.
- **Follow-up, not done (analysis):** the four Border-slider swatches (`bzs_p0`..`bzs_p3`, about 3 KB in all, made
  by `mkicons.band_swatch`) differ only in the plus bar and the bar's colour. Two stored pictures, with those parts
  drawn in code, would save about 1.5 KB less the drawing code. Not needed now (`.ext12` has 2,632 B free); the
  swatches would need a new camera test.
- Camera checks needed: the band, the Picture Mode diagrams (`dg_rix`), Halation Radius Tight / Medium / Wide on a
  full-size photo.
