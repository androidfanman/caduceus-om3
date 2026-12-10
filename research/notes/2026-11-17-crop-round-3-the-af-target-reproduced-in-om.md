---
date: 2026-11-17
status: emulator
areas: [crop]
seq: 113
---

## Crop round 3: the AF target reproduced in om-emu, its cause and fix (2026-11-17; emulator, camera test pending)
- **Camera, round 2 (owner, 2026-11-17):** "still no focus point when moving it. also after taking the pictures it
  still displays 16:9 instead of the actual crop. the grids look good". Grid lines in the strip: **camera-tested**.
  The display / AF grid rows of round 2 did not bring the target back. **Review after a shot: only the label is
  wrong** (owner: "just the label is wrong. the format is the xpan strip").
- Card read (main chat, card-backups 2026-11-17-crop-round-2-tested): CROP MODES "tag at the first half-press
  00000000, Image Aspect then 0, set to 0, after 0, now 6; **display 3, 900 x 506**": the live view display set-up's
  last run used 16:9's row (it may run only at start-up and mode changes, before XPan was picked that power-on), so
  round 2's rows were not read. Photos 21:9 x 2 (5184 x 2224, EXIF 6:5), XPan (5184 x 1920, EXIF 7:6), S-AF, EXIF
  AFAreas all the centre.
- **The pinned om-emu (0819080) reproduces the missing target** at XPan, 21:9 and 5:4 (no target, no area outline;
  16:9 normal), with every round so far. The earlier "om-emu draws it" came from the older om-emu in
  ~/om3-work/om-emu (96bf756), which shoot.sh used by default (OM3_EMU). Use the pinned one for this screen.
- Traced on the AF target screen at XPan vs 16:9 (pinned om-emu): the same settings reads in the same order (so
  the split is in values); an execution-coverage diff of 0x61000000..0x61500000 (a scratch copy of session_ed1 with
  Debugger.traceExec({from, to})) points at the screen's layout search **0x61291206** (ten callers, e.g. 0x61133aac,
  0x611721f6, 0x6117346d): d0 = layout element, d1 = ratio, both bytes of the screen's struct (+18, +9), searched
  in per-mode tables of 12-B entries {u8 element, ., u16, rect ptr, u32 ratio} (e.g. 0x615ee678, pointers / counts
  set by 0x6129215c's paths into 0x6037e5c8 / cc, d0 / d4) that hold ratios 1, 2, 3, 4, 9, 10 only. Keys at the
  search: 16:9 (3, 3), XPan **(1, 6)**: no entry, no layout, no target.
- **Experiment (CROP_LSX=1 builds only, `.hook_crl` at 0x61291206, emulator only):** a crop's ratio -> its base
  (6 / 7 -> 3, 5 -> 1) and, at XPan / 21:9, element + 2 (16:9's offset in the 1..5 / 8..12 groups): **the target is
  drawn at XPan and moves**, as at 16:9. So this miss is the cause on this screen. Not for the camera: the element
  is not always ratio + offset (elements 13..15 exist only for 16:9 / 17:9), so the fix belongs where the struct's
  +9 / +18 are filled (not found yet: a memory watch saw no store to them after the screen opened; om-emu may
  copy that struct natively).
- Also built (commit with this note, not packaged, effect not shown): (a) `.hook_cra` 0x60882acd: the AF driver's
  copy of the live view pair (+152 / +153 of its object; its point-area code 0x60853b.. has cases for 4:3, 16:9,
  3:2, 6:6, 3:4 and logs an error otherwise) -> the base's pair; (b) `.hook_crk` 0x6119b240: AF_Target_Actuator's
  ratio key -> the base's; (c) 0x61292189 (the screen helper's facade read of 269) -> `cr_gw`. With (a)-(c) and
  without the experiment the target stays missing in om-emu. The CROP MODES log line adds the AF pair and the
  mapped counts.
- **Found and fixed (commit 701f9f2):** the struct is the GUI's screen spec. Its builder (0x611cb1c4..) reads Image
  Aspect through the facade into its object's +1056 (0x611cadba), copies it into the spec's ratio byte at
  **0x611cb24d** (`mov (8,sp),a0; mov (a0),d0; movbu d0,(9,a3)`; found with a memory watch on one of the spec's
  copies: 0x6247ab78 is written by 0x611caf29..0x611cb381), and 0x611caf1d picks the element from that byte (default
  1; 1, 2, 3, 4, 9 only). **`.hook_crg` 0x611cb24d -> cr_spec:** a crop's ratio -> its base (5 -> 1, 6 / 7 -> 3)
  after the first shutter event; the element and every layout follow. Pinned om-emu: the target and the area outline
  at XPan and 21:9 (16:9's outline) and 5:4 (4:3's), moved up / up / right exactly as at 16:9.
- Checked by restoring stock bytes in copies of the build: (b) AF_Target_Actuator's key and (c) the helper's read
  change nothing on screen with cr_spec in -> both dropped (and the experiment). Kept: (a) `.hook_cra` (the AF
  driver's pair; camera-only; the log shows "AF pair w:h, mapped n").
- Test `crop-af-target-drawn-at-xpan` (the outline at x 2 and the Single target at x 506 present at XPan; `--without`
  round 2: caught). Package `test-builds/2026-11-17-crop-round-3`: E1479999.BIN `7cc7fb5f…16ec` (commit 701f9f2),
  go-back border preview 1. Playback / review label: still 16:9 (next).
- **Suite** (build of 701f9f2 = the package, om-emu 0819080): **46 pass, 2 FAIL**: `static:hook-list` (four crop
  hooks waiting for the owner's OK: hook_crs 0x60061183 8 B, hook_crb 0x6006120e 6 B (round 1, save time only),
  hook_cra 0x60882acd 16 B, hook_crg 0x611cb24d 6 B (round 3: the stock copy plus one byte read before the first
  shutter event)) and `static:changed-bytes` (crop.py's data patches).
