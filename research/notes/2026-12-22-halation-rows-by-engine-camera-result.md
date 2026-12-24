---
date: 2026-12-22
status: camera-tested
areas: [performance, halation]
branch: experiment/halation-engine-rows
issues: [217]
---

## Halation rows through the image processor
- **Result:** slower than the CPU's way, so it is not used. The time is in the glow's own arithmetic, not in the writes.
- **Test build:** `experiment/halation-engine-rows` (4328e090) as SD card files. Every other photo copied three rows at a
  time to the work area, drew the glow there, and copied them back. Its picture matched the model in om-emu.
- **Run:** 18 photos of one scene, Halation at Wide with Film Grain Medium, 9 photos each way. The glow looked the same
  in all of them.

| Pass C, mean ms a photo | CPU | Image processor |
|---|---|---|
| Copy in, or open the window | 2 | 76 |
| Draw the rows | 410 | 486 |
| FLUSH | 64 | 70 |
| Copy out, or give the lock back | 110 | 89 |
| Pauses for the camera | 46 | 23 |
| Total | 632 | 745 |

- **Drawing:** a row takes 207 us in the photo's window and 245 us in the cached work area. Faster memory does not help.
- **The lock (analysis):** other tasks most likely run when the CPU's way gives the lock back. With no lock held they
  run during the drawing instead. That fits the 110 ms and the extra 76 ms.
- **Longest photo:** 1,192 ms in our passes, 301 ms of it pauses. It was photo 9, which took the image processor's way.
  The CPU's way is about 110 ms faster on average, so that photo would most likely still take more than 1 s.
- **Next, if wanted (analysis):** fewer instructions a pixel pair in `HLPS`, and fewer FLUSH calls.
