---
date: 2026-12-22
status: camera-tested
areas: [performance, halation, borders]
branch: feature/photo-perf
issues: [217]
stock-index: none
---

## Halation glow drawn by table
- **Camera result:** one lamp photo at Wide with Halation 5 and Film Grain Medium took 677 ms in Halation, about 13 % less
  than before. The scenes were similar but framed differently, so the gain is approximate. The target of 350 ms is still
  missed.

| Step, ms without pauses | Before | Now |
|---|---|---|
| Pass A (the bright areas) | 123 | 111 |
| The map | 69 | 48 |
| Pass C (the drawing) | 586, mean of 9 photos | 518 |
| Total | about 778 | 677 |

- **Whole segments:** `hr_fs` (`hrfast.s`, `.ext12`) draws 8 pairs at a time when both ends have g >= 2. `hr_tb` makes its
  two tables once a photo, in grids that pass C does not need. A pair whose color can clamp goes through `hr_cl`.
- **Work left out:** a photo with nothing above `HL_T` stops after pass A. The brightness weights are made only for a photo
  that gets a glow. The spread skips empty rows, and the map skips empty cells.
- **Border:** no glow is drawn in a segment or row that the Border covers whole. A crop has its Border elsewhere, so it
  gets the whole glow. `xb_gs` passes the Border's level to `hl_sel` in d1.
- **`hr_busy` (analysis):** it shared a 64-byte cache line with cached values. Their write-back could clear it early, and
  two overlapping photos could then use the work area at once. It now has its own line. This was never seen on a camera.

| Case (om-emu, exact against the model) | Steps before | Steps now |
|---|---|---|
| Synthetic night scene, 5184 x 3888, Wide | 153,706,106 | 114,015,856 |
| A lamp photo from the camera, 5184 x 3888, Wide | 103,764,532 | 86,962,164 |

- **After the camera runs:** [a smaller version](2026-12-22-unused-code-and-pictures-stored-twice.md) takes about 1 % more steps.

- **More picture bytes:** a whole segment reads and writes words where the code before used bytes. That is about 8 to 13 %
  more bytes in fewer accesses.
- **Longest lock:** down from 98,237 to 68,656 steps on the night scene. It is up to 110,739 on `clamp5`, whose colors
  clamp on many pairs. The code's limit is 120,000.

### Camera run
SD card files: `CADUCEUS.BIN` 91622f3e, `GUIDES.BIN` 7d6ebaea, `CODE.BIN` 0fecba1f. 23 photos of a lamp and of colored lights, then
one lamp photo after a restart. They include a burst of ten, Border +5, and 1:1. The log shows no failed grain tile and
CPU grain on 0 photos.

| What | Result | Target of #217 |
|---|---|---|
| Longest photo in our passes | 976 ms, about 300 ms of it pauses | under 1 s, met |
| Film Grain tile, Medium | 185 and 196 ms | under 150 ms, missed |
| Halation at Wide, lamp, no pauses | 677 ms | under 350 ms, missed |

- **Picture:** no fault seen in the glow, at the Border's inner edge, or in the colored lights.
- **Not covered:** a black Border, and a Border in a crop.

### Flashed build
The same code flashed (383c6361), 12 photos with Halation at Wide and Film Grain Medium. The log shows no failed grain tile,
CPU grain on 0 photos, and all card files matching. Longest photo 800 ms. Last lamp photo: 561 ms in Halation, without
pauses. Last grain tile: 160 ms.
