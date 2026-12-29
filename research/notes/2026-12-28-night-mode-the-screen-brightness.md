---
date: 2026-12-28
status: camera-tested
areas: [menus, buttons-dials]
branch: claude/project-thread-ah1cas
issues: [182]
---

## Night Mode: both screens at the camera's lowest brightness
- **The camera's own way:** the display task's command 7 (0x601f2d2c) takes an index 0..14, the setting + 7; 15 and 16
  switch the backlight on and off.
  - Rear screen: table 0x602d4b44 {index, percent as a float}, 0 = 2.5, 7 = 42.5, 14 = 100, set at 0x601f3ca9 (254.0 = off).
  - Viewfinder: table 0x602d5638 {index, panel level, OSD level}, 0 = 7 / 128, 7 = 28 / 101, 14 = 97 / 38. The panel level
    goes out through the register writer 0x601f45fb from the buffer 0xa32da6c6 (byte 5), the OSD level through 0x601f3639.
    EVF Auto Luminance skips command 7 and sets the level by itself, through the same two routines.
- **The change:** with Night Mode on, `.hook_nil`, `.hook_nie` and `.hook_nig` lower what these three routines get to the
  values of brightness -7. The settings are not written, so the owner's brightness comes back when it is switched off.
  Backlight off (254.0) and the viewfinder's dark mode (OSD level 32) pass unchanged.
- **At a press:** command 7 is sent with the setting's own index, and 0x601f34f2 makes the automatic viewfinder level set
  itself again.
- **Emulator:** rear screen 42.5 to 2.5 percent and back; viewfinder 28 / 101 to 7 / 128 and back with Auto Luminance off.
  With it on, only the "set again" mark is checked: the emulator does not run the automatic step.
- **Space:** section 1's tail is now 1740 of 1760 B.
- **Camera (0.42-nm1, 2026-12-28):** the owner's result: "it worked really well", no complaint about the dimness. They did
  not say whether EVF Auto Luminance was on.
- **The two "off" values (2026-12-29, from the review of PR 267):** `night-mode-keeps-the-backlight-off` and
  `night-mode-keeps-the-viewfinder-dark` give the hooks 254.0 and 32 with Night Mode on, and check that the stock code gets
  them back unchanged. The press test (`ds_key` in `dialswap.s`) is now shared with Dial Swap.
