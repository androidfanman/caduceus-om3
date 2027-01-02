---
date: 2027-01-01
status: camera-tested
areas: [tone-colour]
branch: feature/hsl-round-wheel
issues: [307, 303]
---

## The round H/S/L wheel: each step's own colors (#307)
Our own wheel replaces the camera's 12-sided picture on the color wheel page, as on [Color Mix](2027-01-01-color-mix-round-wheel.md). The pictures
and the dots' places are checked in om-emu. It does not run the renderer on CPU 1, so the look and the speed show on the camera only.

- **A band and three backgrounds.** The colored band, with its edge and shadow, is there once. Under it goes the step's background: in each color's
  30 degrees the step's 11 colors with the other two sliders at 0 (the bars' own tables `hv_s` and `hv_dy`, no copy of them), white rings at the
  clear middle's edge and at 0, light lines between the colors. A background ends 1.5 pixels under the band.
- **Since #308** the picture is one wheel with one step's colors, and INFO paints the next ones ([round Split Tone wheel](2027-01-01-split-tone-round-wheel.md)). The rest of this entry is the design of #313.
- **One picture holds all four,** two by two, 640 x 640 (1.6 MB), in one slot. Two parts of it are drawn a frame.
- **Painted once,** in one pass for all four parts, the first time the page shows after the graphics open (`mw_img`). INFO from step to step then
  paints nothing. 11.5 million instructions in om-emu, against 16.4 million for Color Mix's. The pass covers a quarter of the wheel and mirrors it, and
  the colors are worked out once for each half pixel of radius, into 32 KB after the picture.
- **Camera, build `out-307f`** (SD card build, 2027-01-01, package sha256 18dca0d92731c3d4f8a9c72507e66ffbf0dcb4d431860bf8fb7b0b1104589b8f): all three
  backgrounds show, and the viewfinder is right. The page opened with a bit of lag the first time. That build took 32.0 million instructions,
  each pixel on its own.
- **Camera, build `out-307g`** (SD card build, 2027-01-01, package sha256 41a562607fe98df7fc976e0be0eebbb28758bd6e42bbdd247ae08da945cdad37):
  no lag when H/S/L or Color Mix opens, all three backgrounds show, and both wheels are right after the Color Filter page. The firmware build, made from
  the same code, was not flashed.
- **Color Mix keeps its own band.** Its band shows its own hues, which change along the circle and are muted. This one has 12 flat colors. A shared one would
  change Color Mix's look, and would paint both pages' wheels when either opens. Split Tone (#308) has this band's 12 colors, so it can use this one.
- **Memory (analysis):** the graphics engine's region is 22 MB (0x6104fc7b), less 512 KB. The view's own pictures take 640 KB. If the engine has no
  memory, the line and dots show without a background.
- **Camera, build `out-307c`** (SD card build, 2027-01-01, package sha256 98aaae1b134b8ed2d47cc1ec9900515e5c49b22c43299afca6ef880e54de2f07): Saturation's and
  Luminance's backgrounds showed, Hue's did not. That build had a whole picture a step in slots 2, 3 and 4 of the camera's 15.
- **Cause (analysis):** slot 2 is not free. The wheel's graphics mode loads a 64 x 40 picture of its own there (0x6105052e, view 10), and `mw_img` took it
  for Hue's. Slots 3 and 4 are the Color Filter page's: it would have replaced our pictures and lost their memory until the graphics close.
  Only 0 and 14 are free in this mode. Color Mix has 0, this wheel 14. All 15 are freed as the graphics close.
- **USB could not show it:** the camera closes these graphics while it is connected, and all 15 slots read 0.
- **Dots:** 40 pixels from the center at the lowest value, 84 at 0, 128 at the highest, on this wheel and on Color Mix (which had 30, 79 and 128 in #306).
  The ring at 0 is then halfway between the clear middle (30) and the rim (138), and a dot stays 10 pixels clear of both. The colors run between
  the same two radii, so a dot sits on its own color. The camera's run from 30 to 144 and cover the rim. `hv_hs` draws the
  line, the 12 dots, the chosen color's 11 steps and its dot itself, with the camera's pictures and its order. Our line is white on black, without the white fill.
- **When it draws:** `hv_buf`'s kind 1 and one color chosen, else the camera's wheel. It does not compare the guide's buffer, as the sliders do: that test
  fails while a new bar is made and at the half-press, and the camera's wheel would show for a frame.
- **The step** comes from `hv_fld`, which `hv_hsl` writes with the bar.
- **Tests:** `hsl-page-wheels-painted-as-designed` (the pictures), `hsl-page-dots-at-their-values-inside-the-rim` (the renderer's code with the engine's calls
  stubbed, and the camera's view table: its pages use slots 1 to 13). `mix-page-wheel-painted-as-designed` checks each wheel's slot. `HV_HSL` checks the step in the bar's tests.
