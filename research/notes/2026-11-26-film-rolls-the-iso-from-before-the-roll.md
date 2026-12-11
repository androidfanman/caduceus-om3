---
date: 2026-11-26
status: camera-tested
areas: [film-rolls]
seq: 254
---

## Film Rolls: the ISO from before the roll comes back (2026-11-26; camera-tested, test 39 PASS)
- **Test 38 (camera, fr9 flashed):** the log says `v0.41-fr9`, card files match, roll 020 (FILM 2, ISO 800, 24 shot)
  stopped at its end (shutter refused 1), wound back and out (rolls out 1), no restart. Owner: "when we pick a film roll
  with a set ISO, when the roll finishes it stays on that ISO ... it should go back to the previous iso (in this example
  auto iso)". The log agrees: ISO 800 at events #40..#54 after the roll, Auto only from #55 (set by hand).
- **Change (card file only, FILMROLL.BIN; E1479999.BIN and GUIDES.BIN stay fr9's byte for byte, the tag too):**
  rl_arms, at the half-press that sets a roll's ISO, keeps the ISO before it once (setting 6 + 1 at record +24, 1701 at
  +26: RL_I6 / RL_I17); rl_ibk (rl_hp, after rl_irv) puts both back through the manager, each only when it differs, at
  the shutter event with no roll (rewound and out, or the length back to None), in a photo mode, and forgets it. A roll
  loaded straight after another keeps the first one's (the ISO from before the rolls comes back), as Image Review's
  RL_IR. The record is version 3, 28 B; rl_rd still reads version 2 (24 B, the new fields 0), so a roll already on a
  card is kept. Log: "ISO from before the roll back N" in the "Film Roll this power-on" line.
- **om-emu:** setting 1701 (the ISO as picked) read at 0x636fda50 (this section's 2026-11-25 notes): 0x0700 (400) with
  the roll, 0x0000 (Auto) after; "Now: .. ISO Auto". Test `film-roll-iso-from-before-the-roll-comes-back`: pass on the
  new build (s31), `caught` on fr9's (s29: 1701 still 0x0700 after the roll); `film-roll-iso-back-after-no-roll` (the
  length set back to No roll before the first photo): pass on s31, `caught` on s29. Two clean builds match: FILMROLL.BIN
  `b4bf2d78…b6a6` (13884 B).
- Suite on s31: 198 of 200 pass (the 2 FAILs fr9's static checks, the firmware unchanged); the second test, added
  during the run, passes on its own.
- Camera-only: the camera's own ISO display after the put-back (the panel, the shooting screen).
- **Camera (test 39, card file `b4bf2d78…` on fr9), the log:** no restart, "nothing unusual"; rolls 021..023 (the
  count went on from the version 2 record); "ISO from before the roll back 2"; roll 023 at ISO 800, then ISO 2000 once
  it was out (#55..#58). ROLL.BIN now version 3, no roll and no ISO waiting. **Camera: PASS.** Owner ("Yes, all good"): the ISO came back
  each time, in the control panel too.
