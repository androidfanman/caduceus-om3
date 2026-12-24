---
date: 2026-12-24
status: camera-tested
areas: [tone-colour, menus, bugs]
branch: fix/shading-slider-252
issues: [252]
---

## Shading's cell and slider stood still on COLOR 1-4: setting 1016 is the current Shading, not a filter

- **Symptom** (camera, v0.42; same in om-emu): the dial changes Shading, but the slider's dot does not move. In om-emu
  the left column's number stays too, while the title's value and the '*' are right.
- **Cause:** the camera reads GetValue(1016), the current picture mode's Shading, for the left cell (0x611d0a04) and for
  the slider (0x611d1083). The title and the '*' read COLOR k's own setting, 912 + k. Since #237 (b7909608) `cf_get`
  answered 1007 to 1016 on COLOR 1-4, 1016 with the Color Filter: 0 with no filter. With Yellow on, a Shading of 0 showed
  as +1.
- **1016 is no filter:** on MONO 1 with the filter Yellow and the level +1 it reads 0, and -2 with Shading -2. The Color
  Filter page reads only 1007 + k, 1012 + k and 1011.
- **Photos** (analysis, [s1](2026-11-18-gentler-shading-s1-our-own-vignette-on-stills.md)): the capture reads 1016 through
  the camera's own getter, not the facade, so they keep their Shading. The owner saw the effect work on the camera.
- **The commit:** the build of 2720de82 (the commit before #237) reads right, the build of b7909608 wrong.
- **Fix:** `cf_get`, `cf_set` and `cf_deft` take 1007 to 1015 only.
- **Tests:** `shading-cell-and-slider-follow-the-value` and `shading-does-not-show-the-color-filter` fail on the v0.42
  build and pass with the fix (package 1ceada9db9e209c0...). The SD card build of v0.42 has the fault too, and the fix cures it
  there (om-emu). The other slider rows and the Color Filter pages of COLOR 1 and MONO 1 draw as before.
- **Camera** (2026-12-24, flashed test build 0.43-t1, package e5f86436..., which has this fix together with #250 and a #229 trial;
  its `filterrow.s` is this branch's): the owner says the slider works. All the other results above are om-emu or analysis.
- **Not confirmed on the camera:** which COLOR and film it was tried on, the left column's number, a Color Filter on
  (Yellow), and the SD card version.
