---
date: 2026-12-29
status: analysis
areas: [looklab, tone-colour]
branch: feature/color-mix-calibration
issues: [236]
---

## Lightroom's Calibration as a matrix
LookLab's import now converts Lightroom's Calibration sliders.
Measured in Lightroom Classic 16.0.1 with the plug-in's menu lines 5 and 6: 62 exports of a chart PNG and 52 of an OM-3
RAW, 16-bit ProPhoto RGB. Differences are CIEDE2000. Nothing here was checked on the camera.

**The rule.** Calibration works in linear ProPhoto RGB. For each primary j, at slider value v / 100:
- Hue: `M[next][j] = +0.328 v`, `M[prev][j] = -0.328 v`
- Saturation: `M[next][j] = M[prev][j] = -0.401 v`
- Each diagonal makes its row 1, so grays stay gray. The three Hue sliders act first, then the three Saturation sliders.

This is Color Mix's own form in another color space. The strength is the same for red, green and blue.

| Chart | Mean | 95 of 100 below |
|---|---|---|
| No model | 3.92 | 11.24 |
| Model | 0.10 | 0.31 |
| Values not in the fit (25, 75) | 0.07 | 0.24 |
| Several sliders together, not in the fit | 0.17 | 0.48 |

Grays move 0.02 at most.

**The order.** Calibration comes before the profile's own color table, the HSL sliders, Saturation and the tone curve.
Placed after HSL, Saturation or the curve, the model's error is 4.9, 1.4 and 2.6.

**In LookLab** (`lightroomCalibration` in `webapp/src/camcolour.ts`). LookLab starts from a finished JPEG, not from the
scene. It goes back to light with the camera's curve, then to the scene's ProPhoto RGB with a 3 x 3 fitted for Camera
Natural and one for Adobe Standard. On colors not used in the fit:

| RAW | No model: mean, 95 of 100 below | Model: mean, 95 of 100 below |
|---|---|---|
| Camera Natural | 5.11, 14.24 | 1.09, 2.96 |
| Adobe Standard | 4.83, 12.89 | 0.90, 2.98 |

The goal was a mean of 1 and 95 of 100 below 2. The mean is about there, the strongest colors are not. The cause is
Adobe's color table, which LookLab does not have. With the table of Camera Natural in the calculation, the mean was 0.51.
That was a one-off calculation. Its script is not in the repository, as it reads Adobe's files.

A preset that only uses Calibration now fits "close" in four of five made-up presets. The fifth has Blue Hue at -100. It
ends at 4.17, just over the limit of 4, because the camera's Blue Hue stops at -7. A search that starts from Color Mix
gave the same results, so the search is unchanged.

**Export: no change.** The profile's table already holds Color Mix. Calibration values on top would apply it twice. A test
checks that none are written. Lightroom's export of the Portra 400 profile, which has Color Mix, differs from LookLab's
film by 0.13 on average (CIE76, 204 colors of the RAW, from the same Adobe Standard colors). Without the mix it is 7.5.
On the camera's own colors the difference is 6.4. The step from the camera's colors to Adobe Standard alone gives 6.3 on
these very strong colors, so the mix is not the cause.

## Color Mix range and step size
The tables below come from one-off calculations with LookLab's code, except the first (`calibration.py reach`).

One slider at 100, in steps of today's Color Mix (`calibration.py reach`, Camera Natural). Color Mix stops at 7.

| | Red | Green | Blue |
|---|---|---|---|
| Hue | 11.3 | 7.8 | 13.5 |
| Saturation | 8.1 | 9.7 | 10.2 |

The mean is 10.1 steps, so 7 steps equal 100 at a step of 11.5 / 256. Today's step is 8 / 256. A slider also needs up to
3.5 steps of the other settings, as the two color spaces differ.

Muted red, green and blue, turn in degrees of OKLCH hue at the two ends of Hue, and chroma at the two ends of Saturation:

| | Lightroom -100, +100 | Step 8 | Step 12 | Step 16 |
|---|---|---|---|---|
| Red Hue | -36, +67 | -29, +46 | -36, +62 | -41, +71 |
| Green Hue | -15, +17 | -13, +16 | -18, +23 | -22, +29 |
| Blue Hue | -59, +33 | -33, +22 | -49, +29 | -60, +34 |
| Red Saturation | x0.52, x1.57 | x0.67, x1.41 | x0.54, x1.64 | x0.43, x1.87 |
| Green Saturation | x0.53, x1.52 | x0.70, x1.33 | x0.57, x1.51 | x0.46, x1.67 |
| Blue Saturation | x0.50, x1.65 | x0.68, x1.40 | x0.55, x1.62 | x0.44, x1.85 |

Green moves least in Lightroom too.

The first row is the share of LookLab's test colors with a channel at its limit. The others are the change of the 22
built-in films that use Color Mix (mean CIE76 difference):

| | Step 8 | Step 12 | Step 16 |
|---|---|---|---|
| Share of colors at the limit, one setting at 7 | 4.1 % | 6.5 % | 9.3 % |
| Films, stored values untouched: mean, worst | 0 | 1.91, 7.72 (Aerochrome) | 3.78, 15.19 (Aerochrome) |
| Films, stored values converted and rounded | 0 | 0.81, 1.43 (CineStill 800T) | 1.71, 3.48 (Superia 1600) |

A longer range at the same step, on two presets that hit the limit of 7 (LookLab's fit, lower is better). Three weaker
presets do not change:

| | Limit 7 | Limit 10 | Limit 14 |
|---|---|---|---|
| Blue Hue -100 with other sliders | 4.17 | 2.94 | 2.06 |
| Red Hue +100 | 3.02 | 1.69 | 1.07 |

**Options**
1. **Keep 8 and 7 steps.** Films, saved looks, `CURVES.BIN` and photo codes stay as they are. Import works, and strong Hue presets
   stop at the camera's limit.
2. **Go to 12 and convert the stored values.** It matches Lightroom best. All 22 films change slightly, 5 of them by more
   than 1. Saved looks, `CURVES.BIN` and photo codes need a version mark, or an old one gives a stronger look. Each step
   is coarser.
3. **Go to 12 and regrade the films.** The same work on the formats, and each film is fitted again for the new step.
4. **Keep 8 and go to 10 steps.** 10 steps are about Lightroom's mean of 10.1. Stored values keep their look. The wheel
   needs smaller moves a step: at 7 degrees, neighbors overlap past 60. Older versions refuse or clamp values past 7.

5. **Go to 10 steps, each worth 10 in Lightroom.** The firmware and LookLab would build Lightroom's own matrix, moved
   into the camera's light, in place of today's. The range is then Lightroom's in all six settings. Stored values need a
   conversion and a version mark, as in option 2.

Options 4 and 5 in numbers, from one-off calculations with the matrices only (CIEDE2000, 27 colors):

| | Option 4 | Option 5 |
|---|---|---|
| 400 random presets with all six sliders, whole steps: mean, 95 of 100 below | 1.29, 4.49 | 0.54, 0.88 |
| Change of one step, smallest and largest of the six settings | 0.47, 1.08 | 0.56, 1.18 |
| The 22 films, converted and rounded: mean, worst | 0 | 0.47, 0.96 (Aerochrome) |

One step of option 5 is about as large as one step today. Aerochrome needs 12 steps of Green Hue in option 5. In option 4,
Green Hue and Red Saturation go 28 % and 23 % past Lightroom's 100. A limit of 8 on those two does not help: the mean
difference on random presets goes from 0.98 to 1.06, without rounding.

#270 is open on which option to take. Nothing is decided. A new step would also change `mx_go`, which multiplies by 8 with a shift.
