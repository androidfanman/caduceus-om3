---
date: 2026-11-24
status: emulator
areas: [looklab]
seq: 232
---

## Photo code om3.2 (2026-11-24; emulator only)

Owner, 2026-11-24 (after the add-on of 2026-11-23, `feature/photo-code-2`, was put on hold): "lets work on a new
one. I can have the looklab and things updated to support both codes. I don't need it to say Cadiceus in it ... and
ideally, it shows everyone of the color profile settings the user set"; then "you can even drop the film 20" and "if
the name is taking up so much space, drop all name". And: "it needs to fit in the space it has", nothing else moved.
Branch `feature/photo-code-3` on v0.41-a6 (634d3b6) with `main` merged in for LookLab.

- **The code:** `om3.2.<60>` = 45 bytes: om3.1's 64 values, a curves slot's 24 values (`cv_ram` live[k] +0..23:
  18 curve values, 6 mix), the grain byte G (live[k] +25) whole. Layout: `docs/PHOTO_CODE.md`. The UserComment is
  the code alone; ImageDescription is unchanged.
- **Firmware:** all in `ex_cd1` / `ex_fill` (editor.s, .ext12). `ex_cd1` first packs the slot into `ex_nb` + 32 and
  stores G at + 44 (as set: `cv_lk`; as built: `ck_bij`, G = 0), then as before with 15 base64 groups, not 11.
  `ex_fill` puts `ex_code` only (`ex_uc`, `ex_sp` and their calls gone). No new hook, nothing at start-up, reads
  memory only.
- **Space against a6:** .ext12 262,056 -> 262,104 of 262,144 (+48 B, 40 B free); .ext13 / .ext14 / .ext15 unchanged
  (256 / 264 / 296 B free). Nothing moved.
- **Emulator** (om-emu, `photo-code-om32-carries-every-picture-mode-row`): `ex_fill` on a scratch EXIF block writes
  `om3.2.ARAAEQABHxAAIxDwDw_-8A_wAAIAADEQABPwAAAAAAAQ48UAYKCQAgc_BLKU` (as set: made-up curves, mix, G 0x94) and
  `…ABDwAAAAAAAAEPAgAA4ADQDlEAoA` (as built). om-emu takes no photos: the code in a real JPEG is the camera test.
- LookLab reads both codes and writes om3.2 (Share keeps "Caduceus FILM n Name" before it, for the reader of the
  text; opening an om3.2 JPEG takes the name from ImageDescription). The developer kit likewise.
- **Battery log not added (2026-11-24).** Owner to cad: "lets add the photo code in to the test and also stick the
  battery log on the card as well", then: "if the battery log doesnt fit, don't add it. I can track battery
  manually". It does not fit: t2 (`try/v0.40.3-beta3-battery` a1a7126) needs 15,396 B in .ext15 (12,544 B the log's
  text buffer, moved from .ext13 and grown; about 2,850 B code and data), bat1 alone 1,760 B; free on this build:
  .ext15 296, .ext14 264, .ext13 256, .ext12 40 B. Nothing of it was merged. Possible later (not built): a small
  battery line in the debug log (percent now, the first reading, photos since; roughly 150-250 B in .ext13).
- **Suite and package (f222db2's build, E1479999.BIN 4f6f0ed5…97c1, GUIDES.BIN cc8abedf…e056, built twice the same):**
  164 pass, 0 known, 1 FAIL `static:changed-bytes` (a6: 163 pass and the same FAIL; the sites listed are a6's, none
  from this change). The new test is caught on the a6 build (`--without`). LookLab vitest 113 pass; the developer
  kit's tests pass. Package `test-builds/2026-11-24-photo-code-om32` (go-back: a6). Camera test pending.
- **Camera result, 2026-11-24 (owner's OM-3, build v0.41-pc3; read from the card by cad): the code is camera-tested.**
  Three JPEGs. A, a film as it was: ImageDescription "FILM n Name", the comment the `om3.2.` code alone; decoded
  with `firmware/photocode.py` it gives the film's RGB curves and colour mix as the debug log shows them, grain off.
  B, the same film changed: Film Grain strength 4, Coarse, the changed curve point and mix value. C, a COLOR
  without a film: both fields blank. `lookFromPhotoCode` on the two codes' text gives the same. Debug log: nothing
  unusual, our code at shutter events 2 ms. Not checked: opening the JPEG file itself in the LookLab page; the
  owner has not yet said how shooting felt. Older photos on the card keep their om3.1 text.
- **2026-11-24, later:** the owner on pc3: "shooting felt normal". The live LookLab reads om3.1 and om3.2 and writes
  om3.2 since `main` d14f4e3 (cad brought this branch's `webapp/` files of f222db2 onto main and rebuilt `looklab/`;
  the page's file-open steps were run on the card's real photos: an om3.1 photo, A, B and the no-film C, all as
  expected). The developer kit and the docs for om3.2 stay on this branch until the firmware is released.
