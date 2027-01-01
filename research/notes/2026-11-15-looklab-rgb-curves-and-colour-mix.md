---
date: 2026-11-15
status: browser
areas: [tone-colour, looklab]
seq: 90
---

## LookLab: RGB curves and colour mix (2026-11-15; feature/looklab-rgb-curves; browser-checked, not live)
- Owner: RGB curves are camera-tested (feature/rgb-curves test 4), colour mix is coming: update LookLab, as a private
  test page (claude.ai artifact) first.
- `webapp/src/curves.ts`: the camera's curve maths (research/rgbcurves/model.py, test 4: 5 points at 0 / 25 / 50 / 75 /
  100 %, step 48), bit for bit (vitest against the model's values). The preview adds it in split toning's pass
  (`bendSplit`), then the clamp and running max, as st_run. Looks keep `rgb: {r, g, b}` (5 values each; absent = flat),
  in saved lists and share links.
- Editor: an "RGB curves" panel under Highlight & Shadow (as the camera's row): R / G / B, the three curves on the
  camera-style grid, drag a point or use its slider; Reset.
- Not in `LOOKS.BIN` or the photo code (the camera does not read curves from the card yet): the panel says to set the
  same numbers on the camera's RGB row.
- **Colour mix (2026-11-15, after mix test 6 camera-tested):** `curves.ts` `mixMatrix` = research/sl-steps/color_mix.py
  (vitest against its five cases); looks keep `mix: [h R, s R, h G, s G, h B, s B]` (-7..7; absent = none). The preview
  applies it in the WB step, in linear light after the WB gains (the camera: ours x its colour matrix, before the gamma
  stage), so greys stay grey. Editor: a "Color Mix" panel before RGB curves: R / G / B (shared with the RGB panel, as the
  camera's INFO), the ring with three dots (angle = hue, distance = strength), Sat and Hue sliders; Reset. Not in
  `LOOKS.BIN` either: the panel says to set it on the camera's Mix row. Firmware older than v0.28: mix not previewed.
- **The 20 films regraded with curves + mix (2026-11-15; preview only, not camera-tested, not in the films).** Owner:
  "recolor grade the default 20 film sims using the new tools". Each film keeps its v0.29 settings; a search over the
  15 curve points and 6 mix values (the camera's limits) in this preview fits the film to its colour-chart reference,
  the same reference and target as the 2026-11-13 grading (each film relative to its session's average; numbers kept
  outside the repo). Grey patches keep the film's tone; strong mixes are penalised (colour noise). Mean colour error
  over the chart (Lab, exposure taken out), 18 films: 7.9 -> 4.7; on a third of the patches left out of the fit: 8.6
  -> 6.2 (17 of 18 better; Portra 160 5.1 -> 5.8, so its change is doubtful). Velvia 50 14.3 -> 9.0 and Ektachrome
  E100 14.6 -> 7.5 stay the furthest off (the mix reaches its limit on their greens). Kodachrome 64 and CineStill
  800T: no chart reference, unchanged (their reference-photo numbers gave the washed-out v6 looks). Limits: the preview,
  not the camera (it runs the 12 colours before the curves, the camera after); one chart under one light. The fitted
  numbers and the comparison pictures are in the owner's private notes; shipping them needs the firmware's built-in
  films to carry curves and mix (owner's call).
- **Kodachrome 64 and CineStill 800T from internet photos (2026-11-15; preview only).** Owner: "can you regrade
  kodachrome and cinestill based on pictures found on the internet". The reference-photo statistics already measured
  (2026-11-09; HSV 30-degree bins: mean saturation and hue per bin; numbers kept outside the repo) against the same
  numbers on the preview of the 13 sample photos, each film relative to the average of the same nine reference films on
  both sides. Check first: on the 11 films that have both, the chart-scan regrade moves the photo numbers' colour
  strength the right way for 7 (not Ektar, Velvia, C200, Provia) and their lean the wrong way slightly (< 1.2 deg): a
  rough guide for strength, little for lean. So only the mix was fitted (tone and casts in such photos follow their scans
  and edits), lean weighted lightly. Kodachrome 64: mix G Hue +1, Sat -1; colour strength off 10.2 -> 9.1 %. CineStill
  800T: R Hue +1, Sat -1; G Sat -2; B Sat +1; 13.4 -> 7.5 % (its photos are mostly night scenes under lamps).
- **In LookLab (owner: "these look great ... updating the looklab with these new sims and the new camera profile tools
  ... use the new menu order and design"; 2026-11-15, private test page only):** `scripts/films.py` `CURVES_MIX` carries
  the 20 films' curves and mix into `om3films.json` (`rgb`, `mix`), and `filmLook` into the look, so the camera's 20
  preview with their new grades (not in `LOOKS.BIN`: on the camera they need the test firmware's RGB / Mix rows, and to
  ship, the firmware's built-in films must carry them). Saved banks keep their old values until Reset look. The OM-3
  editor follows colour menu test 7 (camera-tested): page 1 Color Mix, RGB curves, Color wheel (HSL), Split Tone
  Balance; page 2 WB Compensation, Highlight & Shadow, Blacks / Whites, Contrast, Sharpness; page 3 Noise Filter,
  Vignette Correction, Shading Effect, Glow Effect, Halation Effect; page 4 Film Grain Effect; small versions of the
  camera's new row pictures in the headings (Mix ring, RGB curve box, colour pie, tone bar, black / white squares, glow
  dot, halation ring); the camera's new titles.
- **Owner's feedback on the test page (2026-11-15):** "notes should be at the very top" (now right under the name) and
  "the color mix wheel does not line up with what is on camera": the Mix ring now draws as the firmware's (mx_pre /
  mx_line, rgbpics.py MX_ANG): a 300 x 300 box with its centre cross, ring r 90, red at the top, green lower right, blue
  lower left (-90 / 30 / 150 deg, screen y down), + Hue clockwise 5 deg a step, radius 90 + 4 per Saturation step,
  start marks, the chosen dot r 13 on a white r 16, the others r 8 dim; header "Saturation / colour / Hue" as test 7.
- Owner: "the looklab doesnt need to have page 1, 2, 3, 4 on it": the page headings are gone; the rows keep the
  camera's order.
- The Mix header and slider say "Sat", as the camera's page does (om-emu on the v0.30 build: "Sat ±0  Red  Hue ±0").
- **CURVES.BIN (2026-11-15; owner's choice "New card file", format from the RGB Curves session, docs/FORMATS.md
  "CURVES.BIN v1" on try/v0.30 c33dc42):** `webapp/src/curvesbin.ts` writes it from the bank and the LOOKS.BIN bytes it
  goes with (each entry's check = CRC-32 of that film's 64-byte record). Export: Save to the SD card and the card zip
  add OM3MOD/CURVES.BIN when the firmware choice is "v0.28 or later" (older firmware never reads it), plus a single-file
  button. The RGB / Mix panels now say it goes to the camera this way (v0.30). vitest `curvesbin.test.ts`: the standard
  20's LOOKS.BIN equals releases/v0.29.5/LOOKS.BIN and CURVES.BIN equals the reference build (card/mkcurves.py) byte for
  byte (sha256 4c009f9c…2291; Portra 400's entry 1c8fb44b 00f0000000001201 0000ffffff00 0000). Not camera-tested
  (firmware reads it from test 9).
- The camera's Mix / RGB headers show R / G / B in the middle (try/v0.30 7a92cd3, owner): LookLab's Mix and RGB
  readouts do the same (the letter in its colour, a little bigger).
- Test 11 (try/v0.30-dl9 333523c, owner: "please center the r,g,b"): the Mix readout's letter centred over the ring
  (a three-column header; measured in the browser: within 1 px of the ring's centre).
