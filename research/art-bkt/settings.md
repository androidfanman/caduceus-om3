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

| Setting | Photo code | State shared between photos | Risk found by reading | Emulator | Camera |
|---|---|---|---|---|---|
| Film Grain, Grain Size | `xb_wl`, `xb_tex`, `xb_dev`, `xb_sel2`, `xb_c1e` | `xb_fx1` per CPU; `TG_OWN` and the tile maker's variables while a texture is made; the 4-entry texture cache. The rest is in the job (`JOB_GRAIN`) | Was high: set-up and development shared state with no owner. Now low: two photos would have to make a texture at once. In the traces of 2 brackets only one CPU made them | `grain-photos-made-together-keep-their-own-texture` | No restart in 15 brackets with COLOR 1 to 4 (fix4) |
| Grain's processing choice | `fd_dec` | none: it reads the photo's own record | Low | `grain-photo-with-drive-priority-takes-detail` | |
| Halation, Halation Radius | `xb_gs`, then `hr_run` | `HR_WRK` and `hr_*`, locked by `hr_busy` | Medium. A second photo waits, 3 s at most, then has no glow. Time and order with many frames unknown | `photo-passes-get-their-own-photos-job`: its own profile's level | |
| Glow / Clarity | `xb_cap` flag 0x80, `xb_wt` | none | Low. Stock's Soft Focus pass: stock memory use with many frames unknown | | |
| Border | `xb_gs`, then `BD_RUN` | none seen (no stored globals in `borders.s`) | Low | `photo-passes-get-their-own-photos-job` | |
| Hue / Luminance | `hl_go` | none seen (values on the stack) | Low | | |
| Saturation, Contrast, Highlight / Shadow / Midtone | stock's own COLOR values | not traced per frame | | | |
| Split Toning, Tone Balance, RGB Curves | `st_run`, `cv_set` | `GS_DATA` per CPU, locked. Without the lock: `cv_pb`, not locked | Low to medium. Two photos in `cv_pb` at once could mix curves | | |
| Blacks / Whites | `tone`, `tw_go` | `tw_tab` per CPU, locked | Low | | |
| Color Mix, Channel Swap, Black and White | `mx_go` | only a counter (`mx_n`) | Low | | |
| WB shift, WB mode / Kelvin | `fw_wbg` | `jp_wb`, written at capture only | Low for a restart. WB shift per frame (`jp_frame`). WB mode / Kelvin: one for the shot | | |
| Sharpness, Noise Filter, Shading Comp. | `xb_nr`, `jp_frame` | none | Low for a restart. Per frame, but Shading Comp. one for the shot | | |
| Shading (vignette) | stock's own | not traced per frame | | | |
| Photo text, code, XMP | `ex_*`, `xb_xmp` | `ex_blk`, `ex_txt`, `ex_code`, `ex_rk`, `xb_xrec` | Medium. One buffer for all photos: a frame can get another's text | | |

ART BKT takes every setting on this branch. The last two columns say what is proven, and a setting that fails on the
camera comes out again.
