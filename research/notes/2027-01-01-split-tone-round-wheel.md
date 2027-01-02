---
date: 2027-01-01
status: emulator
areas: [tone-colour]
branch: feature/split-tone-round-wheel
issues: [308, 303]
---

## The round Split Tone wheel: both tints and Balance (#308)
The Split Tone page draws its own wheel on all three steps, with the code and the band of the [H/S/L wheel](2027-01-01-hsl-round-wheel.md). The
picture and the places are checked in om-emu. It does not run the renderer on CPU 1, so the look and the speed show on the camera only.

- **Background:** one for the three steps, from gray (112) at strength 0 to 3/4 of the band's color at 10, between the dots' two radii, 40 and 128.
  Inside the inner ring it is the same gray, not clear.
- **Same picture as H/S/L,** now 640 x 960 (2.4 MB) in slot 14: part 4 is this background, part 5 holds 14 small pictures of 40 x 40, a ring in each of the
  12 colors, a white ring, and a white dot. The camera has no other free slot. One pass still paints all of it, 13.9 million instructions in om-emu
  (11.5 before, 16.4 for Color Mix's).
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
