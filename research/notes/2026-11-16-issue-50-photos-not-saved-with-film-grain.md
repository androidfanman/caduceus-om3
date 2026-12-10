---
date: 2026-11-16
status: analysis
areas: [grain, films, bugs]
issues: [50]
seq: 89
---

## Issue #50: photos not saved with Film Grain (2026-11-16; analysis only, not reproduced)
- Report (User1211-per, v0.29.4, then v0.29.5): Grain changed on a film (FILM 13 Pro 160S, FILM 10 Velvia 50 and
  others: the standard films, none with grain built in) -> the film gets its '*', the camera seems to take the photo,
  but nothing is on the card or in playback. Grain back to the film's own (Off) -> photos save. Noise Filter changed:
  photos save. With or without a half-press before the change.
- Their CADLOG (v0.29.5, 53 shutter events, COLOR 3 FILM 15 throughout): card files all match, films from camera
  memory, saves 1, nothing unusual. v0.29.5's log has no camera settings and no photo count, so it cannot show the
  cause. (Events 26-35 read save result 0: STATUS is cleared at the editor's first use after a load.)
- Owner's camera: grain has saved in every test since v0.25 (single, bursts, RAW+JPEG, Glow / Clarity, Shading,
  Halation). So their camera settings likely differ. Guess: fast grain swaps a COLOR still to Grainy Film's work list
  (the camera's Art Filter route), so a mode where the camera allows no Art Filter (Hi Res Shot, Live ND, focus
  bracketing / stacking, HDR, multiple exposure, Pro Capture?, digital tele-converter) or RAW only may lose the photo.
  Next: their image quality, aspect, drive / shutter and computational modes (a photo with Grain off, same settings:
  its EXIF), or the owner tries those modes with grain.
- **Owner's camera, test 13, grain test for #50 (2026-11-16; camera-tested): not reproduced.** FILM 10 Velvia 50 with
  Grain High (COLOR 2), then FILM 15 on COLOR 3: 54 shots PB162816..869, numbers with no gap, every one saved (102
  files: 54 JPG, 47 ORF, 1 ORI). Saved: JPEG LF and M (3200 x 2400), RAW+JPEG, aspects 4:3 / 16:9 / 3:2 / 6:6 / 3:4,
  anti-shock, sequential (3 and 6), silent sequential SH1 (4), Pro Capture (13), hand-held High Res (8160 x 6120 + ORI),
  Live GND (GND8), HDR2 (the camera switches to Natural there: no film, no grain), focus bracketing (9), digital
  tele-converter (x2), COLOR 3 FILM 15 single. Not in the files: RAW only, Live ND, multiple exposure, focus stacking,
  silent single. CADLOG: "nothing unusual", photos counted 87 (counted once per EXIF fill; the 33 above the 54 saved
  shots are likely the multi-frame modes' frames: guess).
- Reporter's log on v0.30.3 (2026-11-17): A, f/4, ISO 200, 1/1.6..1/2.5 s, FILM 1, Drive [32], AF [1] (C-AF), face / eye
  [6]; 4 photos counted in 57 events, nothing unusual.
- **Owner's camera, test 5 (2026-11-17; camera-tested): not reproduced with their exposure and AF.** FILM 1 (changed),
  M, f/4, ISO 200, 1/2 s, C-AF, face / eye [6], Drive [11]: 18 shots PB173018..035, all saved (JPG + ORF): 5 single
  presses, a 6-shot burst with anti-shock, a 7-shot burst (EXIF "Sequential, Fast"). Left: the drive mode. Code 32 is
  one of the owner's bursts too (the 10-shot "Sequential, Fast" burst at the end of grain g2b, 2026-11-16, COLOR 1, no
  grain), but its EXIF reads the same as code 11's, so which menu mode it is is not known.
- **Owner's camera, every drive mode with grain (2026-11-17, test 5, FILM 1 changed, A, 1/40 or 1/160 s):** 82 photos
  PB173037..118 saved (EXIF list in the private card backup). Drive codes from the log's photo counts against the
  EXIF: 11 Sequential + anti-shock, **32 Sequential (plain: PB173042-043, 2 shots, saved)**, 40 SH1, 41 SH2, 39 Pro
  Capture, 42 Pro Capture SH1, 43 Pro Capture SH2 (single and single + anti-shock before them). Two loose ends: the
  log counts 83 photos this power-on but PB173036 (the first after switch-on) is not on the card; and the last mode
  tried (code 0, events 49-54) counted no photo and wrote none. The reporter's exact combination (code 32 at about
  1/2 s) is still untested.
- Drive code 0 = Single (PB173134 below; its EXIF says "Anti-shock", see the correction below).
- **Owner's camera with the default 20 films (2026-11-17, test 5; the v0.30.3 LOOKS.BIN made new to the camera by one
  byte after FILM 20's name, CURVES.BIN of v0.30.3, NAMES.BIN off the card):** the camera took the set ("from the card
  (films the camera never had)", CURVES "taken", matches 20). FILM 1 Portra 400 with grain changed, A, f/4, ISO 200,
  1/1.3 s, C-AF, face / eye [6]: drive 11 (Sequential + anti-shock) 6 single presses and a 9-shot burst, then drive 0:
  16 photos PB173119..134, 16 counted, all saved. Not reproduced. Code 32 (plain Sequential) at a slow shutter is
  still not tried.
- **Side finding (analysis, to look at):** right after taking the new set the log lists films with changes 1, 2, 3, 4,
  5, 7, 8, 9, 10, 12..19 (all but 6, 11, 20). Before the swap the owner's set had changes on 1, 6, 11 only (FILM 20 is
  Natura 1600 in both sets). USING.md says a film changed by a new set starts again as built and the others keep
  their changes, so a fresh set should show no '*' (except FILM 1's grain): this looks inverted (films that had changes
  reset, the others keep the old film's values). Not checked in om-emu yet.
  **Next power-on (owner, 2026-11-17): "they look normal to me"; the log lists films with changes: none.** So the
  list was only in the log of the power-on that took the set (stale comparison in that power-on: guess); not a fault
  the owner can see.
- Correction: the EXIF "Anti-shock" tag is not the menu's anti-shock mode (owner: "I am not on antishock mode"; drive 0
  is the owner's plain Single and its photos carry the tag too). Likely the electronic first curtain. So drive 11 is
  the owner's usual Sequential and 32 the Sequential whose photos lack the tag (guess: Sequential H, mechanical shutter).
- **Owner's camera, "Sequential H" try (2026-11-17, test 5, FILM 1 Portra 400 grain changed, f/4, ISO 200, C-AF):** the
  modes picked were the silent SH2 (30 shots at 1/160, the camera's fastest) and SH1 (12 at 1/15): 42 photos
  PB173135..176, no gap in the numbers. The log is from a later power-on (no photos). Not reproduced. Tag pattern: on
  2026-11-16 the owner's Single / Sequential were codes 30 / 32 (no "Anti-shock" tag); today 0 / 11 (tagged), so a
  camera setting between the two days changes the code; the reporter's 32 is the untagged Sequential.
- Reporter on Discord (via the owner, 2026-11-17): "Sequential burst and aperture priority". The first #50 question
  comment was deleted by the owner; the posted one (owner's OK) asks: Single, S-AF in place of C-AF, face / eye
  detection off, each with Grain Low, and a new CADLOG.TXT. Waiting.
