---
date: 2026-11-13
status: record
areas: [releases]
seq: 63
---

## v0.29-beta (test version) prepared (2026-11-13)
- Owner: a pre-release first (v0.28 stays the main release), with the 20 redesigned films (v7) in the optional LOOKS.BIN
  and in the Control Panel (published with v0.29, as the live site is built from `main`).
- Firmware: f2 renamed "v0.29-beta (camera-tested, f2)" (same length; only the name, the code-block tag and the built-in
  GUIDES copy's CRC / tag differ, checked by a byte diff of main.bin). `releases/v0.29-beta`: patch.json (158 runs,
  321,613 bytes changed), LOOKS.BIN b7b6dabb… (v7 films, selection 0), DEBUG.TXT and the photo code kit as v0.28, no card
  files. `patch.py --release v0.29-beta` makes E1479999.BIN b75ae112… (= the build) and only DCOLYMP; v0.28 still makes
  d7f13db0… with its card files.
- Control Panel: rebuilt into `looklab/` on this branch (v7 films; v0.29 wording in Install and Export); webapp tests pass.
