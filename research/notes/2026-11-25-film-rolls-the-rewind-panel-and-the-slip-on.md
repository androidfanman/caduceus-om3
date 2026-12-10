---
date: 2026-11-25
status: emulator
areas: [film-rolls, menus]
seq: 248
---

## Film Rolls: the rewind panel and the slip on the Film Roll row (2026-11-25; emulator, camera test pending)
Owner: "Yes, start them" (the end-of-roll slip and the rewind screen).
- **fr28 (card file only):** fb_art chooses the approved screens (SCREENS.BIN) without DRAW.TXT: rewinding (RL_P
  1..11) -> the rewind panel, the roll's end (fc_lock 2) -> the slip; Not developed stays DRAW.TXT "N". The Film Roll
  row draws whatever fb_art published (fb_tr13), so both show there; nowhere else draws them. Test
  film-roll-screens-from-the-card: without DRAW.TXT a full roll -> the slip (1000), a roll with frames left -> its roll
  (60). 21 Film Rolls tests pass. FILMROLL.BIN 16,100 B. Test 15 (private test-builds).
- **Still to do:** the slip on the shooting screen (the mock-up's place): the shooting screen has no drawing view of
  its own (Picture Mode starts one); options: the film window's place showing an end-of-roll picture (OSD, as C4), or
  starting a view there (research).
- **Camera (test 15, fr28): no rewind panel** (owner: "no rewind panel displayed"). Not a fault: since the owner's
  rewind pick (2026-11-24, above: "picking another value takes the roll out", the 12-step rewind gone, RL_NV unused) a
  rewind is instant, so RL_P is never 1..11 and fb_art never chooses the panel. The test steps assumed the old steps
  (my mistake). The log: two rolls rewound from the row (Roll 003, 4 shot; Roll 004, 3 shot), drawings 12 on command 13,
  surface 928 x 600 (the Picture Mode view), no restart. The slip (the roll's end) was not reached.
- **Showing the rewind panel needs a choice (the owner's):** a short rewind after picking None (the panel counting the
  frames back for a few seconds, as the mock-up's "A few seconds, then your photos open up": the drawing side would have
  to redraw without a GUI event, not done yet), or a crank (each Right a step, the panel per step: redraws work today),
  or keep it instant.
- **The crank (owner: "Crank, 3 clicks"; fr32, card file only):** a refused value on the row still moves the
  camera's cursor (om-emu, fc_row: one Left gave value 0, the next 3: the strip wraps), so the crank is the row's values
  themselves: with frames shot the strip reads Out / 2/3 / 1/3 / the roll's length (rl_str), fc_rval = 3 - RL_P / 4
  (rl_sync); rl_row: one step either way (a jump, the wrap from the roll to Out, refused), 2 / 1 -> RL_P 4 / 8 (the
  rewind panel; the drawing waits for fb_art as for a length), 0 -> rl_clr and the row None (the cursor on None too:
  the crank runs leftward so Out is the strip's first value; a rightward first try left the cursor on "72"). rl_hp
  ends an unfinished crank (RL_P 0) at a shutter event. Titles "Rewinding: 2 to go" / "1 to go" / "Rewind: the roll
  comes out". The old "Rewind and load N exp" (a length straight from a shot roll) is gone. Test
  film-roll-rewind-crank-3-clicks (3 boots); REWIND in the tests is three Lefts; film-roll-screens-from-the-card checks
  the panel's choice in memory (fb_akey 1284) as a shutter event ends a crank; tools/test adds `NAME_m` symbols
  (expect:mem's form for the card file's fields). The test-only C3D dispatcher hook (fb_tdsp, test 10) removed:
  FILMROLL.BIN 15,352 B. 22 Film Rolls tests pass. Camera test 16 pending.
- **Camera (test 16, fr32): "it looks good"** (the Out / 2/3 / 1/3 strip). Owner then: "make it based on the photos you
  took (24 times for 24 shots, etc.). And then just also display the rewind image". The log (Rolls 005 / 006 rewound,
  3 drawings) does not tell whether the panel showed.
- **fr35 (test 17): the crank one click a frame.** A strip of a roll's length is not possible (13 string ids per
  group, flashed), so with frames shot the row is two cells "Wind" (fc_rcnt 2) and every change is a click: RL_P
  counts the frames wound back (rl_row; the value (shot - wound) & 1 so the last click lands on 0 = None), the last
  one -> rl_clr. rl_ld accepts RL_P up to 72; rl_hp ends any crank. Strings: the title "Rewinding: N to go", the left
  cell N, the strip "Wind" ("Rewind" was clipped to "Rewinc" in om-emu). fb_art's panel: the number shot - wound,
  the bar SC_BAR + 12 x wound / shot. Tests: REWIND(shot) clicks; film-roll-rewind-crank-3-clicks (one a frame,
  either way; a half-press ends it). A first build had a comment left open over three instructions (the crank read no
  counts); static:comment-swallow does not scan frblock.s (a scan of my own after the fix: none left). FILMROLL.BIN
  15,288 B. 22 Film Rolls tests pass. Camera test 17 pending.
- **Camera (test 17, fr35):** the crank works (Rolls 007 / 008: 5 and 16 shot; the log: 34 drawings, 24 rewind panels
  loaded). Owner: "the wind wind looks silly. perhaps we can hide that durning the winding?"; "when it is finished
  winding. it only displays none and 24. no 36 or 72" (the strip's count of 2 is kept until the row is entered again).
- **fr37 (test 18):** the count stays 4. With frames shot every change winds a frame (RL_P), the value is the cursor's
  (rl_cur, rl_sync), the cells blank while winding (rl_str), the title / left cell the frames to go. The last frame
  leaves the roll rewound (RL_P = shot): the cells None / 24 / 36 / 72, the title "Rewound: pick a roll or None", the
  left cell 0; the next change -> rl_clr and that value loaded (path 3); a shutter event takes a rewound roll out
  (rl_hp), an unfinished crank ends (RL_P 0). Test film-roll-rewind-crank-3-clicks: 5 clicks -> rewound, the roll still
  in; a pick (72) -> rolls out 1 and a new 72 roll. 22 Film Rolls tests pass. FILMROLL.BIN 15,428 B.
- **Camera (test 18, fr37):** the crank and rewound state work (Roll 009, 7 shot). Owner: "it is loading none, 24, 36, 72
  first then the winding start. If you are in a roll it shouldnt display that at all"; "it still displays the grey bar
  at the bottom but it is black. I want that invisible, and maybe text above the bar saying something like scroll to
  rewind film"; then "can you just change the grey to transparent instead?". Card back on v0.41-beta at the owner's word.
- **fr43 (test 19, card file only):** a shot roll not wound yet: the cells blank too and the row's title (ST_RLT)
  "Scroll to rewind film" (the roll's own title removed). The bar: the Film Roll row's pictures (om-emu, ic_get's ids on
  arriving: 665, 10321, 10941 x 3, 10942, 10953, 10957, 12736, 13393, 14563; a click: 10939 / 10944 x 3, 10953, 10957,
  14563; the picture table *(0x60379740) + 4 id dumped and decoded): 10957 = the bottom bar, 900 x 90, one colour (52);
  10939 / 10941 = a strip cell's highlight, 116 x 90 (colours 37 / 68 and 71); 10942 / 10944 the left column's (110 x
  74, left alone); 10953 the left column, 110 x 510. fb_tic answers 10957 / 10939 / 10941 with a clear 16 x 1 picture
  (fb_clr_s, a slot word -> fb_clr_d {14, 16, 1, 8, 0, 0; size 12, the stream uncached (fb_init)}) when GUI 6148
  (Picture Mode), hb_item 5374 and 0 < shot, wound < shot. (First tries: answering the descriptor itself instead of a
  slot word, and size / stream swapped: both faulted in om-emu.) Fewer strip counts (0 / 1) were tried: 0 draws a row
  of stale cells, 1 one box: not used. The log's "bar hidden N"; test film-roll-crank-hides-the-bar. Left / Right and
  the dials reach the camera's key handler 0x610beb04 in Picture Mode (om-emu), noted for later. 23 Film Rolls tests
  pass. FILMROLL.BIN 15,484 B.
- **Camera (test 19, fr43): "that looks good"** (the bar invisible during the crank, "Scroll to rewind film", the
  lengths back after "Rewound"). The card had been formatted in the camera before the test (empty apart from ALBM), so
  the whole set went back on it. The log: Roll 001 (24 exp, 3 shot) rewound and a 72 roll picked from the row (Roll
  002), 30 shot, wound back frame by frame and taken out (ROLLS.TXT; ROLL.BIN now holds no roll); bar hidden 30, row
  marks 18, drawings 15 on command 13, waits given up 0, ISO put back 1 (1701: 1), no restart. Open: the VG error after
  a drawing is 0x1001 (VG_BAD_HANDLE_ERROR; 12 of 15 drawings, test 18 15 of 15, test 17 25 but the last 0). Nothing
  wrong shows on the screen. vgGetError may report an error the camera's own drawing left; not traced.
