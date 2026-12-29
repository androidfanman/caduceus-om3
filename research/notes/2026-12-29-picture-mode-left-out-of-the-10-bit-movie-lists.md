---
date: 2026-12-29
status: camera-tested
areas: [buttons-dials, menus, video]
branch: fix/picture-mode-button-10bit
issues: [281]
---

## #281 Picture Mode left out of the movie button lists in 10-bit video (first design; the final one is at the end)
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

## Camera result (0.42-pm10, SD card build, 2026-12-29) and the change of plan: no Picture Mode on any video button
- **Owner:** "ok that half worked. it removed it from 10 bit and removed the options from 8 bit." And: video should act as the
  default firmware, in 8-bit and 10-bit. So the codec filter above (`pm_wcnt`, `pm_wvbi`, `pm_10b`) is gone again. Everything
  below is emulator only.
- **8-bit on the camera:** why the options were missing is not proven; a likely reason is at the end. The card's log of that start has no codec setting. It has a
  video button (Delete, 1276) on 3991, two presses taken, and Picture Mode opened twice in video, so 2131 did not read 1 at
  those presses. In om-emu the 8-bit list kept the choice. The new design does not read the codec.
- **Now:** `build.py` puts Picture Mode in the photo lists only. Dial Swap and Night Mode stay in the video lists (owner,
  2026-12-29).
- **A video button set to Picture Mode before:** `mv_get` (`pmbtn.s`, first in `pk_wget`, the facade's GetValue) reads it as Off,
  as `ar_rd` does for the arrows. So the row says Off, the list opens on Off, and a press does nothing. The stored value is not
  written: it stays over a power-off until another choice is made. The cursor no longer lands on C1. `pm_look` acts in photo live
  view (0x5100) only.
- **Gotcha:** `cv_get` ends with `rets`, so it needs `calls`. With `call ..,[],4` the emulator crashed at the start.
- **Tests:** `picture-mode-button-not-offered-in-8-bit-video`, `-in-10-bit-video`, `video-buttons-offer-no-picture-mode` (all
  seven video lists and eleven photo lists, both codecs, and what a stored choice reads as) and
  `video-button-set-to-picture-mode-before-reads-off` are `caught` on main 9f21d8fd. On the codec filter's build all but the
  10-bit one are. `dial-swap-on-a-video-button`, `night-mode-on-a-video-button` and
  `picture-mode-button-for-photos-with-a-10-bit-codec` guard what stays (the first two walk the new, shorter list; the same
  presses on main gave the same log lines).
- **Our films can still be reached in 8-bit video (not changed):** with the movie Picture Mode setting on Same as photo, the
  control panel's Picture Mode lists COLOR 1-4 and FILM 1-20 with our rows. With any other choice it lists the camera's video
  presets. The unmodified firmware lists COLOR 1-4 with the camera's rows there (om-emu, both seen). A film's basic
  settings reach the video through the COLOR block ([#68](2026-11-16-68-our-looks-for-photos-only-video-and-s-q.md)). The
  camera's log names FILM 1 in video too.
- **Night Mode or Dial Swap already on when the switch goes to video (analysis, not run):** each is one flag, 0 at every power-on,
  and nothing clears it at the switch. It stays on in video, as before this change. It goes off with a video button set to the
  same choice, back in photo mode with the photo button, or at the next power-on (Dial Swap at a lever flip too).

## Camera result of the final design: camera-tested 2026-12-29 on 0.42-vf1 (main + the fixes for #281 and #283), SD card version
- **Owner:** "that all looks good", after a list of steps that included the video buttons' lists in H.264 and H.265 (Picture
  Mode gone, Dial Swap and Night Mode there) and the photo list (Picture Mode there). They did not name single steps.
- **The log supports:** 0.42-vf1 ran, one start, no restart, no warning, and the menu was open in photo and in video. Delete's
  movie setting still holds 3991, and no Picture Mode button press was counted (`presses=0`).
- **The log cannot show:** which lists were opened, the codec, or whether Delete was pressed in video. S&Q was not in the steps.

## Likely reason for the missing 8-bit options on 0.42-pm10 (om-emu, 2026-12-29; not proven)
Video has a Picture Mode setting of its own (video menu, page "2. Picture Mode/WB"): Same as photo, or a video preset (Cine1,
Cine2, Flat, OM-Log400, HLG). The owner's camera is on a preset: "video mode doesnt have a color 1-4 it has its own presets".
- **0.42-pm10 in H.264 with Cine1 set:** the button's list still offers Picture Mode, and a press opens Picture Mode with an
  **empty list** (`picture-mode-button: presses=1 opened=1`). With Same as photo the same press lists COLOR 1-4 and FILM 1-20.
- This fits "removed the options from 8 bit" and the camera log's two presses that opened Picture Mode. The log has no line for
  the movie Picture Mode setting, so it cannot prove it.
- The final design takes Picture Mode off the video buttons, so a press can no longer open that page.
