---
date: 2026-12-24
status: emulator
areas: [tooling]
branch: feature/om-emu-bump-2
stock-index: none
---

## om-emu 88e6502 -> 22b0dc9: what the suite needed (emulator only)
- **The upgrade:** 413 upstream commits. 15 of the 502 tests changed from pass to FAIL. All 15 pass on 88e6502 with the
  same build. Each has an emulator cause, below.
- **Causes, and the change to each test:**
  - The monitor starts in its normal position (upstream af791c6c). It started in the selfie position, which mirrors the
    AF target's left and right and the camera's own level gauge. The AF target tests press the other arrow, and the
    gauge test reads the other side.
  - Live view shows in the normal position too, because the setting behind the |o| button starts on. The rear super
    control panel now opens with |o| (`REAR_PANEL_ON`), not with a monitor switch.
  - The |o| button has its own function at the start, not Off. The menu walks that give it another function start one
    row higher.
  - The arrows and Delete share one A/D input, which reads one key at a time (upstream 4294d174). om-emu refuses the
    second key. The held-button test holds |o| instead.
  - The camera's clock runs. The Setup menu's clock row and the super control panel's date change between two frames, so
    `fhash:NAME:X,Y,X2,Y2` compares one box of the screen.
  - The level display sends byte 0 = 1 once at the start. The log line's test allows it.
  - The menu's open and close makes 27 grid reads on the stock firmware and 28 on ours. The bug that test guards
    against gives 52, so 28 is allowed.
  - The stock LOCK call makes 68 more stack accesses, the same for every caller. Halation's stack budgets follow.
- **Driver:** the replacement of `Kernel._sync_native` is gone. Upstream has the same loop.
- **New: a whole photo.** A full press now runs the capture, writes a JPEG to the card, and playback shows it. Tests
  check the film's name and `om3.2` code in the Exif, the XPan size in the Exif, and playback's film label.
- **Two firmware bugs found:** playback's film label after a step, and the level line in the selfie position. Both are
  fixed in [their own entry](2026-12-24-playback-label-and-selfie-level-line.md).
- **Still not shown:** the Color Mix wheel. CPU 1 draws it, and om-emu's screen does not include that.
- **Shared starts:** boots with one setup and one history share a camera start ([TESTING.md](../TESTING.md)). Eight tests
  run both ways gave the same output files. The driver sets the camera's clock to a fixed time, because the card holds
  file times. om-emu's snapshot does not cover the session's JavaScript objects, so `warm.mjs` keeps those itself.
- **Memory:** V8 held about 1 GB of garbage for each camera. A heap limit of 800 MB (`NODE_HEAP`) brings one camera to 1.0 to
  1.4 GB, with no loss of speed.
