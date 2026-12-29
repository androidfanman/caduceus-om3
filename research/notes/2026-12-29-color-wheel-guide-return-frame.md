---
date: 2026-12-29
status: emulator
areas: [tone-colour]
branch: fix/color-wheel-guide-return
stock-index: none
---

## Color wheel: `gd_set` returned with another function's frame

**Problem:** `gd_set` (`firmware/src/editor.s`) puts the guide picture under the color wheel. When it should leave the
picture alone, it branches to `9f`. Its own `9:` moved away with `gd_s11` when the split toning guides came in, so `9f`
became the end of the next function, `ret [d2,d3,a2],24`. The caller's frame is `[d2,a2],8`. The return address then
came from the wrong place. v0.41 to v0.42.1 have the bug.

**When it happens:** the guide picture is not the camera's 175 x 50 one, its payload is not one `gd_set` knows, or the old
Profiles page finds a name picture. No way to get there in normal use was found. In om-emu, a guide 180 wide
crashes the camera as the wheel opens.

**Fix:** `9: ret [d2,a2],8` after the jump to `tg_sel`.

**Checked:**
- `color-wheel-opens-with-an-unknown-guide-picture` fails on main (07b7d89e) and passes with the fix.
- Four other color wheel tests and four static checks pass. The full suite did not run. Not on a camera yet.
- A scan compared the saved registers and frame size of all 2,163 calls into our code with the `ret` each one reaches.
  `gd_set` and `ei_open`, which jumps to it, were the only real mismatches. None is left.
