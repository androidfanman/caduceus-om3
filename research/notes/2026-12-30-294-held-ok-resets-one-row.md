---
date: 2026-12-30
status: camera-tested
areas: [tone-colour]
branch: fix/294-reset-one-page
issues: [294]
---

## Held OK on the Color wheel or Split toning row resets that row alone (camera-tested)
- **Cause:** both rows open the camera's wheel, whose held OK (0x903e) ran the COLOR n reset: the whole slot, curves,
  Color Mix and grain, or with a film the whole film as built.
- **Fix:** `lk_hold` -> `pg_hold` / `pg_rst` (`splitrow.s`). Pages 0..2: Saturation, Hue, Light. Pages 5, 6: tints and
  Tone Balance. To the film's record (+0..35, +53..+56, +58), without a film to the stock Saturation reset and 0.
- **Also:** the Split toning row's `*` and Reset guide now count Tone Balance (`sp_def`).
- **Space:** the code is in `.ext15`. `.ext1` had no room for a 20 byte check.
- **Emulator:** five new tests in `tools/test/emu_test.py`, all failing on the build of b469e556 (before the rebase) and passing on the fix.
- **Full suite:** build of b3fee971 (rebased on #293), package sha256 dd554b30…: 574 pass, 0 FAIL.
- **Camera (SD card version, 2026-12-30):** both rows with and without a film, and COLOR n: all passed.
