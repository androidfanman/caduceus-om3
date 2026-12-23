---
date: 2026-12-23
status: camera-tested
areas: [performance, halation, grain]
branch: feature/photo-perf
issues: [217, 91]
---

## Burst timeline with each effect
- **Result:** both effects slow a 10-shot burst. Photos did not overlap in any burst, so no photo waited for another.
- **Build:** 28fda5ec plus a "Burst clock" line in the debug log (branch `experiment/burst-clock`, ccd8492c). It logs a
  time at each shutter event, at the start and end of the glow, and when the JPEG's XMP is written (`s_xmp`).
- **Scene:** a lit lamp. The time is from one JPEG to the next, without the first
  photo, so it leaves out the last card write.

| Burst | Low ISO Processing | Time per photo | More than effects off |
|---|---|---|---|
| Effects off | Drive Priority | 156 ms | |
| Effects off | Detail Priority | 315 ms | 159 ms |
| Film Grain | Drive Priority, #91 gives Detail | 539 ms | 383 ms |
| Halation at Wide | Drive Priority | 797 ms | 641 ms |
| Both | Drive Priority, #91 gives Detail | 1,241 ms | 1,085 ms |

- **Halation:** the glow takes about 520 ms of its 641 ms. The other 120 ms may be lost parallel work in the camera
  (guess).
- **Film Grain:** the tile takes about 195 ms, and Detail processing 159 ms. That leaves about 30 ms.
- **Detail processing stays:** it is the fix for the shut-down in #91
  ([entry](2026-11-20-91-film-grain-with-low-iso-processing-drive.md)). A grain burst can only lose that time once the
  cause of the shut-down is known.
- **Glow in a burst (camera, 28fda5ec):** all 16 photos, one single and two bursts, have the Wide glow. The log
  counts 0 that waited and 0 without a glow. The longest took 1,000 ms, of which 300 ms were pauses.
- **Open:** the wait of a second photo has no camera result, because photos did not overlap. `main` has no burst
  timeline.
