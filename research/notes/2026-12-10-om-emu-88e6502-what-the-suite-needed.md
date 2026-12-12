---
date: 2026-12-10
status: emulator
areas: [tooling]
branch: feature/om-emu-bump
---

## om-emu 0819080 -> 88e6502: what the suite needed (emulator only)
- **The upgrade:** 318 upstream commits. The one that matters most is a9cee61 (2026-12-05): E147 now defaults to
  control camapp 3 with CPUs 2 and 3 native. The suite runs slower on it: CPUs 2 and 3 are emulated, they do not use
  more host cores.
- **Driver (`tools/emulator/session_ed1.mjs`):**
  - `set_bit` is no longer exported from `play.mjs`: the driver keeps its own.
  - `Kernel._sync_native` spreads the whole new part of the interrupt log into one `push`, which overflows the stack
    on long runs (11 tests). The driver replaces it with a loop, only while om-emu's text is 88e6502's: any other
    stops the driver with an error.
  - E147 now starts with the Fn lever at position 1 (it was 2). `LEVER0=1|2` sets it before the camera's start, so
    the start sees no flip. #31's tests ask for position 2 (`LeverBoot` in `emu_test.py`); the rest start at 1.
  - The stock firmware cannot finish a power-off at the viewfinder: its power-off writes the RAM log to NAND at
    0x4e820000, which om-emu does not model (S-FSNAND). `poweroff` leaves the viewfinder first.
  - `CAMAPP=N` now picks om-emu's control camapp (play's `--camapp`). Absent, it is om-emu's default, 3 on E147.
  - `MONITOR_NORMAL=1` sets pin 0x2403 before the start. Camapp 3 starts the monitor at position 4, the selfie
    position (om-emu's A-MONPINS-1), where the camera greys out Image Review.
- **Tests (`tools/test/emu_test.py`):**
  - Border preview's stock read count is 26 (was 25), the same on the stock firmware.
  - `fn-lever-puts-subject-detection-back` runs under camapp 1. Under camapp 3 a Subject Detection change leaves the
    stock firmware stuck too: later lever flips go unlogged and the power-off hangs.
  - `film-roll-image-review-off-during-a-roll` runs with `MONITOR_NORMAL`.
  - `film-roll-no-playback-during-a-roll` plays a photo the camera takes. Camapp 3's playback shows "no picture" for
    the PIL-made `PHOTO_JPG`.
  - `film-roll-shutter-stops-at-the-end-until-the-rewind` counts one refusal in boots 2 and 3, each a still's
    half-press on a full roll; new test `film-roll-movie-presses-never-refused-at-the-end`: see
    [the camapp 3 release check](2026-12-10-film-rolls-release-check-under-camapp-3.md).
  - `grain-tile-matches-the-model` takes about 255 s alone, so it gets 600 s (`GRAINTILE_TIMEOUT_S`). Under a full run
    it went past 300.
