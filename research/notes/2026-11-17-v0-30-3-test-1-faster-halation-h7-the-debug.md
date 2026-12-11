---
date: 2026-11-17
status: emulator
areas: [halation, debug-log, performance, bugs, releases]
seq: 98
---

## v0.30.3 test 1: faster halation (h7) + the debug log written at releases only (2026-11-17; emulator only)
Owner: "lets tackle that faster halation and the debug log". `try/v0.30.3` = main (v0.30.2) + the debug log change
(4940e1a, aligned in a later commit) + `feature/faster-halation` (h7, merged as its session built it).
- **Debug log:** `lg_pr` notes the shutter handler's event byte (18,sp) (the event word (16,sp) is 0x0100 at the
  half-press and 0x0101 at its release in om-emu, traced at 0x60415216) in `lg_rel`; `lg_write` still records every
  event (ring, camera values, the line), then `lg_due` lets the report be built and written only at a release, and not
  at the release that ends a burst (2+ photos since the half-press, `lg_npp`); `lg_w` now counts real writes. The first
  build trapped in om-emu on a misaligned `lg_npp` (code before it): fixed with `.balign 4`. Test
  `debug-log-written-at-releases-only` (three clicks: event 5, 3 writes; the first half-press loads the films and is
  not logged): pass; `--without` v0.30.2: caught. The burst rule needs photos: camera-only.
- Build "v0.30.3-dev (test 1: faster halation, debug log fix)" (52 characters), E1479999.BIN `3f5440bc…75b7`, rebuilt
  byte for byte; suite 24 of 24 (incl. `halation-matches-the-model`). Package `test-builds/2026-11-17-v0303-test1`.
- **Camera (owner, 2026-11-17, v0.30.3 test 1 `3f5440bc…`): "that is much quicker"** (Halation photos save faster).
  But "the halation at 5 kinda just ends. I want a smoother taper": the halo's outer edge stops too abruptly at
  strength 5 (the same pixels as v0.30.2, h7 being bit-exact, so the look predates h7; h4's broad layer softened it
  once, "the fade looks good now" on 2026-11-12). Handed to the faster-halation session (it has the model and the
  code). The debug log part of test 1: not reported yet.
- **v0.30.3 test 2 on the camera (owner, 2026-11-17; `5a7f6896…`, built on feature/faster-halation 2a2104d = this line +
  h8):** CADLOG "nothing unusual"; 36 shutter events, 16 log writes (releases only); a 13-frame sequential burst
  (PB162917..929, Kodachrome 64, in ~1.5 s) whose release wrote nothing (the burst rule), then the next release did.
  Halation photos: PB162916 (5), PB162930 (3). The look of the fade: the owner's call (pending).
  Test 1 on the camera: event 16, 8 writes (releases only).
- **Camera-tested (owner, 2026-11-17): test 2 "Looks good"** (the longer halo fade). With test 1's "much quicker" and the
  debug log seen working, test 2 (`5a7f6896…`, feature/faster-halation 2a2104d) is the v0.30.3 candidate.
