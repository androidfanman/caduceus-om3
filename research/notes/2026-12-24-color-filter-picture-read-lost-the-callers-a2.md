---
date: 2026-12-24
status: emulator
areas: [tone-colour, menus]
branch: claude/project-thread-yt621x
---

## Color Filter page: the picture's read gave the camera a wrong a2 back

- **The fault** (read from the source): `cf_draw` pushed d2, d3 and a2, then called `cf_fl` with no `add -4,sp`. A `call`
  writes its return address at (0,sp), which was the pushed a2. So the camera's picture service (0x60b1ced8, its reads at
  0x60b1d375, 0x60b1d391 and 0x60b1d3f0) got that address back in a2. In since #237, never in a full release.
- **What it did on a camera is not known.** It runs only while the Color Filter page's picture is drawn. The page looked
  right in the camera tests of v0.42.
- **Not shown to be the cause of the owner's restart** of the same day, while picking FILM 2 on the flashed v0.42. Three
  replays of that in om-emu never reached `cf_draw`. That restart's cause is not known.
- **om-emu** (Color Channels on B&W, then down to Color Filter): a2 is 0 going into the read at 0x60b1d375. At the next read,
  0x60b1d391, the build without the fix (package efff9b31...) has 0x60f78794, an address in `cf_draw`; with it a2 is 0.
- **The fix:** `add -4,sp` after the push, `add 4,sp` before both pops, as in `cf_get`.
- **The rest of our source** was searched for the same pattern. Two more: `pb_reloc` (isoblock.s) and `xb_reloc`
  (xblock.s) lose a3. Both are harmless today: `pi_hp` sets a3 right after, `x_load` does not use it, and `gd_load`
  restores it from its own frame. Left as they are.
- **Test:** `static:call-slot` reads the source and flags the pattern, with those two as reviewed exceptions. It fails on
  the source without the fix and passes with it. It reads the checkout, so `--without OLD_BUILD` can't show that.
- **Builds** (emulator only, camera test pending): flashed efab82252f53fd57..., SD card CADUCEUS.BIN a16805932ce86ce6...; the SD
  loader is unchanged. 15 static checks, 15 Color Filter and Channel Swap tests and the 18 SD card tests pass.
