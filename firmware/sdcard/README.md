# Caduceus from the SD card (work in progress)

The card version of Caduceus flashes only a small loader into the official OM-3 1.1 firmware; everything else is on
the card. The method is OMKit's (github.com/necrostaz/omkit, for the OM-5 Mark II, Apache-2.0): one hook at the end
of the fast start-up makes a task that waits for the camera, reads `OM3MOD/CORE.BIN`, checks it and runs it. Our
code is our own, written for the OM-3. Thanks to OMKit.

| File | What |
|---|---|
| `loader.s` | Everything flashed: the hook at FastEndCb, the loader task, its state (`sl_info`). CORE.BIN's format is in its header. |
| `probe.s` | Step 1's card body: writes one line per start to `OM3MOD/SDPROBE.TXT`, changes nothing in the camera. |
| `build_sd.py` | Stock firmware file in; `E1479999.BIN` (stock + loader), `main-emu.bin` (for om-emu), `CORE.BIN` out. |

Build: `python3 firmware/sdcard/build_sd.py --stock $OM3_STOCK --toolchain $OM3_TOOLCHAIN --out DIR`.
Tests: `OM3_EMU=... python3 tools/test/sdload_test.py DIR`.

Status and plan: `research/notes/2026-12-11-sd-card-loader-probe-1-and-plan.md`. Without a card, or with OK held at
switch-on, the camera is a stock camera.
