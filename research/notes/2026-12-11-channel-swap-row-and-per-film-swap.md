---
date: 2026-12-11
status: emulator
areas: [tone-colour]
branch: feature/channel-swap
---

## Channel Swap: a Picture Mode row, and each film's swap from CURVES.BIN (emulator; public build not camera-tested)

COLOR 1-4 > Picture Mode gets a last row, after Border: **Channel Swap** Off / R-G / G-B / R-B / GBR / BRG, for
false-colour looks such as infrared film (green leaves turn red with R-G). The colour mix hook (`colourmix.inc`
`mx_go`, photos only, as the mix) takes the camera's colours with the channels swapped before our mix: ours = Mix x P,
P[i][p[i]] = 1. With no mix and no swap on any COLOR the getter call is skipped as before (`sw_any`).

- Storage: the curves record's flags byte (cv_ram live[k] +24) bits 3..5, unused before (bit 7 = flags set), written
  through `ck_fl`; so the swap goes wherever COLOR k's curves and mix go. Firmware without the row ignores the bits.
- Row id `SW_IT` 5374 (the Film Rolls row's old id; Film Rolls is not in the betas), bars `SWB + k` (class 18),
  strings `ST_SWT` .. `ST_SWS + 5`; code in `.ext16` (`swaprow.s`). `mx_go` moved from the full `.ext12` to `.ext16`;
  the film pictures (`films.inc`) moved to `.ext16` to free `.ext11`. `build.py`: item table count 34, `SW_IT` in the
  row switches, `TB_IT` (not in Picture Mode since p4) no longer added, for room.
- Per film: a CURVES.BIN v2 entry's byte 19 is the film's swap 0..5 (`docs/FORMATS.md`); the built-in grows to 26 B
  (`ck_bi` +25). While COLOR k's mix follows its film, `ck_fix` sets flags bits 3..5 from it; changing the row with a
  file makes the mix the user's own (as `ck_own`). The row's `*` / Reset and the film's `*` compare with the film's
  swap. Firmware v0.41-b9.1 and older refuse a file with byte 19 set.
- Debug log: NOW's "Channel Swap on COLOR 1-4" line.
- LookLab: a Channel Swap choice under Color Mix (OM-3), the preview's Mix x P, written to CURVES.BIN v2 byte 19 and
  read back by Open… (`webapp/tests/channel-swap.test.ts`).
- Tests (`tools/test/emu_test.py`): `channel-swap-row-kept`, `channel-swap-keeps-the-curves-file-flags`,
  `channel-swap-follows-the-film`, `channel-swap-out-of-range-not-valid`; the Film Rolls tests count 19 Picture Mode
  rows.
- The same row has been used on the project owner's camera in test builds since 2026-12-09; this public build is not
  camera-tested yet. The colour itself is camera-only (om-emu has no photo pipeline).
