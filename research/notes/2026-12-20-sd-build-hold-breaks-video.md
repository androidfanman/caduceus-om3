---
date: 2026-12-20
status: camera-tested
areas: [start-up, video]
branch: feature/sd-load-wait
stock-index: none
---

## SD hold: holding the start-up task breaks video, with or without Caduceus

**sdw3 on the camera (camera-tested, owner, 2026-12-19/20):**
- A held photo start that put Caduceus in (XPan restored, see the sdw3 note's results) left video broken: switching
  the mode switch to video with the camera on gave a black screen (no recording tried).
- **Same test without Caduceus:** sdw3 still flashed, `OM3MOD/CORE.BIN` taken off the card. The loader finds no
  CORE.BIN, the hold lets go at the second try (about 1.7 s after power-on, by the code; no log is written without the
  body), the camera runs stock. Photo start, then switch to video: **black screen again** (owner: "black screen").
- So the hold itself (parking the start-up task at 0x60215b60 and calling the live view start 0x6021609c later, by
  hand, from another stack) breaks the movie live view later in the session. Caduceus being in early is not the cause.
  The no-hold SD build (sl2, 2026-12-12) recorded video on the camera.
- Why is not known (analysis): the hand-made call may miss state the start-up task sets around its call, or the camera
  may expect that call before other tasks run. Not followed further.

**Decision pending (the owner):** the hold as built (sdw1-sdw3) is not safe to ship. The way left for XPan at
switch-on is to leave the start-up order alone and have Caduceus redo the live view layout after it loads.
