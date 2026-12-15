---
date: 2026-12-15
status: analysis
areas: [films, looklab]
branch: feature/even-hue-steps
issues: [172]
---

## #172: the films' Hue numbers converted for the even hue steps (LookLab test, not live)
- Owner, 2026-12-15: "Yes, convert all", after a side by side of Kodachrome 64 (today's firmware / even steps, same
  numbers / even steps, converted) rendered with the camera-measured preview (`research/hue-steps/side_by_side.ts`).
- `webapp/scripts/films.py` converts each film's hue at output (as `preview.ts` `hueToEven`: round(|v| x the flat
  firmware's turn / 6), at least 1, within -5..5) and keeps the flat-firmware numbers as `hue_flat` in
  `om3films.json`; GRADED / OWNER stay as made. 8 of 212 settings change: Portra 400 Orange / Blue -2 -> -3, Gold 200
  Magenta +3 -> +4, Kodachrome 64 Orange -4 -> -5, Superia 1600 Orange -4 -> -5, Aerochrome Magenta -4 -> -5, Blue and
  Yellow-green +4 -> +5. Four settings already at +-5 lose some turn (the new range is +-30): CineStill 800T Magenta -5
  (38 -> 30 degrees), Velvia 50 Yellow-green -5 (35 -> 30), Aerochrome Orange +5 (44 -> 30) and Orange-red +5 (39 -> 30).
- LookLab's Export > Firmware has "v0.42 or later (even hue steps)" (Fw 44, the default; owner: "yes, add it"); the
  old top choice is now "v0.41 - v0.41.1". The choice sets the preview's hue steps and which numbers a film gets when
  added or Reset (`hue_flat` before v0.42). Looks already in a list keep their numbers. Still to do: the release's
  FILMS.BIN from these numbers; LookLab not checked in a browser yet (vitest only).
