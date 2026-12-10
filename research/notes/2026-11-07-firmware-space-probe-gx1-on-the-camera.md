---
date: 2026-11-07
status: camera-tested
areas: [code-space]
seq: 28
---

## Firmware-space probe GX1 on the camera (2026-11-07; camera-tested)
- Flashed `experiment/firmware-space-probe` (package 0c936df9…, GUIDES f7fe50e0…, v0.21 LABELS) on the owner's OM-3
  and used it normally; card files backed up first (`BACKUP-2026-11-07/` on the card), restored to v0.22 after
  (LOOKS / NAMES / BUNDLES were untouched by the test; checksums equal to the backup).
- `OM3MOD/GAPTEST.BIN` was written: **the loader change works** — section 6's loaded end moved from 0x60f49800 to
  0x60f4a800 (loader word 0x60045e9c) and the camera loaded and ran the probe code placed there.
- Last boot's run: 45 passes, `bad` 0 of 888 pattern words (the extended 4 KiB stayed intact), every gap summed ~5
  times with `changed` 0 (nothing wrote into any gap during that run).
- Gap sums: s2 0x987fd2e7, s3 0xe7b8a684, s4 0xc8fe8d3e, s5 0xa7c6315f, s6 (from 0x60f4a800) 0x1910c2dc,
  s7 0x5efa3ee0, s8 0x3507ab67, s9 0xb0d61cec. An all-FF gap would sum to -(words) (s2 0xfffef800 …): none does,
  so the gaps do NOT hold the file's bytes on the camera — confirming they are not loaded unless a loader end is moved
  (the emulator maps them, the camera does not: the sliders mistake).
- Coverage (owner, confirmed by the card): photos JPEG+ORF (PB071392/93, 19:41) and a video (PB071394.MOV,
  106 MB, ended 19:42:40) inside the last run (GAPTEST.BIN last written 19:42:50); Wi-Fi connected during the test.
  Both worked normally. USB and Bluetooth-only not reported.
- So: code and data can go past a section's loaded end **after moving that section's loader end word** (proven for
  s6 +4 KiB). Not yet proven: larger extensions (s6 has 1005568 B), other sections' end words, and which camera
  activities beyond those below. Next: a bigger extension
  (e.g. s6 +64 KiB) with the same probe, then move the slider code (ext11) there.
