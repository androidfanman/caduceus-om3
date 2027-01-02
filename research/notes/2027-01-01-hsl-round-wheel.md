---
date: 2027-01-01
status: emulator
areas: [tone-colour]
branch: feature/hsl-round-wheel
issues: [307, 303]
---

## The round H/S/L wheel: each step's own colors (#307)
Our own wheel replaces the camera's 12-sided picture on the color wheel page, as on [Color Mix](2027-01-01-color-mix-round-wheel.md). The pictures
and the dots' places are checked in om-emu. It does not run the renderer on CPU 1, so the look, the speed and the memory use still need the camera.

- **Three pictures**, one for each step. In each color's 30 degrees they show the step's 11 colors with the other two sliders at 0 (`hs_tab`, from
  `card/mkhbar.py`, the bar's own colors), then the color itself on the rim. White rings at the clear middle's edge and at 0, light lines between the colors, clear middle.
- **One picture a step, not two layers.** #307 planned a top picture (rim, lines, rings) over a background. A whole picture a step needs less memory with all
  three kept (1.2 MB, not 1.6 MB) and one draw a frame, not two.
- **Painted once:** the first time a step shows after the page opens (`mw_img`), then kept until it closes. 16.4 million instructions each in om-emu,
  against 16.0 million for Color Mix, whose picture is the same byte for byte as before.
- **Memory (analysis):** the graphics engine's region is 22 MB (0x6104fc7b), less 512 KB. The view's own pictures take 640 KB. They use slot 1 of its 15, ours
  use 2, 3 and 4. The view frees all 15 as it closes. If the engine has no memory, the line and dots show without a background.
- **Dots:** 40 pixels from the center at the lowest value, 84 at 0, 128 at the highest, on this wheel and on Color Mix (which had 30, 79 and 128 in #306).
  The ring at 0 is then halfway between the clear middle (30) and the rim (138), and a dot stays 10 pixels clear of both. The colors run between
  the same two radii, so a dot sits on its own color. The camera's run from 30 to 144 and cover the rim. `hv_hs` draws the
  line, the 12 dots, the chosen color's 11 steps and its dot itself, with the camera's pictures and its order. Our line is white on black, without the white fill.
- **When it draws:** `hv_buf`'s kind 1 and one color chosen, else the camera's wheel. It does not compare the guide's buffer, as the sliders do: that test
  fails while a new bar is made and at the half-press, and the camera's wheel would show for a frame.
- **The step** comes from `hv_fld`, which `hv_hsl` writes with the bar.
- **Tests:** `hsl-page-wheels-painted-as-designed` (the pictures), `hsl-page-dots-at-their-values-inside-the-rim` (the renderer's code with the engine's calls
  stubbed). `HV_HSL` checks the step in the bar's tests.
