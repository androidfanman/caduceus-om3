---
date: 2026-12-28
status: analysis
areas: [bugs, tooling]
branch: claude/project-thread-xdl5wp
issues: [182, 216]
stock-index: none
---

## SD card build 0.42-mix1: one restart right after switch-on (open)
- **The build:** `main` with the COLOR names, the Name INFO hint and Night Mode, as the SD card build (SD label `0.42-mix1 93e4fb0e`).
  Loader and `CORE.BIN` are byte for byte the released v0.42.1's.
- **Camera (owner):** everything tested worked; one restart "right after switching on", not repeated.
- **The trace (camera, `SDLOAD.TXT`):** a start with no line of its own, seen only in the next one's: "the start before: step 12,
  words 2887, at 1330 ms; heartbeats 9, the last at 4404 ms; locked 1651 us". That is a start before the next one, whether
  it ended in a restart or in a quick switch-off: the trace cannot tell them apart.
- **What it rules out, if it is the restart** (analysis): the hooks were in and the camera ran 3 s on. So it is not the moment the
  hooks go in, nor the wait for the GUI (`hooks-wait-for-a-page-being-drawn`).
- **Where it stopped** (analysis): `v41.s` writes the start's line right after heartbeat 9 (`cmp K_HBN - 8,d2`): `k_logstart`, `k_line`,
  `k_wlog`. No line reached the card, so the start ended after heartbeat 9 and before `SDLOAD.TXT` was closed. That code
  only uses the card with `DEBUG.TXT` there. Whether it is the cause, or was only what ran when something else stopped
  the camera, is not known. Nine heartbeats took 3074 ms and not 2250, so the loader's task was held up.
- **Not known:** whether Night Mode was pressed in that start (its log is gone). The next two starts have `presses=0`.
- **Same kind on record**, all on SD card builds and none explained: two restarts at switch-on on 2026-12-19, one on 2026-12-23, and
  crombach's on cb13.
- **The emulator test** `hooks-wait-for-a-page-being-drawn` fails with om-emu 22b0dc9 and this driver, on v0.42.1 too. With 88e6502 and
  v0.42.1's test files both builds pass. On the camera, the start after this one did wait ("waited 10 ms for the GUI (stack 1612)").
- **Next:** the crash note of 2026-12-19 (`crashnote.s`, diagnostic), which keeps the place of a crash over a restart.
