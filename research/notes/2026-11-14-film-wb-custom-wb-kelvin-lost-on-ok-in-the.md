---
date: 2026-11-14
status: camera-tested
areas: [films, tone-colour, bugs]
seq: 76
---

## Film WB: Custom WB Kelvin lost on OK in the WB screen (2026-11-14, camera-tested)

Branch `feature/film-cwb-kelvin` (buburun), from v0.29.3.

- **Camera (v0.29.1, reproduced since in om-emu on v0.29.3):** pick a film whose WB is Custom WB (here 3800 K): the
  shooting screen shows CWB 3800 K. Open the WB screen (Super Control Panel › WB) and press OK on "CWB*": the Kelvin
  jumps to an old value (2700 K on the camera where it was found), and the film gets a '*' (fw_keep stores the
  camera's WB into it) and keeps the wrong Kelvin until reset (OK held).
- **Cause:** fw_apply writes 107 MODE_CUSTOM_WB_KELVIN_1 and 1578 MODE_WB_STILL. The stills Custom WB keeps its own
  Kelvin, **1632 MODE_CUSTOM_WB_KELVIN_1_STILL** (1633 for movies), and OK on CWB in the WB screen loads it into 107.
  Its own shifts are 1592 MODE_WB_REV_CUSTOM_STILL (A-B) and 1605 MODE_WB_REV_G_CUSTOM_STILL (G-M); a film's own
  shift (slot +25..+27) adds to them. Names from the settings name table (decoded block 02, 52-byte names from
  0x28803f0, id = index).
- om-emu, v0.29.3, a film at 3800 K picked: 107 3800, 1632 5400; WB screen, CWB, OK: 107 5400. A card that also
  carries an old BUNDLES.BIN hides it in the emulator (a later write through the camera's own handle sets 1632 too),
  so test with a card holding only LOOKS.BIN.
- **Fix:** fw_apply writes 1632 with the film's Kelvin, then 107 (the mode's local holds K for the two calls; the
  mode is CWB there). om-emu: 107 / 1632 3800 / 3800 after the pick and after CWB, OK; a film at 6000 K, then the
  3800 K film: both follow; a film without its own WB: Auto.
- **Camera:** v0.29.1 + this change (2026-11-14): CWB, OK keeps 3800 K, no '*'; away and back keeps it; a film
  without its own WB goes back to Auto. v0.29.3 + PR #46 + this change (2026-11-15): CWB, OK keeps 3800 K.
- **RAW editing:** a photo taken after the jump, and its RAW, carry the old Kelvin (the om3.1 code records it too),
  so RAW Data Edit with the film's own Kelvin (Custom2 CWB, Picture Mode = the film's COLOR) does not match the
  in-camera JPEG. RAW Data Edit itself develops the film loaded on that COLOR (colour, tone, split toning, Halation,
  grain and the film's WB shift; camera, 2026-11-14); its WB mode, Kelvin, Noise Filter and exposure come from Custom2.

### v0.29.4: PRs #45, #46 and #48 (2026-11-15; camera-tested)
- #45 and #46 merged into main as their authors wrote them (#46 updated by crombach after cad's r1..r4 review builds;
  the review's own changes were not taken, owner). #48 merged on top in a local test branch: conflicts only in
  ROADMAP.md and this file (both entries kept); the firmware merged cleanly. Test build t1 (VERSION "v0.29.4-dev (main
  + PR 48, t1)"): E1479999.BIN 3825f078….
- **Camera (owner, 2026-11-15, t1): all good** (#48's CWB, #46's stars, saving, display); debug log: build t1, every
  file loaded and matching, films block valid, no errors.
- **Released as v0.29.4** (owner): VERSION "v0.29.4 (PRs 45 46 48, tested)" (same length as t1's; byte diff: only the
  name, the code-block tag, the built-in GUIDES CRC). `releases/v0.29.4`: patch.json (175 runs, 327,352 bytes), extras
  as v0.29.3. `patch.py` makes 757e2d39….
