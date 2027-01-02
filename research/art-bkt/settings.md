# ART BKT safety of every COLOR / FILM setting (#301, working table)

From reading the source. "Emulator" and "Camera" say what was run. Empty: not run.

Whose profile: since `jobprofile.s` the photo's own profile number is in the top byte of its job's flags (S+16), and every
development step (Color Mix, curves, Split Toning, Blacks / Whites, Hue / Luminance, Grain, Halation, Glow, Border) reads it
there. Emulator: `photo-takes-its-own-profiles-look`. Stock tests those flags by single bits only, in 0x604b0000..0x604cd000.
The camera reads WB shift, Sharpness and Noise Filter once for the shot. `jp_frame` writes the frame's own into its record
(emulator: `art-bkt-later-frames-take-their-own-settings`). The XMP look follows the record too.
A film that is not in slot 4 has its own entry in `bs_tab` (`bktfilms.s`), made with the shot's list, so later edits do not
reach the photo. Emulator: `art-bkt-film-that-is-not-on-takes-its-own-look`, byte for byte as the same film in slot 4.

Limits, one value per bracket, from the profile that is on:

- **Shading Comp.:** the camera asks the lens for it at the exposure.
- **WB mode and Kelvin:** the record has one WB mode (+37640, +37644). A task of its own (0x6055d60a, 0x6055d769) makes the
  color gains from it (+37462) for each request it gets, not in the frame loop. From reading the code: not traced on a
  bracket. Every built-in film is on Auto, so this shows only when someone gave a profile its own mode. WB shift is per frame.

Camera, film7 on the SD card build, RAW+JPEG, 58 photos in 11 brackets and 7 other saves: no restart, no warning in the log.
Natural on with COLOR 1 to 4 (3 brackets of 5), FILM 4 on with FILM 2 and 3 (5 of 3), FILM 4 on with 2 Art Filters, COLOR 2, COLOR 4,
FILM 2 and 3 (3 of 7). By eye, every frame had its own look and no frame another's: black and white on COLOR 1, grain only on
COLOR 2 and COLOR 4, and the films' own names and codes.

Camera, film8 on the SD card build, RAW+JPEG, 9 brackets in three quick sets of 3, and one RAW edit: no restart, no warning in the
log, normal power-off. COLOR 1 on with COLOR 2 to 4 and FILM 2 to 4 (3 of 7), COLOR 1 on with COLOR 2 to 4 (3 of 4), FILM 2 on with
COLOR 2 and COLOR 4 (3 of 3). Each of the 42 frames had its own look by eye, its own name and its own XMP look.

Camera, rel2 on the SD card build, JPEG, COLOR 1 on, 89 photos in 6 brackets: COLOR 2 (Glow / Clarity 5), COLOR 3 (Border 5,
Halation 5) and COLOR 4 (Color Mix, grain 5) in 3 quick brackets of 4, the same with all 20 films (2 of 24), and with 5 of the
camera's profiles and filters too (1 of 29). No restart, no warning, normal power-off. Each setting only on its own profile's
frames, and every name and XMP look right. Halation: no photo waited or lost its
glow in the first 5 brackets. The log was written before the sixth was done.

| Setting | Photo code | State shared between photos | Risk found by reading | Emulator | Camera |
|---|---|---|---|---|---|
| Film Grain, Grain Size | `xb_wl`, `xb_tex`, `xb_dev`, `xb_sel2`, `xb_c1e` | `xb_fx1` per CPU; `TG_OWN` and the tile maker's variables while a texture is made; the 4-entry texture cache. The rest is in the job (`JOB_GRAIN`) | Was high: set-up and development shared state with no owner. Now low: two photos would have to make a texture at once. In the traces of 2 brackets only one CPU made them | `grain-photos-made-together-keep-their-own-texture` | No restart in 15 brackets with COLOR 1 to 4 (fix4). Grain only on the grain profiles' frames in 6 brackets (film7) |
| Grain's processing choice | `fd_dec` | none: it reads the photo's own record | Low | `grain-photo-with-drive-priority-takes-detail` | |
| Halation, Halation Radius | `xb_gs`, then `hr_run` | `HR_WRK` and `hr_*`, locked by `hr_busy` | Medium. A second photo waits, 3 s at most, then has no glow. Time and order with many frames unknown | `photo-passes-get-their-own-photos-job`: its own profile's level | Only on its own frames in 6 brackets, 3 of them with 2 such frames. None without glow in the 5 the log covers (rel2) |
| Glow / Clarity | `xb_cap` flag 0x80, `xb_wt` | none | Low. Stock's Soft Focus pass: stock memory use with many frames unknown | | Only on its own frames in 6 brackets (rel2) |
| Border | `xb_gs`, then `BD_RUN` | none seen (no stored globals in `borders.s`) | Low | `photo-passes-get-their-own-photos-job` | Only on its own frames in 6 brackets (rel2) |
| Hue / Luminance | `hl_go` | none seen (values on the stack) | Low | | |
| Saturation, Contrast, Highlight / Shadow / Midtone | stock's own COLOR values | not traced per frame | | | |
| Split Toning, Tone Balance, RGB Curves | `st_run`, `cv_set` | `GS_DATA` per CPU, locked. Without the lock: `cv_pb`, not locked | Low. `cv_pb` is live view's (CPU 2 in every trace) and a photo has CPU 0's own area. To mix, one photo's build must break into another's while live view builds. The same on `main` | | |
| Blacks / Whites | `tone`, `tw_go` | `tw_tab` per CPU, locked | Low | | |
| Color Mix, Channel Swap, Black and White | `mx_go` | only a counter (`mx_n`) | Low | | Each frame its own mix in 6 brackets (rel2). Black and white on COLOR 1 only (film7, film8) |
| WB shift, WB mode / Kelvin | `fw_wbg` | `jp_wb`, written at capture only | Low for a restart. WB shift per frame (`jp_frame`). WB mode / Kelvin: one for the shot | | |
| Sharpness, Noise Filter, Shading Comp. | `xb_nr`, `jp_frame` | none | Low for a restart. Per frame, but Shading Comp. one for the shot | | |
| Shading (vignette) | stock's own | not traced per frame | | | |
| Photo text, code, XMP | `ex_*`, `xb_xmp` | `ex_blk`, `ex_txt`, `ex_code`, `ex_rk`, `xb_xrec` | Medium. One buffer for all photos: a frame can get another's text | `art-bkt-later-frames-get-their-own-look` | Names and codes right in 11 brackets (film7). XMP look wrong in 4 frames, fixed since and right in all 42 frames of 9 brackets (film8) |

ART BKT takes every setting on this branch. The last two columns say what is proven, and a setting that fails on the
camera comes out again.
