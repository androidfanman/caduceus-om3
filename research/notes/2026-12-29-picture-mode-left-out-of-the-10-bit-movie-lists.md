---
date: 2026-12-29
status: emulator
areas: [buttons-dials, menus, video]
branch: fix/picture-mode-button-10bit
issues: [281]
---

## #281 Picture Mode left out of the movie button lists in 10-bit video (emulator only, camera test pending)
With Video Codec H.265 (10-bit) the camera has only OM-Log400 and HLG: no COLOR mode and no film to pick. The movie
Button Function lists still offered our Picture Mode (code 3991), and the owner saw a press do nothing on the camera.

### What was found (om-emu)
- **Video Codec is setting 2131:** 0 H.264 (8-bit), 1 H.265 (10-bit). Read before and after changing it in the menu, and
  the menu's write of 1 was seen. An earlier guess, 2103, is wrong: it stayed 1.
- **How a button's list is made:** 0x611b2cf9 (called at 0x611b2fb3) asks the settings facade, the object 0x60b8696a
  returns: word +28 how many choices (stock 0x60b86e09), +12 the value now, +32 the code at a place (stock 0x60b87031),
  +40 whether it can be picked (stock 0x60b86a01). For Delete's movie setting: 1 count call, 35 code calls, 35 "can it
  be picked" calls. A choice that cannot be picked stays in the list, only marked, so +40 cannot hide one.
- **Movie button settings:** Fn 1272, REC 1273, CP 1274, Delete 1276, |o| 1278, L-Fn 1291, AF-ON 1965. Picture Mode is
  at place 33 in all seven (35 codes; L-Fn 36, with 3209 after Off). The arrows' movie lists never had it.
- **A press in 10-bit before the change:** it ran OK's two handlers and opened a Picture Mode page with empty names.
  Right on that page changed the video profile from OM-Log400 to HLG. The camera was not stuck afterwards. This is not
  what the owner saw (nothing), so the emulator and the camera differ here.

### The change
- `pm_wcnt` and `pm_wvbi` (`pmbtn.s`) sit in the chain our facade words already use (`pk_wcnt` / `pk_wvbi`, then
  `sl_cnt` / `sl_vbi`). For the seven settings with 2131 = 1 the count is one less, and the codes from place 33 on move up
  by one. `build.py` stops if Picture Mode is not at place 33 in a movie list.
- `pm_look` leaves the press alone in movie live view (0x5300) with 2131 = 1. The button's setting is never written, so it
  works again in 8-bit.
- H.264, every photo list, Dial Swap and Night Mode are unchanged. No new hook or patch site. `.ext16` grows from 118528
  to 118720 B.

### Known effect
In 10-bit, opening the list of a button that is set to Picture Mode puts the cursor and the "current" mark on the first
choice, C1, because the camera falls back to place 0 for a value the list does not hold. The row itself still reads
Picture Mode. MENU leaves the setting alone; OK there sets C1.

### Tests
- `caught` on main 9f21d8fd: `picture-mode-button-not-offered-in-10-bit-video`,
  `picture-mode-button-does-nothing-in-10-bit-video`, `button-lists-in-10-bit-video` (all seven lists, asked directly).
- Pass on both builds, guards for what must not change: `picture-mode-button-offered-in-8-bit-video`,
  `picture-mode-button-for-photos-with-a-10-bit-codec`, `picture-mode-button-keeps-its-setting-through-10-bit-video`,
  `picture-mode-button-list-left-with-menu-in-10-bit-video`.
- **Not covered:** a real camera, and S&Q (the emulator does not start with the switch there). The buttons other than
  Delete were checked by asking their lists directly, not by walking the menu.
