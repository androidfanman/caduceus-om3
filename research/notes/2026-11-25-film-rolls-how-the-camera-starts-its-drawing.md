---
date: 2026-11-25
status: emulator
areas: [film-rolls]
seq: 246
---

## Film Rolls: how the camera starts its drawing view (2026-11-25; static analysis + om-emu; for the Film Roll row)
Owner: "Yes, the Film Roll row" (the canister on that row).
- **The interface (CPU 1, task reading queue (0x600432a6), switch at 0x61051c40 on its request (60,sp)):** 0 START: the
  view kind byte (a2)+0: 0 -> C3D kind 1 256 x 256, 1 -> kind 2 320 x 320 (Color Creator's ring), 9 -> kind 10 800 x
  600, 10 -> kind 11 928 x 600 (the Picture Mode wheel) through 0x6105216e (d0 kind, d1 x, a0 y, a1 w, (4,sp) h;
  DISP_SET_LAYER_CUSTOM), then job 1 to C3D_MAIN through 0x61052108 (d0 the job code, a0 its data; a 16 B message
  {0, 0, code, data} at 0xa320e7d4 sent with 0x6004d171 to queue (0x60043532), C3D_MAIN's). 1 UPDATE 0x61051d55, 2 END
  0x61051eb5. C3D_MAIN sends a reply only when the message's +0 word (a queue id) is not 0 (0x6104fe52).
- **The GUI side's requests (CPU 0):** START 0x60432ecb `[d2,d3,a2,a3],116` (from 0x60b1c91e), UPDATE 0x604331b9 (160,
  from 0x60b1d5a1 in 0x60b1ced8's request builder, itself from 0x60b1bdd6), END 0x6043376c (88, from 0x60b1ce30); each
  sends to (0x600432a6) through 0x60416fac. 0x6104e6c4 / 0x6104e738 / 0x6104e8d5 are c3d_debug.c's shell commands.
- **om-emu (Picture Mode, the interface itself does not run there):** START at the OK that opens Picture Mode (d0 13,
  d1 1), UPDATE on reaching the row above the wheel and the wheel row (and back up to it), not on the rows below; END
  at MENU. With test 10's jobs: START -> job 1 kind 11 (the 928 x 600 surface), the wheel row's UPDATE -> job 13, END
  -> job 2. So the view (and its surface) lives while Picture Mode is open.
- **Open question (camera):** is that surface still shown on the other rows (the Film Roll row)? If so, our code can
  post job 13 itself ({0, 0, 13, data}, no reply asked) when the Film Roll row is reached or changed, and fb_tr13 draws
  the roll then; if the GUI hides it off the wheel row, the row needs the GUI's own request (0x60b1ced8's path).
- **Owner's camera check (test 11's card): the canister "stays on the row below (split tone) but not on the color
  curves row or the film shot selection row".** So Picture Mode hides the view off the wheel rows.
- **What decides it (om-emu):** 0x60b1ced8 (the GUI's C3D request builder) runs on every row change with d0 0 (ask for
  the view: UPDATE -> job 13) on the wheel and Split toning rows, 1 (hide) elsewhere. Giving the Film Roll row the
  wheel's target in one switch at a time (pokes at the RL_IT slot, key 5368): only 0x615510cc (the column update)
  turns it to 0. The wheel's case there (0x611d1308) starts by marking the screen: + 16 + 277 = 1 (byte), + 268 = 1
  (word). The choice rows' case 0x611d04af (`mov a3,a0; mov a0,a1; call 0x611d0c7f,[d2,d3,a2,a3],88; bra
  0x611d04ec`); at it d0 = d1 = the switch's key (item - 6: 5368 on the Film Roll row); hb_item is set only after the
  update (a first try keyed on it lagged one row).
- **fr25 (test 12, card file only):** fb_tcs, a hook at 0x611d04b1 (the case's call, cd ce 07 f0 58; installed at the
  card file's load, the first half-press): the call, then on key 5368 the wheel's two marks. om-emu: d0 0 on arriving
  at the Film Roll row and on each value change, 1 on the rows between, 0 on the wheel; "marked 3". fb_tr13 draws on
  the Film Roll row (hb_item, uncached) without DRAW.TXT: the page fb_art published (the roll at its length; None:
  cleared). A value set on the row (rl_row) counts fb_req; fb_art notes the request it serves (fb_reqc -> fb_done at
  its end); fb_tr13 waits on CPU 1 for fb_done = fb_req (at most 3,000,000 polls, ~0.5 s; "waits given up" in the log),
  since fb_art loads the new length's page only at CADLOG's next poll (100 ms) after the job was sent. No message is
  posted across the CPUs. 20 Film Rolls tests pass; FILMROLL.BIN 15,948 B (cap 16,448).
- **Camera (test 12, fr25): the canister shows on the Film Roll row** (owner photo, private: Portra 400, "24 exp", in
  the middle over the live view), **but "the buttons and text overlap weird"**: the wheel's dial label ("Tint") and its
  guide picture ("Selecti..." clipped under the title) over the row's own lines. The log on the card is a later
  power-on's.
- **The two marks apart (om-emu, variant builds v277 / v268, 0x60b1ced8's d0 and screenshots):** + 277 alone -> d0 1
  (no view) and the wheel's layout on the Film Roll row ("⌄ Vivid" and the guide's "Color Sel[INFO]" in om-emu); + 268
  alone -> d0 0 (the view asked for) and no wheel layout, but om-emu then never redraws the row (it keeps showing the
  previous page; keys and MENU still work). Guess: with the view on and the wheel's layout off, the GUI's redraw waits
  for the drawing side's answer, which om-emu does not give. Camera-only.
- **fr26 (test 13):** fb_tcs sets + 268 only (= the v268 variant, FILMROLL.BIN byte for byte). 20 Film Rolls tests pass.
- **Camera (test 13, fr26): PASS.** Owner: "yes it does and that looks wonderful": on the Film Roll row the canister
  shows with the row's own text clean, and it follows None / 24 / 36 / 72. So with + 268 alone the camera redraws the
  row (om-emu does not: its missing drawing side). Card file only; E1479999.BIN fr6's 94730fcb… unchanged.
  The log (this time the test's own power-on): "Film Roll row view: hook 1, marked 49, waits given up 0"; drawing
  jobs 53; no wait for a new length ran out. A 24 roll left loaded with 4 frames shot.
