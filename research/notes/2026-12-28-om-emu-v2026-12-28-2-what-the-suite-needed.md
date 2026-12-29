---
date: 2026-12-28
status: emulator
areas: [tooling]
branch: feature/om-emu-v2026.12.28.2
stock-index: none
---

## om-emu 22b0dc9 -> v2026.12.28.2: what the suite needed (emulator only)
- **The upgrade:** 586 upstream commits. om-emu now tags its releases. The pin is tag `v2026.12.28.2`, commit 9aa22f3d.
- **Driver, needed by every test that powers off:** the camera now has a NAND chip, and the power-off writes to it.
  Without `nand: loadNand()` in the environment, the power-off after a half-press never reaches its last write, on the
  stock firmware too. The five drivers in `tools/emulator/` pass it. A warm start keeps it (`warmStart`'s `keep` list).
- **Then 20 tests failed.** Each has an emulator cause:
  - 10 tests that start in movie mode never finished the power-off. The driver now calls `power_arm()` first, as
    om-emu's own player does.
  - 2 playback tests call firmware code step by step (`ncall`). The code reached the camera's error log. om-emu answers
    that call with a hook, and single steps go past hooks. `ncall` now ends the call as the hook does.
  - 4 tests expected an empty place where om-emu now draws the camera's own color wheel. Three checked boxes that touch
    the wheel's edge: the rear screen's soft edge covers y 146 to 452, and the viewfinder's ends at x 982. The boxes now
    stop short of it. The fourth checks that our layer is clear over the wheel, so it expects the wheel's own luma.
  - 1 test looked for a dark Device Connection page. om-emu now draws the page's white body. The test uses a
    black band there, and a white band for the black title bar. It still fails on the build before the #207 fix.
  - 2 COLOR name tests moved on the keyboard with plain arrow clicks, and the keyboard repeated a move. They now use the
    `KB_DOWN` and `KB_LEFT` steps, as the other name tests do.
  - 1 crop test powered off while magnified. The focus task (`[TakeFcs]`) then logs the info message 0x0f803003: it was
    asked to finish a focus operation, and none runs. The stock firmware logs it too. With the code allowed in om-emu,
    stock powers off to its last write and saves the same settings. om-emu stops at any log it does not expect during a
    power-off, so the test now leaves Magnify first.
- **Still not shown:** our dots on the Color Mix wheel. CPU 1 draws them.
- **Not changed:** the archived drivers in `research/` pass no `nand`. Add it before you use one that powers off.
