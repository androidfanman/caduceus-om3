---
date: 2026-12-24
status: browser
areas: [tone-colour, looklab]
branch: claude/project-thread-8c3edy
---

## The Color Filter page's wheel, and LookLab's copy of its layout
- **Read from firmware 1.1 (analysis):** the page's picture is drawn by 0x61051129 from the level (0..3) and the
  filter's place (0..8). Names by place are at 0x6154b890.
- **Places:** 40 degrees apart, clockwise from the top: None, Yellow, Orange, Red, Magenta, Blue, Cyan, Green,
  Yellow-Green. In the stored numbers: 0, 1, 2, 3, 6, 7, 8, 4, 5.
- **Order of drawing, in 312 x 312:** the wheel (dark inside on None, colored with a filter), a ring at the level's
  radius, the place's spoke, the knob. The knob is 0, 48, 94 or 140 px from the center for Off, +1, +2, +3. The ring is
  gray at +1 and white at +2. Off and +3 have none.
- **LookLab (browser):** `webapp/src/filterwheel.ts` draws its own wheel from these numbers and 18 rim colors. No camera
  picture is in the repo. A click or drag picks the nearest filter and level; a list, a level slider and Reset do the
  same. Off keeps the filter that was chosen.
- **Not done:** a side by side with a photo of the camera's screen.
