---
date: 2027-01-02
status: emulator
areas: [tone-colour, menus, performance]
branch: feature/split-tone-round-wheel
issues: [308, 303, 309]
---

## What the Picture Mode pages cost to draw, and what was trimmed
Instructions of our own code for one dial click, counted in om-emu (the camera's own redraw, about 0.7 million, is not in them). CPU 1's drawing and time are not
measured. Build `out-308f`, then `out-308g`.

| Page | Before | After |
|---|---|---|
| Curves (RGB) | 649,000 | 494,000 |
| Split Tone | 413,000 | same |
| H/S/L | 399,000 | same |
| Color Mix | 69,000 | same |
| Halation, Film Grain, Corrections, Contrast, Color Channels | 24,000 to 33,000 | same |

- **Curves:** `cv_draw` kept its row of pixels and its tables in uncached memory. They now use the cached alias (`CV_TMP`). Nothing else uses them, and they share no cache line
  with the stream or the save buffers. The stream stays uncached. Long clear runs go out five at a time, and rows without a point skip the points. 27 screens over the
  curve and Mix pages are the same as before.
- **Color Mix's clear picture** was 9,252 bytes of one repeated word in `.ext15`. `cv_clrp` writes it at run time where the curves' stream goes.
- **H/S/L and Split Tone bars:** `bar_row` is 330,000 of each click. Not changed: #309 takes the bars out or moves them.
- **Pictures:** 42 compressed ones, no duplicates. The clear one was the largest waste. The rest have about 11 KB of clear edges, mostly above the titles in the guides, for #309.
- **The wheels** are the only uncompressed pictures, and only one is in memory at a time ([round Split Tone wheel](2027-01-01-split-tone-round-wheel.md)).
