---
date: 2026-12-31
status: camera-tested
areas: [tone-colour, looklab]
branch: feature/color-mix-lightroom-steps
issues: [270]
stock-index: none
---

## LookLab's light curve, fitted again on 16 copies of one RAW
Differences are CIEDE2000, LookLab's prediction against the camera's JPEG. About 1 is the smallest difference an eye sees.

**What was off.** LookLab turns JPEG values into light with one curve, for the WB shift, Color Mix and Color Channels. The curve of
2026-12-17 had no value above 250 of 255 behind it and put white twice as far above the next bright tones as it is. Strong bright colors came out
wrong with a Color Mix.

**How it was measured.** One chart photo (168 patches, out of focus on purpose so that the screen's pixels do not show), developed
with RAW Data Edit and Current: each Color Mix value at -10 and +10 alone, then the WB shift at A+5, A-5, G+5 and G-5.
Handheld photos, one a setting, do not work for this: grays, which Color Mix cannot move, differed by 0.8 to 2.5.

| Patches | Old curve | New curve |
|---|---|---|
| The 12 Color Mix copies | 1.01 | 0.56 |
| The 4 WB copies | 0.72 | 0.42 |
| The 29 brightest patches (a channel at 97 % or more), which the patch scores above leave out | 3.84, worst 32.5 | 0.92, worst 3.1 |
| Nine handheld photos, not in the fit, one exposure factor each | 1.48 | 1.04 |

- Fitted on three quarters of the copies, the curve does as well on the others (0.56 and 0.42).
- **The matrix is right.** The maker notes (0x2040, 0x0200) hold the camera's matrix times ours: each of the 12 is within 5.3 / 256 of the
  model. A free 3 x 3 fitted to half the patches does no better on the other half (1.22 against 1.01 with the old curve).
- **The WB shift** is exact too: 648 to 712 and 582 in 0x0100 for 5 steps, 2 % a step.

**What did not change: the camera.** The Color Mix matrix comes from Lightroom's numbers through the old curve (`calibration.py`). The new
one would move an entry by 5 / 256 at most and bring LookLab's Calibration from 1.18 to 1.17 of Lightroom's exports. So `calibration.py` keeps the
old curve in `data/scene_light.json`, and the firmware and the films stay as they are. Those exports were 1.06 with the old curve in
LookLab: Lightroom's own pictures fit the new one a little less.

**Presets.** Over 12 grades that bend the channels, the fit ends at 1.35 on average (1.54 before). One of them got worse (0.99 to 1.85): the
search goes a step at a time and stops at a strong WB shift. One more start, all sliders but WB first, did not help.

**To do it again:** `research/sl-steps/wb_shift.py DIR ZERO A+5 A-5 G+5 G-5 MIX ...`, then `colour_model.py export`. The Color Mix values
are read from the photos.
