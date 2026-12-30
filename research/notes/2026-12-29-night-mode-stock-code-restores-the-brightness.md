---
date: 2026-12-29
status: camera-tested
areas: [buttons-dials, menus]
branch: claude/project-thread-vhtpv3
issues: [275, 182]
---

## Night Mode: the stock code restores the brightness after a press (camera-tested)
- **The change:** `ni_press` (`night.s`) ends a press with `jmp NI_BRIGHT` (0x601f32dd), the end of a longer stock
  function. It finds the screen that is on, reads its brightness setting (key 0x8279 or 0xd7f9), adds 7, sends the display
  command 7, waits, and returns with `ret [d2,d3,a2,a3],84`. Our copy of these steps is gone.
- **The frame:** that `ret` ends our call, so `ni_press` is called with `[d2,d3,a2,a3],84`. The stock code writes only
  (36,sp) of it. The three frames were compared in the disassembly of the build.
- **Two differences from our copy:** no check that the setting is in -7..7, and with neither screen on the command is
  sent all the same. The command's step 0x601f2d2c then sets nothing (read in the disassembly).
- **Space:** `.ext16` is 64 B smaller (118,592 to 118,528 B). `.ext1` is unchanged.
- **Emulator:** build of c2d78fbe, package sha256 230b863a…: full suite 564 pass, 0 known, 0 FAIL, with the 10
  Night Mode tests in it. The SD card suite has no Night Mode test.
- **Camera (0.42-nc1, SD card version, 2026-12-29):** the owner was asked to switch it on and off on the rear screen and
  in the viewfinder: "everything went well". The debug log has `night-mode: on=no presses=10`, no warnings and no crash
  note. It does not say which screen each press was on. The flashed version of this change was not on a camera.
