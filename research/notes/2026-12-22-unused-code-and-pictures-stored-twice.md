---
date: 2026-12-22
status: emulator
areas: [code-space, halation]
branch: feature/photo-perf
issues: [217]
stock-index: none
---

## Unused code and pictures stored twice
- **Result:** the firmware is 15,448 bytes smaller. The sweep followed every reference from the hooks and the build
  script, and compared the sections with each other for repeated blocks.

| Taken out | Section | Bytes |
|---|---|---|
| Curve guide pictures 21 to 23, the same streams as 18 to 20 (`build.py`) | `.ext15` | 11,008 |
| The second row page note, the same picture as the first (`card/mkrowpage.py`) | `.ext16` | 2,112 |
| `HLROW`'s 8-pair run in `hr_row`: `hr_fs` draws those segments | `.ext13` | 1,152 |
| `hr_fs`'s way for w < 255: 4 pairs a turn, not 8 in a row. `dm_cur` and its unused words | `.ext12` | 632 |
| The SDLOAD worker and `sdl_poke`, whose hooks were left out on 2026-11-11 | `.ext4`, `.ext11` | 544 |

- **Cost:** about 1 % more steps in Halation on a lamp photo (86,962,164 to 87,802,900). The picture is exact.
- **Why now:** `hrfast.s` and the crop modes of #210 together did not fit in `.ext15`. `hrfast.s` is now in `.ext12`.
- **Left in:** gentler Shading (`shading.s`, about 7.5 KB of `.ext13`). It is off (`XB_SH 0`), but it is a feature that can
  come back. Bloom's `hl_run` went a day later ([Bloom removed](2026-12-23-second-halation-photo-waits-bloom-removed.md)).
