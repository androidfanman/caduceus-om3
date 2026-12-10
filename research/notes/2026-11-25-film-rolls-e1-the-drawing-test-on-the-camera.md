---
date: 2026-11-25
status: camera-tested
areas: [film-rolls]
seq: 245
---

## Film Rolls E1: the drawing test on the camera, then command 13 (2026-11-25; camera, then emulator only)
- **Camera (test 7's card + DRAW.TXT, fr6 firmware): nothing drawn** (owner: "I didnt see anything"). The log:
  "Film Roll renderers (commands 3, 4, 12, 13): 0 0 0 3; ... with a roll, command 4 0, draw on 1, drawings 0". DRAW.TXT
  was read (draw on 1) and the roll's drawing loaded (3572 B), but command 4 (0x610507ba, where stage 2 draws) never
  ran; command 13 (0x61050b52) ran 3 times, with Picture Mode opened twice (events #33, #43). No freeze, no garbling.
  Reading: the Picture Mode colour wheel is drawn by command 13 (it draws on open, not per dial step: 3 runs);
  whether Color Creator (CRT) was opened is not known from the log.
- **Command 13 (0x61050b52..0x61050bc2):** vgSetfv(CLEAR_COLOR), vgClear(0, 0, cc_w, cc_h), MATRIX_MODE; then by the
  order's byte +13: 1 -> 0x61050bc3 (`[d2,d3,a2,a3],16`), 2 -> 0x61051129 (`..,156`); 0x61051970 (notes the kind in
  0x62f49170 if <= 5); the swap 0x610502fc; `ret [a2,a3],28` (its caller 0x6104fe2f: `call ..,[a2,a3],28`).
- **Built (fr18, card file only; E1479999.BIN and GUIDES.BIN unchanged):** fb_tr13 counts the kind (fb_k1 / fb_k2;
  the log's "; command 13 kinds a b" at the end of the renderers line) and, with a roll and DRAW.TXT, draws as fb_tcc
  (fb_draw, which ends with the swap) and returns `ret [a2,a3],28`. 20 Film Rolls tests pass. NEEDS CAMERA TEST
  (test-builds 2026-11-25 card 8, private).
- **Camera (test 8, card file fr18 + DRAW.TXT): FAIL.** Owner: no roll in the colour wheel, none in Color Creator ("no
  and no"), and **the camera restarted while scrolling through the colour profiles** (Picture Mode); after the restart
  the Film Roll row was missing (by design until the first half-press: the row is in Picture Mode only while the card
  file is loaded). The log was written after the restart (renderers 0 0 0 0, kinds 0 0): the moment itself is not in
  it. Reading (analysis): command 13 ran our fb_draw for the first time on a camera (command 4 never ran, so fb_draw
  had never run before), in the screen where the restart came; fb_artp also points at the cached heap address that
  CPU 1 reads, and a quick change of film can reload a buffer CPU 1 may still be drawing from. om-emu (scroll1: a
  roll in, 14 profiles right and back, ROLLART / SCREENS / WINDOW on the card): no fault, the windows and drawings
  reloaded (the GUI side is fine there; CPU 1's drawing is not run). DRAW.TXT taken off the card (without it fb_draw
  never runs: the card is test 7's behaviour, which passed).
- **ISO in the super control panel (owner, test 8): "it does lock the iso at 400 but in the super control panel it
  displays auto 1792".** om-emu shows it too: after rl_arms' manager write (setting 6 = 1792) the panel's ISO cell is
  empty (before: "ISO Auto 200"); a manual pick in the panel (Auto -> 800) makes no manager call for 6 (only 261 /
  293 / 820) and shows normally. So the panel reads a second value the camera's own ISO pick sets and the manager
  write of 6 leaves at Auto. Not found yet; photos are taken at the roll's ISO (the log's exposure line).
- **fr19 (2026-11-25, owner: "Keep trying drawing"; card file only, emulator: 20 Film Rolls tests pass):** the pages
  CPU 1 draws are malloc'ed then used only through their uncached view (fb_unc: + 0x40000000 below 0xa0000000, as
  fw_load's pictures, which show on the camera); fb_draw sets fb_dbz while it draws and fb_art does nothing while it
  is set (counted: "loads put off"); fb_draw checks the page (at most 4 records, offsets inside SC_PAGE, 1..16 groups,
  at most 4096 segments, data offsets inside the page); DRAW.TXT "R" clears the whole surface amber and draws nothing
  else (does a drawing in that renderer show at all?); after drawing, vgGetError (0x617b4141, `[d2],8`; 0x1007 = no
  context) and the context (0x617b410c) go in the log. Test 9 (private test-builds).
- **Camera (test 9, fr19 + DRAW.TXT "R"): nothing drawn, both rings normal, no restart.** The log (truncated at
  9216 B: events #12..#28): the roll was taken out between Playback (#17, ISO 400) and #18 (ISO Auto), before the
  colour wheel (#21..#22); command 13 ran once (kind 1) without a roll, so nothing drew ("drawn 0", context 0). In
  Color Creator (#12..#14, picture 898, the roll still in) none of the four renderers ran (command 4: 0). So the four
  hooked renderers run rarely or never for these screens.
- **fr21 (test 10):** DRAW.TXT "R" draws with or without a roll; fb_tdsp hooks C3D_MAIN's dispatcher at 0x6104fb05
  (stock a0 01 c8 28 a0: `cmp 1,d0; beq 0x6104fb2f; cmp 2,d0`; a 5-byte jump in its 16-byte line; the chain 1 / 2 / 3
  / 4 / 12 / 13 / else replayed with targets from editor.ld dsp_c*), counts each job by code (0..15, others) and keeps
  the last 16 {code, the data's bytes +0 and +13 (RAM pointers only), GUI state (uncached)}. The log's line "Film Roll
  drawing jobs". om-emu runs no C3D jobs (hook 1, jobs 0). 20 Film Rolls tests pass.
- **Camera (test 10, fr21 + DRAW.TXT "R"): DRAWING SHOWS.** Owner: "on the crt mode the dial was an amber square. on
  the color mode, the whole screen was amber". The log's jobs (oldest first, code.+0.+13@GUI): 1.11.3, 13.5.1, 2.0.0,
  1.11.3, 2.0.0, 1.2.1, 4.0.5, 2.0.0, all @6148 (0x1804: Picture Mode). So: job 1 starts a view (its data's first
  byte the kind: 11 = the Picture Mode colour wheel, 2 = Color Creator's ring in Picture Mode on CRT), job 13 draws the
  wheel once (its renderer's kind byte +13 = 1: 0x61050bc3), the surface the whole screen; job 4 draws Color
  Creator's ring (the ring's square); job 2 ends the view. Context 1661179484 (0x6303ad5c), VG error 0. Jobs seen: 8
  (by code: 1 x 3, 2 x 3, 4 x 1, 13 x 1).
- **Test 8's restart, found (analysis):** fb_one was `call fb_one,[d2,d3,a2,a3],48` with locals (32) / (36) = the
  slots of the saved a3 / a2 (frame rule: locals 4..N-17), so fb_draw came back from its first shape with a2 / a3 the
  paint and path handles and walked them as records. The amber test (no shapes) did not reach it. fb_one now 56. A
  scan of frblock.s / frcard.s for the frame rule: also rl_lk (fc_lk's frame 32, its (16) local = a saved register's
  slot, d1 the value; harmless today: sx_set goes on into the manager, whose first instructions write d2, d3, a2 and
  a3; camera-tested; frame fixed in the flashed fc_lk, so left as is); rl_key reads its caller's frame on purpose.
- **fr22 (test 11):** fb_one 56; fb_draw puts the 256 x 256 drawing in the surface's middle (vgTranslate 0x617b4211
  `[d2,d3],12`, floats by fb_i2f) except for "R", and notes cc_w / cc_h each time (the log's "surface"). DRAW.TXT
  "draw". 20 Film Rolls tests pass.
- **Camera (test 11, first try): standard colour wheel.** The log: no roll was loaded (roll 0, length picks 0), so
  fb_art had no page and job 13 (run twice, 13.5.1) drew the stock wheel. Not a result for the drawing; the steps
  now say how to reach the Film Roll row (OK, OK, Up once: the last row; om-emu screenshot) and the test is repeated
  with the same card files.
- **Camera (test 11, second try, fr22 + DRAW.TXT "draw", a 24 roll loaded): PASS, the roll is drawn.** Owner: "both
  crt and the color wheel now show the drawn film canister!" No restart. The first smooth, full-colour drawing of our
  own on the OM-3: the loaded film's roll from ROLLART.BIN in the colour wheel's place (job 13, the whole screen's
  surface, centred) and in Color Creator's ring (job 4, the ring's square), card file only. The log on the card is
  from a later power-on (jobs 0), so the surface sizes were not kept.
- **Next (not built):** the drawing in its own places: Picture Mode's Film Roll row (the camera starts a view, job 1
  kind 11 + job 13, only for the wheel row: find the GUI side's post and make it for our row), then the slip and the
  rewind panel (SCREENS.BIN, already loaded by fb_art) where they belong.
