---
date: 2026-11-24
status: camera-tested
areas: [films, film-rolls]
seq: 244
---

## Film Rolls: photo numbers in the roll log, the film window (2026-11-24/25; camera-tested 2026-11-25)
Owner (2026-11-24): "Do the photo numbers then the film window overnight". Card file only: E1479999.BIN is still
fr6's 94730fcb….
- **The camera's file counter (analysis):** its own debug print at 0x608d7170.. names them: PRM_DCFNUM_FOLDER =
  setting 41282, PRM_DCFNUM_FILE = setting 41298, read through the getter 0x60063380 (`d0` id, `d1` 0, `a0` 0; our
  nf_get). om-emu: 41298 reads 1, 41282 reads 100 on a new camera, with or without a photo on its card (om-emu does
  not count the card's files): read as "the next photo's number" (FC_OFF 0). **To check on a camera** against the
  file names (PBddNNNN.JPG = NNNN): if off by one, FC_OFF in frblock.s.
- **Built:** rl_fcr (from rl_hp, every shutter event with Film Rolls on) reads both into rl_fcn / rl_fdn. Not in the
  capture: ex_hook's call (`call fc_shot,[],0`) leaves rl_shot no stack of its own, and a call there would overwrite
  its own return address. rl_shot keeps rl_fcn as the roll's first photo's in the record (+22 RL_F1, u16, in the CRC;
  0 = not known: an older record). rl_clr copies it and the folder into rl_ls (now 12 B); rl_log adds ", photos 5178
  to 5201, folder 100" (first = F1 + FC_OFF, last = first + shot - 1: no gaps during a roll, RAW + JPEG share a
  number). The line buffer is 96 B now (the longest line 81). The debug log's NOW line: ", file counter N (before
  the roll's first photo F), folder D".
- **The film window (C4):** with a roll in, the shooting screen's picture-mode name (15706..15713) is the roll's box
  end ("Portra 400" / "36 exp", 96 x 44, OSD label style, firmware/mkwindow.py -> OM3MOD/FILMROLL/WINDOW.BIN, 72
  type-11 pictures, entries as ROLLART.BIN; names that carry their speed once: "E100", "C200", "Pro 400H"). fw_load
  (in fb_art, under its busy guard: rl_hp and rl_idle) reads the entry into the buffer not shown, fills its format-14
  descriptor (payload uncached) and publishes it (fw_slot). fb_tic: a hook the card file puts in at our ic_get
  (0x60f4b434, `mov d0,d1; exthu d1; cmp 0,d1; bne`, 5 B in the line ..30-3f): ids 15706..15713 with a roll in and not
  in Playback (GUI classes 5..7: its labels name a photo's own film) -> fw_slot; MDR untouched (ic_get returns with
  retf). om-emu screenshot: "COLOR 1 / 36 exp" in the name's place, the shots-left 31 above. Design approved by
  the owner (2026-11-25: "Window design looks good"); camera test pending. Test film-roll-film-window.
- **Camera (2026-11-25, test 7, fr6 firmware + fr7 card files): PASS** (owner: "everything worked"). A 24 roll
  loaded, shot to the end, Playback did nothing during it, OK rewound it, Playback normal after. ROLLS.TXT: "Roll 001,
  FILM 1, ISO 400, 24 exp, 24 shot, photos 5145 to 5168, folder 100", the same numbers as the roll's files: FC_OFF 0
  is right (the counter holds the next photo's number; the log's NOW line read 5169 after the roll). The log: film
  window hook 1, loaded once, given 19 times; no freeze or restart. The renderer counters (commands 3, 4, 12, 13)
  read 0 0 0 0: Color Creator and the wheel were not opened, so the drawing (E1 / E2) is still untested on a camera.
