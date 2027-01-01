---
date: 2026-12-31
status: camera-tested
areas: [tone-colour, looklab]
branch: feature/color-mix-lightroom-steps
issues: [270]
---

## Color Mix in Lightroom's Calibration steps, -10 to +10
One Color Mix step is now 10 units of a Lightroom Calibration slider, and each value runs -10..+10. A slider at 100 is a
value of 10. Before, a slider at 100 needed 7.8 to 13.5 steps and Color Mix stopped at 7. This is option B of #270.
The SD card build passed a camera test on 2026-12-31 (below). The firmware build, made from the same code, was not flashed. `CURVES.BIN` v3 was not on the card.

**The matrix.** M = inv(S) . Sat . Hue . S. S turns the camera's light into Lightroom's (`lightroom.calibration.scene.natural`
in `webapp/src/data/measured_colour.json`, [measured](2026-12-29-lightroom-calibration-measured.md)). It is built in whole
numbers, 256 = 1.0, each row sums to 256. Worst entry against the exact matrix: 1.83 / 256. Largest entry: 781, so it
fits s16. `research/sl-steps/color_mix.py` is the one source: it writes LookLab's `color_mix.json` and the test cases, and the
build makes `mixnum.inc` and `mixmat.inc` from it. `color_mix.py --check` fails when they are stale.

**Part of the shared color model.** `research/sl-steps/colour_model.py mix hue.red=5` says what a mix does at each hue angle, `check` also
checks the matrix, and `export` writes the mix's numbers after the measured ones. `color_mix.py` has the one Python copy of the math: the
Calibration fit, the WB shift fit, the films and the firmware build use it. In LookLab `matrix.ts` has the 3 x 3 math for both the Color Mix
and Lightroom's Calibration.

**Where the shared math is.** Do not write these again in a tool or a LookLab file:

| Math | Python | LookLab |
|---|---|---|
| sRGB and light, Y / Cb / Cr, Lab, CIEDE2000 | `research/sl-steps/color_space.py` | `webapp/src/lab.ts` |
| 3 x 3 matrices | `research/sl-steps/color_mix.py` | `webapp/src/matrix.ts` |
| The 12 colors, WB shift, Lightroom's sliders | `research/sl-steps/colour_model.py` | `webapp/src/camcolour.ts` |
| Split toning, Tone Balance and RGB curves on the gamma tables | `research/splittone/model.py` `tables()`, with `research/rgbcurves/model.py` | `webapp/src/split.ts`, `webapp/src/curves.ts` |

The emulator suite compares the firmware with the Python column. LookLab's output is byte for byte the same as before the
move: 28 looks as previews and presets, LUT and preset reading. `measured_colour.json` and `color_mix.json` are the same too. The
H / S / L bar (`card/mkhbar.py`) changes in 10 of 4,488 color values, each by 1 of 255, as it now uses the Cb / Cr numbers with the
measurements' four digits. The older fits in `research/film-grading/` keep their own copies, as a record of how they were made.

`firmware/provenance.py` now counts `color_mix.py`, `color_space.py`, `measured_colour.json` and `docs/xmp-fields.json` as sources of a build. Before, a
change in them did not mark a build as out of date.

**Older values.** A linear 6 x 6 table turns old steps into new ones. The camera uses the table alone and stops at 10. LookLab
and the films add a search one step to each side for the smallest mean CIEDE2000 over 27 colors.

**The 22 films with a mix**, in the order hue R, sat R, hue G, sat G, hue B, sat B. The last column is the mean CIEDE2000
between the old and the new matrix on those 27 colors. They are converted, not regraded.

| Film | Old | New | Difference |
|---|---|---|---|
| Portra 400 | 0, 0, 1, 0, -4, -3 | 1, -1, 2, 3, -3, -4 | 0.46 |
| Gold 200 | 0, -2, 2, -1, 0, 0 | 0, -2, 2, -1, 0, 1 | 0.54 |
| Kodachrome 64 | -1, -2, 3, 0, -2, 0 | 0, -2, 5, 0, -1, 0 | 0.36 |
| Portra 800 | 0, 0, -1, 0, 0, 0 | 0, 0, -1, 0, 0, 0 | 0.28 |
| CineStill 800T | 3, 1, 1, 2, -1, -1 | 3, 0, 2, 4, -1, -2 | 0.41 |
| Ektar 100 | 0, 2, 1, 1, 0, -1 | 0, 2, 1, 1, 0, -1 | 0.39 |
| Pro 400H | 0, 0, 0, -1, 0, 0 | 0, 0, 0, -1, 0, 0 | 0.22 |
| Velvia 50 | 0, 0, 2, 1, -1, 0 | 0, 0, 3, 1, 0, 0 | 0.75 |
| Superia 400 | 0, 0, 0, -2, 0, 0 | 0, 0, 0, -2, 0, 0 | 0.35 |
| ColorPlus 200 | 0, 0, -2, -3, -1, 1 | 0, 0, -2, -3, -1, 1 | 0.40 |
| Fuji C200 | 0, 0, -1, -2, 0, 1 | 0, 0, -1, -2, 0, 1 | 0.40 |
| Ektachrome E100 | -1, 0, 6, 0, 1, -1 | 0, 1, 8, -2, 2, 0 | 0.45 |
| Provia 100F | 0, 0, 2, -1, 1, 0 | 0, 0, 2, -2, 1, 1 | 0.31 |
| Aerochrome | -7, -7, -7, -5, -7, 4 | -8, -9, -10, 0, -7, 3 | 0.75 |
| Portra 160 | 0, 0, 0, -1, 0, 0 | 0, 0, 0, -1, 0, 0 | 0.22 |
| Superia 1600 | -3, -1, 0, -3, -3, -2 | -3, -1, 0, -2, -2, -2 | 0.38 |
| Fujifilm 200 | 0, 0, -1, -1, 0, 1 | 0, 0, -1, -1, 0, 1 | 0.28 |
| Fujifilm 400 | 0, 0, -2, -2, -1, 0 | 0, 0, -2, -1, -1, 0 | 0.38 |
| Natura 1600 | 0, 0, 0, -1, 0, -1 | 0, 0, 0, -1, 0, -1 | 0.25 |
| NHG II 800 | 0, 0, 1, -2, 0, 0 | 0, 0, 1, -3, 0, 1 | 0.38 |
| NPS 160 | 0, 1, 0, 0, -1, 1 | 0, 1, -1, -1, -1, 1 | 0.47 |
| Pro 160S | 0, 0, -2, -2, 1, 0 | 0, 1, -3, -3, 0, 1 | 0.72 |

**No regrade is needed for the change of steps** (analysis: the Color Mix alone, not the film's other settings). On an even grid of 729
colors, 95 % change by less than 2 on every film but three: Pro 160S 2.64, Velvia 50 2.68, Aerochrome 2.29. Their largest changes are 6.84,
5.29 and 3.16, on very saturated colors. Two skin colors change by 0.6 or less on the other films, by 1.2 on Pro 160S and 0.95 on
Velvia 50. To check on the camera: one scene with a face on those three films, old version and new.

**Why 10 steps.** One step from 0 changes the 27 colors by 0.6 to 1.2 on average, about as one old step did (0.45 to 1.1). Red Hue and
Blue Hue are the largest (1.2 and 1.1). Twenty steps of 5 units would halve that, for twice the clicks and 2.5 px a step on the wheel.

## Formats
- Camera record `OM3R`: still version 2. Packed curve value 13 = 1 marks a mix in the new steps. It is set in `cv_pk` only and is 0 in
  RAM, where `ck_kset` compares it. `cv_load` converts a slot without it. Older firmware clears the value (read in the code, not run).
- `CURVES.BIN` v3, photo code bytes 46 and 47, XMP `Version="3"`: `docs/FORMATS.md` and `docs/PHOTO_CODE.md`.
- LookLab's look file: a new field `color_mix`. Looks in the browser's storage have no version, so a reused `mix` could be converted twice.

## Lightroom presets in LookLab
- **Opening one:** the fit starts at the preset's own Calibration, a tenth of each slider (`calibrationMix`), and only steps away from those
  values cost it. From zero it stopped early: RedHue 50, RedSaturation -30, GreenHue 80, GreenSaturation 20, BlueHue -70, BlueSaturation 40
  came out as 4, -3, 8, 1, -6, 3 with a mean difference of 1.96. Now it is 5, -3, 8, 2, -7, 4 and 0.54. Four presets with Calibration
  alone: 1.10 to 2.04 before, 0.53 to 0.56 now. With other sliders too, two presets: 3.30 and 2.80 before, 3.38 and 2.63 now.
- **Saving one:** the profile's table and RapidRAW's color bands are made from the new matrix. A profile's preset still writes no Calibration,
  as the table already holds the mix.

## In the firmware
- `mx_mat`, `mx_part`, `mx_times` and `mx_new` are in `.ext15`. All their working values are on the stack, as more than one CPU runs the
  image task. The stack goes no deeper than stock's own deepest call there.
- Cost: about 700 instructions more a pass when a mix is on, 0 without one. The tests keep their own limits for it (4,670 with nothing
  changed, 17,060 with a rebuild).
- **Header.** The Highlight & Shadow header knows -7..+7 and redraws a digit only when its number changes. `mx_val` names a different number
  each time the value changes, and `cv_ic` draws the real digit: the camera's for 0 to 9, ours for "10", in a box of 28 px instead of 16.
  Seen right in om-emu from -10 to +10 on both dials, on the rear screen and in the viewfinder.
- **Hue follows the dial** (after that camera test, tested on its own below). The dot went round against the front dial. Now a click moves it the way the
  color wheel's cursor goes: in om-emu `sub+1` is counterclockwise on both. So the front dial runs the other way from the releases up to v0.42.1.
  Sat was already as on the color wheel: `main+1` is +1 on both. On the camera, turning the front dial clockwise moves the dot clockwise.
- **Wheel.** 5 degrees and 5.1 px a step, so ten steps fill the same area. The colors come from the new matrix.

## Camera test, 2026-12-31
SD card build of 8ebce4f7 (`CADUCEUS.BIN` 4e4b3a78), loader 2cf322de, with the `FILMS.BIN` already on the card (`CURVES.BIN` v2 inside,
older steps). The list: films and edited profiles after the update, the Color Mix page from -10 to +10, photos of a chart and a portrait,
films with a face, live view and video. No problem was seen. The colors were measured afterwards: the camera's matrix is the model's
([light curve](2026-12-31-light-curve-fitted-again-on-raw-copies.md)).

**Dial direction, 2027-01-01.** SD card build of 03d9f024 (`CADUCEUS.BIN` 28e04700), same loader. Passed: front dial clockwise moves the dot
clockwise, the rear dial changes Sat in the HSL wheel's direction, and the header's numbers are right up to 10 and back.

## Dead ends
- A local label `1:` added in `ck_mk` took over the film loop's `bcs 1b`, and every film lost its mix. The emulator test for older
  files caught it. Use a free number when adding a label to an existing routine.
- `static:changed-bytes` failed on 11 pointers that `build.py` already wrote. Their lowest byte had equaled stock by chance, so the
  reviewed runs started one byte late. With this build's addresses that byte differs. The 11 runs in `tools/test/hooks.json` start one byte
  earlier now. No new place is patched.
