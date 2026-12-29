---
date: 2026-12-28
status: camera-tested
areas: [menus, buttons-dials]
branch: claude/project-thread-ah1cas
issues: [182]
---

## Night Mode: every menu and screen text color goes through one routine
- **What is asked (#182):** all text, icons and menus dim red on both screens, the live picture keeps its colors and only
  gets dimmer. The dimming is in [its own entry](2026-12-28-night-mode-the-screen-brightness.md).
- **Where the colors are made:** what the camera draws over the picture is made of palette entries. The display driver
  turns each entry into the screen's word {see-through, Cr, Cb, Y} at 0x6020f248 (`call ..,[d2,d3],8`: d0 Y, d1 Cb,
  a1 Cr, (12,sp) see-through 0..31, a0 where the word goes; ends with `retf`). `find_callers.py` gives four callers: the
  three layers' uploads 0x6020b05e, 0x6020b164, 0x6020b266, and 0x601fe3d6 in a factory shell color test (it prints
  "r:%d g:%d b:%d trans:%d"; corrected 2026-12-29, first noted as the AF and face frames'). Both screens use it.
- **The change:** `.hook_nip` there. With Night Mode on, the word is red at the entry's own brightness (Y 77 / 256,
  Cb 128 - 43 Y / 256, Cr 128 + Y / 2), so light on dark stays light on dark. See-through is untouched. White
  (235, 128, 128) becomes (70, 89, 245). The camera's palettes are not changed. `mulu` clobbers MDR, the stock routine's
  return address, so it is kept in d3.
- **At a press:** the flags 0x62b77cb1 + 6 x set + 2 x layer make the camera's next screen update (0x60b1f0e0) send the
  palettes again. An eye at the viewfinder sends them anyway.
- **The button:** function code 3992, a press as Dial Swap's. In the pickers: Night Mode, Dial Swap, Picture Mode, Off.
  Off at each power-on.
- **Emulator:** shooting screen, Super Control Panel, main menu and playback's empty card page are red on black after one
  press and in their own colors after the second (tests `night-mode-*`).
- **Known effect:** colors that carry a meaning (the histogram, a Border drawn in the bars, the color wheel) are red too.
- **Camera (0.42-nm1, 2026-12-28):** the owner's result: "it worked really well". The debug log shows four presses in one
  start and Night Mode off at the end.
