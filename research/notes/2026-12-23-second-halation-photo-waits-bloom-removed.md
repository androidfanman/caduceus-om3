---
date: 2026-12-23
status: emulator
areas: [halation, code-space, performance]
branch: feature/photo-perf
issues: [217, 229]
---

## Second Halation photo waits, Bloom removed
- **Result:** a photo that starts while another has the Radius work area waits for it, then gets its own Tight, Medium,
  or Wide glow. Before, it got Bloom, which has another shape. `hl_run` and its helpers are out, 3,848 bytes less.
- **The wait:** `hr_run` tries `hr_busy`, sleeps one tick with `sdl_dly_tsk` 0x60031581 (d0 = ticks, no LOCK held), and
  tries again. `hl_yld` already sleeps this way in the same task. A photo that waited 3 seconds gets no glow.
- **Bloom had no other use (camera, 2026-12-23):** the build of e8b8568f took two handheld High Res Shot photos at
  8160 x 6120. The log's stack value, which `hl_run` sets first, stayed 0. The photos have no glow, and the log counts no
  pass of ours on them. A frame above 5184 x 3888 gets no glow, as before. #229 has the plan for those photos.
- **The same card (camera):** a burst of 5 at Halation Wide has the glow in each photo. The longest took 1,007 ms, of
  which 300 ms were pauses for the camera. The last photo took 563 ms.
- **A High Res Shot did not combine (camera):** the third one saved one normal photo. The counter fits all 12 frames. Our
  pass ran only on the photo saved after the failure. The cause is not known: hand movement or the lamp's flicker is a
  guess.
- **Tests:** `halation-second-photo-keeps-its-radius` prints `caught` on the build of e8b8568f.
  `halation-wait-ends-without-a-glow` holds the work area for good. `halation-radius-matches-the-model` took over the
  frames of `halation-matches-the-model`, which checked Bloom. The camera-sized frame at Wide is exact.
- **Debug log:** the line `halation-photos: waited=N no_glow=N` counts the photos that waited and the photos left without
  a glow. `photo-passes` also gives `max_at_photo` and `cpu_grain`.
- **Left in:** `research/halation/model.py`, Bloom's model. `hr_model.py` uses its blur, and LookLab's preview follows it.
- **Open:** two overlapping photos on the camera.
