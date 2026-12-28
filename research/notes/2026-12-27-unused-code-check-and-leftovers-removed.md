---
date: 2026-12-27
status: camera-tested
areas: [code-space, tooling]
branch: claude/project-thread-7d8l6g
issues: [260]
stock-index: none
---

## A check for unused code, and the 4.4 KB it found removed
- **Check:** `static:unused-code` (`tools/test/unused_code.py`) follows every reference from the hooks, the patched stock
  words and the headers of `GUIDES.BIN` and `CODE.BIN`, and fails on a routine or data block that nothing reaches.
- **Proof that it works:** on the v0.42.1 build it reports the Shading pass and the `GUIDES.BIN` leftovers that
  [#261 removed](2026-12-25-our-shading-pass-and-dead-block-code-removed.md).
- **Its limits:** it does not see code that is called but does nothing, or code after a `ret` with no label of its own.

| Taken out | Section | Bytes |
|---|---|---|
| `rz_pay2`, the second place for the Halation Radius pictures: empty, all of them fit in `rz_pay` | `.ext13` | 4,352 |
| `vf_a` .. `vf_f`, `gl_f`, `hl_f`, `gs_f`: row cases that menu-order replaced with the wheel's | `.ext11` | 112 |
| `lg_film`, `lg_lb` (and the macro `LGCB`) | `.ext13` | 10 |
| `dm_llist`, `dg_ns`, `cm_pm`, `cv_col` | `.ext12` | 21 |
| `cv_gid` | `.ext15` | 4 |
| `rt_ctop` | `.ext16` | 4 |

- **To get one back:** the last commit on `main` with them is `21311e1b4d23e0bd95c02999803a35c79d92d7ee`.
- **Left in, listed in `REVIEWED`:** `ar_list` and `ar_lab` (630 B) are used only while building: `build.py` copies the
  arrows' menu on into `ds_buf`. They could move into `build.py` (a later change).
- **One label for a block read as one:** `fl_sgd`, `fl_hlab`, `fl_llab` (now part of `fl_slab`), `hl_cr` (`hl_cb`) and
  `xb_tcgain` (`xb_tgain`) were read by their distance from the label before them, which the check cannot see. Those
  labels are gone, the data and the build's bytes are the same.
- **Caught by the suite:** the first build of this removed `xb_tcgain`, the grain's Cb / Cr gains, which `xb_c1e` reads as
  `(10,a0)` from `xb_tgain`. `grain-mix-keeps-the-highlights` failed. The other removed data was then checked for reads
  past the label before it: none. The check's message now names that label.
- **`GUIDES.BIN` and `CODE.BIN` code:** nothing to remove.
- **Open:** `build.py` makes two fillers of the curve layer's palette blue (0x614a5fe0, entries 29 and 30) for
  `cv_col`. Whether anything else draws with them was not checked, so that patch stays.
- **Tests:** full emulator suite on 6211eb7: 514 pass. Camera (owner's OM-3, flashed build, 2026-12-27): menu pages as
  before, no warnings in the log, Film Grain at 1 and 5 with its colour in proportion. One short session, two photos,
  without Halation or Border in them.
