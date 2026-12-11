---
date: 2026-11-21
status: emulator
areas: [film-rolls]
seq: 237
---

## Film Rolls v2, round 3: the shutter stops at a roll's end (2026-11-21; emulator only, camera test pending)
- Owner: "Yes, stop it", then "Yes, build it" (via cad). VERSION "v0.40.3-r3", commit 5747b42, on r2 (ee39179).
- **New hook `.hook_rel` at 0x60b0cdad** (section 6), 7 B, stock `dd a6 de fd ff 00 0c` = `call 0x60aeac53,[],12`
  (isCtrlReleaseEnable) inside OlyHfwOpeShoot::ctrlRelease (its log: "ctrlRelease start releaseGo=%d takePicture=%d
  takeMovie=%d key_1st=%d key_2nd=%d"); now `call rl_rel,[],12` (`dd 89 11 51 00 00 0c` in this build).
- **ctrlRelease's calls (om-emu WATCH):** a photo full press calls it twice, first with key_1st / key_2nd (d2 / d3)
  0 / 0, then 2 / 3; a held press the same; a movie full press 0 / 0 twice; the photo / movie switch (pset) 0 / 0 once.
  So `rl_rel` refuses only a key release (d2 != 0) with Film Rolls on, the films in (cm_init) and the roll's frames
  all shot (S >= length): `clr d0; ret [],12`, the camera's own "not ready" path (log "isCtrlReleaseEnable
  API_ERROR_UNRESPONSIVE", ctrlRelease returns 0xF0000058, nothing released). Anything else: `jmp 0x60aeac53`, the
  stock function as a tail call in the same frame. It keeps d0, d2, d3; uses d1, a0. Cost: a call that is not a key
  release, +3 instructions (cmp, beq, jmp); a key release with no roll at its end, about +12.
- **Start-up:** the camera calls ctrlRelease while it starts (key_1st 0), so rl_rel's entry runs then as that
  pass-through; it is in section 6 as its caller. The refusal (`rl_rel0`) never runs before the first look (test).
- **om-emu:** a 24 roll with 24 shot: s2 and a held s2 refused (2); the shooting screen's top number is the camera's own
  orange 0 (its warning colour for no shots left); after the rewind (None): 0 refused; in movie mode with a full roll: 0
  refused. The photo itself stays camera-only (om-emu takes none).
- Test `film-roll-shutter-stops-at-the-end-until-the-rewind`; `film-roll-waits-for-the-first-look` watches rl_rel0.
- **Camera-only:** a single press, a held press and a burst at 0 (does a burst stop at the frame that reaches 0?), Pro
  Capture / bracketing / remote release, what the camera shows on a refused press, movie recording at 0.
