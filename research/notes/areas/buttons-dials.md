---
area: buttons-dials
through: 2026-12-30
---

# Buttons and dials

What the camera's buttons, arrows, dials and Fn lever do with our changes. The color wheel's use of the dials, Delete and INFO belongs to [tone-colour](tone-colour.md), and the Border row to [borders](borders.md).

## Now
- ▲ ▼ ◀ ▶ and Delete have their own rows in Button Function. A Delete press runs its function in photo and video, still erases in playback, and its setting survives a power-off (camera-tested, [Delete step 3](../2026-11-13-delete-button-remap-37-step-3-the-press-in.md)).
- Delete's long press runs the function's long-press step, as AF-ON's does (camera-tested, [fix101](../2026-11-21-fix101-camera-tested.md)).
- The arrows get their release and long press in the button functions' states. Keystone Comp., Flicker Scan and REC are off the arrow list, and a stored one reads as Off (camera-tested for Focus Stacking, Multiple Exposure, AE BKT and ISO, [arrow holds](../2026-12-18-arrow-functions-that-need-a-hold.md)).
- Our own choices come just before Off: on the photo buttons first Metering (3993) and Image Aspect (3994) (emulator, [#289](../2026-12-30-metering-and-image-aspect-on-a-button.md)), then Night Mode (3992), Dial Swap (3990), Picture Mode (3991), Off (3200). The order of the last three is camera-tested ([#250](../2026-12-24-dial-swap-and-picture-mode-before-off.md)); Night Mode in front of them is emulator ([palette words](../2026-12-28-night-mode-the-palette-words.md)).
- Dial Swap switches the dials between the jobs of lever position 1 and 2. A lever flip ends it, and every power-on starts unswapped (camera-tested, [Dial Swap](../2026-12-07-dial-swap-a-button-function-branch-feature.md)).
- Picture Mode on a button opens Picture Mode in one press. AF-ON and the four arrows are camera-tested ([#137](../2026-12-12-picture-mode-on-a-button.md)).
- No video button offers Picture Mode, whatever the codec; Dial Swap and Night Mode stay (camera-tested, [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)). A button set to Picture Mode by an earlier version reads as Off and its press does nothing; the stored value stays (emulator, [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).
- Night Mode on a button turns menus and text red and dims both screens, off at each power-on (camera-tested, [palette words](../2026-12-28-night-mode-the-palette-words.md), [brightness](../2026-12-28-night-mode-the-screen-brightness.md)).
- Night Mode's press now ends in the stock code that restores the brightness (camera-tested, [#275](../2026-12-29-night-mode-stock-code-restores-the-brightness.md)).
- Metering and Image Aspect on a photo button open the strip a Drive button opens, for setting 1 or 269; a Drive button still opens Drive (camera-tested on Delete; Drive and the arrows emulator, [#289](../2026-12-30-metering-and-image-aspect-on-a-button.md)).
- Lowest S/S can be a dial's job in A, with Auto ISO only (camera-tested, [Lowest S/S](../2026-12-07-lowest-s-s-on-a-dial-in-a.md)). ISO-A Upper Limit too (emulator, [after beta9](../2026-12-07-after-beta9-the-speed-stays-lit-for-lowest-s.md)). Both are lit at viewfinder Styles 1 and 2 as well (the fix is emulator, [dial marks](../2026-12-17-dial-marks-at-viewfinder-styles-1-and-2.md)).
- Each Fn lever position keeps its own Drive and Subject Detection, one set for P / A / S / M / B and one for each of C1 to C5 (P group and C1 camera-tested, [log 1 and 2](../2026-12-12-144-lv1-camera-log-1.md)).
- The MF Assist page has two rows for the button's peaking (emulator as a public build, [peaking](../2026-12-05-peaking-in-the-menu-branch-feature-peaking.md)).

## Code and addresses
| What | Where | Status | Entry |
|---|---|---|---|
| Dispatcher, event to action | 0x61083022: key table 0x612f1ee8 (28), function table 0x612f20a8 (80), setting read by 0x610833b3 | emulator | [arrow keys](../2026-11-09-arrow-keys-and-button-function.md) |
| Validator records (a setting's allowed codes) | 0x6061912c, 1712 of 20 B; filed by setting at start-up, 0x60405865 | emulator | [arrow keys](../2026-11-09-arrow-keys-and-button-function.md) |
| Photo settings | ▲ 50, ▼ 51, ◀ 52, ▶ 53, arrow-pad mode 158, Delete 570, AF-ON 1964 | camera-tested for the arrows | [#137](../2026-12-12-picture-mode-on-a-button.md) |
| Movie settings | Fn 1272, REC 1273, CP 1274, Delete 1276, \|o\| 1278, L-Fn 1291, AF-ON 1965, arrows 1280 to 1283 | emulator | [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md) |
| Video Codec | setting 2131: 0 H.264, 1 H.265 | emulator | [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md) |
| The choice list's builder and the facade it asks | 0x611b2cf9; facade words +28 count, +12 value, +32 code, +40 can be picked | emulator | [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md) |
| A stored Picture Mode on a video button reads Off | `mv_get` in pmbtn.s, from peakmenu.s `pk_wget` | emulator | [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md) |
| The strip's setting table (number, setting, routine) | 0x615dd818, 12 B a row; Drive's row 0x615dd848, its routine word now `qp_pick` | emulator | [#289](../2026-12-30-metering-and-image-aspect-on-a-button.md) |
| Our codes in the lists | build.py `dial_swap_menu` | camera-tested | [#250](../2026-12-24-dial-swap-and-picture-mode-before-off.md) |
| State walk's end | `.hook_dl` 0x610ba015: `pm_look`, then `dl_look` | camera-tested | [Delete step 3](../2026-11-13-delete-button-remap-37-step-3-the-press-in.md), [#137](../2026-12-12-picture-mode-on-a-button.md) |
| Panel request turned to Picture Mode | `.hook_pmp` 0x6119a063, `pm_post` | camera-tested | [#137](../2026-12-12-picture-mode-on-a-button.md) |
| Live view states | photo 0x5100, movie 0x5300, 0x5400 (probably recording) | emulator | [Delete step 3](../2026-11-13-delete-button-remap-37-step-3-the-press-in.md) |
| Dial jobs, position 1 or 2 | 0x610835de; screen fillers 0x6122d04b and the marks builders | emulator | [Dial Swap](../2026-12-07-dial-swap-a-button-function-branch-feature.md) |
| Fn lever | functions 534 (photo) and 1326 (movie), flip 0x6108c62e, record `OM3L` v2 | emulator | [#31](../2026-12-04-31-fn-lever-keeps-drive-and-subject.md), [#144](../2026-12-12-144-fn-lever-per-custom-mode-and-off-file.md) |
| Dial marks | `ls_mk`, called from `ls_upd` and `hz_h2` | emulator | [dial marks](../2026-12-17-dial-marks-at-viewfinder-styles-1-and-2.md) |

## Rules and dead ends
- A choice the facade says cannot be picked (+40) stays in the list, only marked. To hide one, leave it out of the validator list, or change the count and the codes ([#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).
- Hiding Picture Mode by the video codec (0.42-pm10) was dropped: on the camera the options were missing in 8-bit too, and video is to stay stock. Likely reason, not proven: with a video preset set (not Same as photo) the button opened Picture Mode with an empty list ([#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).
- No stock action opens Picture Mode from a button. Ours runs OK's own two handlers and changes the panel's request ([#137](../2026-12-12-picture-mode-on-a-button.md)).
- Do not hook the post call 0x6119a06b itself: Film Rolls' card file uses it ([#137](../2026-12-12-picture-mode-on-a-button.md)).
- Copying the state blocks to add a key costs too much space (57 KB for Delete). Send the key to AF-ON's entries at the walk's end ([Delete step 3](../2026-11-13-delete-button-remap-37-step-3-the-press-in.md)); the arrows' copied blocks are gone too ([arrow holds](../2026-12-18-arrow-functions-that-need-a-hold.md)).
- Keystone Comp. on an arrow cannot be switched off by it, because its screen uses the arrows ([arrow holds](../2026-12-18-arrow-functions-that-need-a-hold.md)).
- ▲ and ◀ are written by the camera's rules (1280, 1282 follow the arrow-pad mode), and the rules share value lists: never edit one in place ([arrow keys](../2026-11-09-arrow-keys-and-button-function.md)).
- A validator record renamed by an SD card build has to be filed again, or its picker opens blank ([#137](../2026-12-12-picture-mode-on-a-button.md)).
- om-emu reads the arrow pad's mode as 1 whatever the menu took, and does not wire Fn, L-Fn and the front buttons ([#137](../2026-12-12-picture-mode-on-a-button.md)).
- The menu opens again on its last page, across a power-off too, so a test's walk must not count on page 1 ([#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).

## Open
- #281 in S&Q was not run ([#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).
- With Night Mode or Dial Swap switched on by a photo button, video keeps it on, and only a video button set to the same choice switches it off there. Not run (analysis, [#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).
- High Res, Live ND, Live GND, HDR, Magnify and Multi Function on an arrow may work since the arrows got their holds. Not tried ([arrow holds](../2026-12-18-arrow-functions-that-need-a-hold.md)).
- Not said in the 2026-12-24 camera test: which buttons, the movie list, and whether buttons set before the update kept their function ([#250](../2026-12-24-dial-swap-and-picture-mode-before-off.md)).
- Fn lever sets: the off file, Recall, Assign and a custom mode on Reset were not seen on the camera ([log 1 and 2](../2026-12-12-144-lv1-camera-log-1.md)).
- Whether Night Mode was tried with EVF Auto Luminance on is not known ([brightness](../2026-12-28-night-mode-the-screen-brightness.md)).

## History
- `2026-11-09` The button tables, the arrows and the first pickers ([arrow keys](../2026-11-09-arrow-keys-and-button-function.md)).
- `2026-11-14` Delete as a function button, released as v0.29.3 ([Delete step 3](../2026-11-13-delete-button-remap-37-step-3-the-press-in.md)).
- `2026-11-21` Delete's long press ([fix101](../2026-11-21-fix101-camera-tested.md)).
- `2026-12-07` Dial Swap and Lowest S/S on a dial ([Dial Swap](../2026-12-07-dial-swap-a-button-function-branch-feature.md), [Lowest S/S](../2026-12-07-lowest-s-s-on-a-dial-in-a.md)).
- `2026-12-13` Picture Mode on AF-ON and the arrows ([#137](../2026-12-12-picture-mode-on-a-button.md)).
- `2026-12-18` The arrows' holds ([arrow holds](../2026-12-18-arrow-functions-that-need-a-hold.md)).
- `2026-12-24` Our choices moved before Off ([#250](../2026-12-24-dial-swap-and-picture-mode-before-off.md)).
- `2026-12-28` Night Mode ([palette words](../2026-12-28-night-mode-the-palette-words.md)).
- `2026-12-29` Picture Mode left out of the video buttons' lists ([#281](../2026-12-29-picture-mode-left-out-of-the-10-bit-movie-lists.md)).
