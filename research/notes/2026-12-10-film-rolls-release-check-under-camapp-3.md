---
date: 2026-12-10
status: emulator
areas: [film-rolls]
branch: feature/om-emu-bump
---

## Film Rolls: under om-emu's camapp 3 a still's half-press reaches the end-of-roll check (emulator only)
- **What changed:** om-emu 88e6502 runs E147 under control camapp 3 by default, with more of the camera application
  native. Film Rolls' end-of-roll refusal (`rl_rel`, `firmware/src/frblock.s`) hooks ctrlRelease's call to
  isCtrlReleaseEnable at 0x60b0cdad. It refuses (`rl_nrf`, the debug log's "shutter refused at the end") a call with a
  nonzero key_1st (d2) while a roll is full. Under camapp 1 only a still's full press reached that call.
- **Seen (om-emu WATCH at ctrlRelease's entry 0x60b0cd38 and at `fc_rel`, 2026-12-11):**
  - Under camapp 3 a still's half-press (`s1`) makes the same two calls as a full press (`s2`): releaseGo (d0) 1 with
    key_1st / key_2nd 0 / 0, then releaseGo 0 with 2 / 3. So a half-press on a full roll is refused.
  - The extra refusal in boots 2 and 3 of `film-roll-shutter-stops-at-the-end-until-the-rewind` is each boot's
    half-press while the roll is full. An earlier reading of this note blamed the OK press and the movie switch: wrong.
  - With the switch on movie, every call has key_1st 0: a movie press is never refused. Test
    `film-roll-movie-presses-never-refused-at-the-end` checks it: the presses reach `fc_rel`, and none is refused.
  - The power-off also calls ctrlRelease (releaseGo 1, key_1st 0). A build without the key_1st gate refuses it, and the
    stock firmware's power-off never finishes (om-emu S-SHUTDOWN error). The gate is what lets the camera switch off
    with a full roll.
- **Camera:** the camera logs of 2026-11-25 (test 20: refused 1; test 35: refused 2) fit a refusal at the half-press.
  Movie recording with a full roll is not yet camera-tested.
