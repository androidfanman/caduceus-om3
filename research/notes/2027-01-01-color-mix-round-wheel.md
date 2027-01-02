---
date: 2027-01-01
status: camera-tested
areas: [tone-colour]
branch: feature/color-mix-round-wheel
issues: [306, 303]
---

## The round Color Mix wheel: rings, ticks and joined dots (#306)
Replaces the look of [the wheel as one picture](2026-12-23-color-mix-wheel-as-one-picture.md). How the picture is made, kept and freed is
unchanged. om-emu does not run the renderer on CPU 1, so the look and the speed show on the camera only.

- **Camera, build `out-306`** (SD card build, 2027-01-01, package sha256 8977be9216d475a3f7af6837f320d67fc84bb1e065d0ef4e340bad1740a02919):
  the look is good and no slowdown was noticed. The firmware build, made from the same code, was not flashed.
- **Painting time:** 15.3 million instructions for the picture in om-emu, against 19.2 million for the wheel before it. The camera-tested build took
  18.6 million. Since then `mw_gen` skips the lines and ticks for pixels far from them (`MW_FARAX`), and the picture is the same byte for byte.
  That change and a smaller stack frame in `hv_mxl` passed a second camera test (`out-306c`, SD card build, 2027-01-01, package sha256
  06520cd1abe8345bb57dc38263b7c01dbff4871124b078fe7406382e8b504cfa): same look, no freeze or restart with fast dials, H/S/L unchanged.

- **The shape** is a circle of radius 148.5 with the rim 10.3 pixels wide, no longer 12 flat sides. The rim keeps its muted colors (`MX_RIMSAT`).
- **The background** is solid. It runs from gray at the inner ring to the full hue at the rim, then all of it is darkened to 75 % (`MX_SAT`,
  `MX_MID`, `MX_DIM`). Inside the inner ring no value is reached, so nothing is painted there.
- **Dots:** radius 79 + 314 / 64 a Sat step: 30 at -10, 79 at 0, 128 at +10 (`MX_R`, `MX_RS64`). At +10 a dot ends just inside the rim.
  `mx_pub` rounds to the nearest pixel now. It cut off before, which put a dot up to a pixel inside its ring.
- **Marks:** white rings at Sat 0 and -10, and a white tick with a black edge at each color's start. They replace the start rings.
- **Lines between the dots:** `hv_mx` puts the three dots into the view's 13-point path, round and round, and draws it twice: 5 pixels
  in the view's dark line paint, then 2 pixels in white. The white is the view's own fill paint, 0x62f4916c, set opaque and back to half alpha after,
  because the H/S/L page fills its shape with it. No path, paint or picture is made for a click.
- **Line joins** are set to bevel for these lines and back to miter. A miter would stick out past a dot where two lines meet at a sharp angle.
- **The row's cell:** light lines between the thirds, and black lines joining the dots.
- **LookLab** keeps its wheel until #310. `webapp/tests/mixwheel.test.ts` compares only the numbers both still share.
- **Tests:** `mix-page-wheel-painted-as-designed` (the picture), `mix-page-dots-follow-the-dials-and-info`, `mix-page-dots-stay-on-their-rings`.
