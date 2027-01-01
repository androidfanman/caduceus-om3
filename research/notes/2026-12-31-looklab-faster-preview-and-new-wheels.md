---
date: 2026-12-31
status: browser
areas: [looklab, performance, split-tone]
branch: feature/looklab-speed-and-wheels
issues: [297]
---

## LookLab: the preview no longer blocks the page, new color wheels, slider tracks in real colors
The page froze during a slider drag because each step drew the whole photo on the page's own thread. Undo snapshots
(0.06 ms) and the bank check (0.3 ms) were not the cause.

In Chromium, Portra 400 on a 1024 x 683 sample, `main` (51bd472d) and the new build:

| Action | Longest block, old | Longest block, new |
|---|---|---|
| Slider drag, 40 moves | 199 ms, 4.7 s in all | none over 50 ms |
| Film switch | 228 ms | none over 50 ms |

- **Drawing:** `src/renderqueue.ts` sends each drawing to a worker, newest first. During a drag it draws a smaller
  picture when the full size takes long. 150 ms after the last change it draws the full size. Without workers the page
  draws, as before.
- **Renderer:** `renderLook` keeps the lens corner and grain tables for a picture size, and starts `fromLight` from a
  table. `renderLook` alone in Node at 2048 x 1536, old to new: blank 299 to 110 ms, Color Mix 427 to 152 ms, grain 343
  to 113 ms, Portra 400 577 to 333 ms. The three films timed gain 1.7 to 1.8 times.
- **Same picture:** 459 pictures (every built-in film, each effect alone, 5 sizes, om3 and ep7) had no byte different
  from the old renderer. The canvases also matched between both builds in Chromium after film switches, undo, Image
  Aspect, Exposure, Compare and three added photos.
- **Wheels:** `src/hslwheel.ts` draws the disc from its own numbers, with no camera graphics. HSL has 12 dots joined by
  an outline. Split toning has one dot: its direction is the color, its distance from the center the strength.
- **Slider tracks:** `src/slidertrack.ts` runs the preview's color model for each step, so the color under the thumb is
  the one the preview gives. The Color Mix sliders show a muted red, green or blue. The split toning tracks look faint because the effect is.
- **Redo fixed:** the state after an undo was written with its fields in another order, which counted as an edit and
  cleared redo. `History.settle` records the restored state as written.
