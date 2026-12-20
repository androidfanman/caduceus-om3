---
date: 2026-12-19
status: emulator
areas: [start-up, code-space]
branch: feature/sd-load-wait
---

## SD card build sdw1: the start-up task waits for Caduceus before live view (hold hook at 0x60215b60)

Owner, 2026-12-19, after the probe's camera result (`2026-12-19-sd-build-start-up-timeline-camera-result.md`): "Build
the hold". The aim (crombach, #210): the camera's screen and buttons come alive only after Caduceus is in, so nothing in
the camera's own start-up races with it. A slower start is accepted.

**Where (analysis + camera timeline):** the start-up task 0x60215aa2 handles "Flg-ThroughStart" by `call 0x6021609c,[],4`
at 0x60215b60 (5 bytes, `cd 3c 05 00 04`; after it 0x60215b65). Live view starts in 0x6021609c (camera: 0.18 s
viewfinder, 0.21 s rear screen). The camera copies sections on CPU 2 by itself (section-order audit 2026-11-17), so
holding this task does not stop the copy. HighLevel (the camera application, buttons) starts after the fast start
hands over, so it waits too (analysis).

**What the loader does (firmware/sdcard/loader.s, flashed):**
- `.hook_th` at 0x60215b60: `jmp sl_th` (5 bytes, one 16-byte line).
- `sl_th` (start-up task, sp as at the call): saves d2 / d3 / a2 / a3 (the loop keeps values there), and before
  HOLD_MAX (4 s after power-on) copies the waiter `slw` (136 B) into a malloc block, moves its two far calls'
  32-bit displacements by (slw - block), FLUSH, `jmp` into it. Past HOLD_MAX or no block: no hold.
- `slw`, every 10 ms (dly_tsk): lets go when the hook's first byte (uncached 0xa0215b60) is no longer 0xdc, because
  CADUCEUS.BIN's records put the stock call back there in the switch-over (build_sd's diff of camera image and
  release: a kind-3 record `cd3c050004` over `dc66901000`, as FastEndCb's). Then nothing of .ext4 is touched again.
  Once section 6 is ready (ready word 0xa32de58c bit 0x20) and `sl_made` is 0: `call sl_hook` (makes SLOAD, as
  FastEndCb would; FastEndCb comes from the start-up flow only after live view). Lets go when the loader ends
  without hooks (sl_st 3..10 or 12), when the first CORE.BIN open failed (sl_st 2 with sl_try >= 2: no card), and
  at HOLD_MAX.
- Letting go: d2 / d3 / a2 / a3 back, sp back, then the camera's call made by hand: (SP) = 0x60215b65, MDR =
  0x60215b65, sp -= 4, `jmp 0x6021609c` (CALL as om-emu's ISA spec 4.10). So no return address ever points into
  .ext1, whose bytes the switch-over replaces with the release's.
- malloc's block is in the uncached view (0xa2..., om-emu), so the waiter runs uncached; FLUSH is kept anyway.
- 1078 bytes of the main block differ from stock (was 749): 0x60215b60..65, 0x60217eab..b0, .ext1 0x6031e920..
  0x6031ed34, .ext4 as before. CORE.BIN unchanged from probe sdt1 (`897841e0…`, the timeline file stays).

**Files must match:** a CADUCEUS.BIN made for the old loader has no record for 0x60215b60: with this loader it would
hold until 4 s and leave the hook in. A CADUCEUS.BIN for this loader on the old loader finds a camera byte that is
not what it expects and writes nothing (stock). build_sd.py / patch.py make them together.

**Emulator (om-emu 88e6502):** om-emu does not run the start-up task's live view call (the SD loader's hook time stays
the half-press), so the hold is called directly (`sdcard41_test.py` `hold-lets-go-and-starts-live-view`, ncall at
sl_th with the start-up loop's registers): hooks in / loader ended / no card end at 0x6021609c with (SP) = 0x60215b65,
MDR = 0x60215b65, sp 4 lower, d2 / d3 / a2 / a3 kept, through the heap copy (malloc 1, FLUSH 1); the body running
and section 6 not ready wait at dly_tsk; section 6 ready with no task reaches sl_hook. (FLUSH is stubbed to return
in the direct calls: om-emu's stand-in fires only under its scheduler.)

**Camera only:** whether the start-up task may be held for ~1 s (no watchdog, no restart), whether the sections and
the card finish while it is held, how long the black screen lasts, and the switch-over now coming before live view.
Package: owner's test-builds `2026-12-19-sd-load-wait-1` (`v0.42-sdw1`, loader `d3711db6…`, CADUCEUS.BIN `c790b29c…`). SD tests 12 pass, loader tests 11 pass, static 11 pass.
