---
date: 2027-01-01
status: camera-tested
areas: [tone-colour]
branch: feature/split-tone-round-wheel
issues: [308, 303]
---

## The round Split Tone wheel: both tints and Balance (#308)
The Split Tone page draws its own wheel on all three steps, with the code and the band of the [H/S/L wheel](2027-01-01-hsl-round-wheel.md). The
picture and the places are checked in om-emu. It does not run the renderer on CPU 1, so the look and the speed show on the camera only.

- **Background:** one for the three steps, from gray (112) at strength 0 to 3/4 of the band's color at 10, between the dots' two radii, 40 and 128.
  Inside the inner ring it is the same gray, not clear.
- **Camera, build `out-308b`** (SD card build, 2027-01-02, package sha256 3255db4183a4cffb5377c462fff4a02fdd4b3fcf21fc0d232d565317a60b24d3): **failed.** No wheel
  picture on any H/S/L step or on Split Tone. The lines, the dots, and Color Mix's wheel showed. That build's picture was 640 x 960 (2.4 MB).
- **Cause (analysis, a guess):** the engine's memory has no free block that large, and `mw_img` then draws no picture. The loader's own checks allow the size: sides up to
  8192, 64 million pixels (0x617a958f). 640 x 640 (1.6 MB) showed on the camera in `out-307g`.
- **Camera, build `out-308c`** (SD card build, 2027-01-02, package sha256 002b390adb0b06f48122784ec0caab8df8c7180b4ee82f02006ef8de2d36a093): the 640 x 640
  picture shows on H/S/L and Split Tone. Three problems, all changed in `out-308g`, see the end.
- **Same picture as H/S/L,** 640 x 640 again, in slot 14 (since `out-308i` 320 x 400 with one page's colors, see the end). The camera has no other free slot. Part 0 is the band with Split Tone's colors inside it. Each
  H/S/L step's colors are 280 x 280 and go over part 0. The column of 40 pixels right of them holds 15 small pictures: a ring in each of
  the 12 colors, a white ring, a white dot, and a gray square. Split Tone draws that square under part 0, twice as large, for the clear middle.
- **The price:** the two layers meet at the clear middle's edge, so the inner ring's outer half pixel on H/S/L is about 7% more opaque there.
- **Shadows and Highlights:** the chosen color's steps and dot are the camera's pictures, as on H/S/L (`hv_sel`, shared). The other tint is the ring. If the front dial is
  on a color that is not the tint, the chosen dot is at strength 0 and the tint keeps its plain dot.
- **Balance:** two rings, a white line with a black edge from ring to ring, and the white dot, -5 on Shadows and +5 on Highlights. Under 28 pixels apart the rings
  touch and there is no line. A tint at strength 0 is a white ring in the center.
- **State:** `hv_split` copies `st_v` and `st_fv` to `hv_sp`, uncached, before it publishes the kind. The renderer creates nothing.
- **Under the wheel** Balance shows the rear dial's mark, "Bal", and the value, which the camera draws as on the other steps. v0.41-a2 and a3 had hidden all three.
  The row pages, on the same footing, still hide them (`sp_case`, `xb_vl`).
- **Removed:** the hook at 0x61050dcf and `hv_bg`, which dimmed the camera's wheel on Balance, and kind 3 of `hv_buf`.
- **Tests:** `split-tone-dots-rings-and-balance-at-their-values` (new), `split-tone-balance-shows-bal-and-its-value` (in place of the two that pinned the hidden
  label and mark), and `hsl-page-wheels-painted-as-designed`, which now checks this background, the rings, and the dot too.

### After the camera test of `out-308c`
Build `out-308g`, package sha256 8af83ffe393c6bff857c8cc2bcc6c3d14e9644a2fce1f73ba9588469817ad364.

- **Color Mix had no wheel after H/S/L or Split Tone,** until Picture Mode closed. There is no memory for both pictures. `mw_img` now gives the other wheel's picture and
  memory back first, after `vgFinish`, as the last frame may still use them. A switch between the two paints again.
- **The Split Tone dot and bar stayed on old values with a film on.** `st_rd` read COLOR 1's slot, not the film's (slot 4). `hb_rd` and `pg_rd` already took `fe_k4`.
  `split-tone-row-shows-a-films-tints` now checks the bar and the wheel too, and fails on `out-308c`.
- **A slight hitch when H/S/L first opens.** The paint took 12.4 million instructions and wrote much of the picture twice. Now it takes 9.4 million and writes most pixels once. Color Mix
  with 16.4 million and `out-307g` with 11.5 million showed no lag. The test's limit is 11.5 million. Before, it counted nothing.

### After the camera test of `out-308g`
- **Camera, build `out-308g`** (SD card build, 2027-01-02): every wheel shows after a switch between Color Mix, H/S/L, and Split Tone. **The camera restarted while the rear
  dial turned on Split Tone's wheel.** The card held no cause. The log is written at a shutter release, and there was none before the restart.
- **Cause (a guess, not proven): the graphics memory ran short.** With the 1.6 MB picture there, less than 400 KB in one piece was free (Color Mix's picture did not fit).
  Each redraw of the bars makes and destroys 3 paths and 3 gradient paints (`hv_grd`). The engine gets its memory for them from the same region. The same picture and bars are on
  H/S/L since #313. `out-mix-wheel7` also restarted at a fast dial, with new paths and paints at each click ([Color Mix wheel](2026-12-23-color-mix-wheel-as-one-picture.md)).
- **Film 1 was on,** and the dial turned at a normal speed. It happened once. Before `out-308g` Split Tone did not redraw at all on a film's clicks. 72 clicks there ran without
  a fault in om-emu, which covers CPU 0 alone.
- **Build `out-308i`** (package sha256 8d4aab68f43c95bf45721b24e7f13b9deaa8eb18cc4f09ac69c5b78213093cff, camera-tested): **one wheel in memory,** 320 x 400 (512 KB, and 21 KB for the painter), where 640 x 640 held
  all four. It holds the colors of the H/S/L step or of Split Tone on the screen, inside the one band, and over the wheel the small pictures, eight and seven in a row. Another step, or the other
  page, paints the colors again in the same memory, after `vgFinish` (`hs_now`). The colors go into the band's in the picture itself, so one layer is drawn, not two, and the
  inner ring's outer half pixel is right on H/S/L too.
- **Painting:** 6.5 million instructions when a page first opens (9.4 before), 3.3 million for another step or the other page.
- **The log shows the memory:** `graphics-memory: block_kb low_kb` in `[DIAG]` is the largest free block, now and at its lowest (`hv_mem`, at each frame of the wheel's view). The guess
  falls if `low_kb` was large before a restart, or stays as large with the old picture.
- **Tests:** `hsl-page-wheels-painted-as-designed` paints the four over each other and checks that only the colors change. `mix-page-wheel-painted-as-designed` checks when
  `mw_img` paints, and that it asks for no new memory for other colors. `graphics-memory-largest-free-block-and-its-lowest` is new. om-emu does not run the renderer, so it cannot show the restart.
- **Camera, build `out-308i`** (SD card build, 2027-01-02): **passed, no issues.** No restart on Film 1 with the dial turned on Split Tone and H/S/L. The log says
  `graphics-memory: block_kb=1293 low_kb=1293`, then `block_kb=1505 low_kb=1363` in a later power-on.
- **What that says about the cause:** the old picture took 1,067 KB more, so about 230 KB would have been free (computed). Between the two logs the free block moved by 212 KB. That fits the
  guess but does not prove it: the restart came once, and `out-308g` did not log its memory.
- **Balance with one color for both tints is not without effect** (computed from `st_run`'s formula). It moves the brightness at which the tint is strongest. Blue at strength 10 on both
  peaks at 70 of 255, and -5 or +5 changes the curve by up to 32, a step by up to 5. So Balance stays free there. It does nothing only with both strengths at 0.
