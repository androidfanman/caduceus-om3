---
date: 2026-11-25
status: emulator
areas: [film-rolls]
seq: 249
---

## Film Rolls: the end-of-roll slip on the shooting screen (2026-11-25; om-emu, camera test pending)
Owner: "Build the end slip" (the poll mock-up's screen 3). Card file only: the flashed firmware stays fr6's 94730fcb…
and GUIDES.BIN 85555fb7….

**Where it can go.** The shooting screen has no drawing view, so the slip is an OSD picture handed out in the film
window's place: the picture-mode label (15706..15713).
- The label's box clips a bigger picture. om-emu, a 300 x 60 test picture: drawn right-aligned and centred
  vertically, clipped to the box (794, 365, 102, 44).
- **The box:** the layout record at 0x614786a4 points at the rectangle pair 0x61478148 / 0x61478150, (694 | 794, 365,
  102, 44); the screen's build copies it into the widget.
- **The widget:** a picture widget, vtable 0x6135993c, id 0x01908003, box at +8 {x, y, w, h}. Rear screen x 794,
  viewfinder 694 (om-emu DEVICE=evf).
- **Patching the record** takes effect only when the screen is rebuilt (after a menu). **Patching the widget's box**
  takes effect at its next draw.
- **The GUI's set-picture** (0x6128ac0a: a2 = the widget, d1 the id) calls the getter (our ic_get, MDR 0x6128ac22)
  and draws after it returns. So a box changed inside ic_get is used for that same draw.
- **Shrinking the box back** (om-emu): the next draw cleared the wide area but did not draw the small one until a
  rebuild. So the box is never shrunk. It is widened leftward with the same right edge and middle (y 355, h 64): a
  44-high picture (the film window, the camera's own label) still lands where it always does. A rebuild (menu,
  Picture Mode, Playback) puts the stock box back.

**Built (fr44):**
- **The slip picture** (firmware/mkwindow.py, WINDOW.BIN entries 72..74 for a 24 / 36 / 72 roll, 352 x 64, about
  6.2 KB each):
  - the camera's orange (34) line on top and the length in big orange figures;
  - "End of the roll" (bold) and "Shutter locked · press OK to rewind";
  - on palette 62 (dark grey, 80 %), with opaque greys and darker oranges (102 / 17 / 18) for the soft edges.
  - The 72 film windows are byte for byte the same.
- **The loader:** FW_MAX is 6400. fw_load takes the picture's size from its stream's header (no longer fixed at 96 x 44).
  At the roll's end (shot >= length) its key is 72 + N - 1.
- **fb_tic hands out the slip only when all of these hold:**
  - the caller is the set-picture (MDR 0x6128ac22);
  - a2 is the label widget (vtable and id);
  - its box is the stock one (102 x 44 at y 365, widened then: x + 102 - 352, 355, 352, 64) or already widened.
  - Anything else asking for the label's ids at the roll's end gets the camera's own picture.
- **The log:** "; end slip N (box widened M)" at the end of the renderers line.

**om-emu results:**
- One frame before the end: the film window as before.
- At 0 (the camera's orange 0): the slip, whole at its first draw (rear screen 544..896 x 355..419; viewfinder too).
- A refused press keeps it.
- After OK rewinds, the slip stays until the next half-press, then "COLOR 1" is back in its usual place. The film
  window did the same before.
- Test film-roll-end-slip.
- FILMROLL.BIN 15,872 B (of 16,448).

**Camera-only:**
- the look on the real screen and in the viewfinder;
- whether the widened box clears anything next to it;
- the other display modes (their label boxes, if different, get the camera's own label).
- **Camera (test 20, fr44): the slip shows** (owner: "the banner shows up"). The log: Roll 003 (24 exp, 24 shot);
  end slip 2, box widened 1; shutter refused at the end 1; rewound by OK 1; VG error 0; no restart.
- **Owner then:** "i dont like the ok to rewind. I want to have to go the the roll and phyiscally rewind the roll".
  - D3 is taken out (fr45): rl_key keeps only D1 (no Playback during a roll), so at the roll's end OK opens the
    control panel as always. The log's "rewound by OK" is gone with it.
  - The slip's second line is "Shutter locked · rewind on the Film Roll row" (the slip is now 388 x 64, about 7 KB;
    FW_MAX 7168).
  - Tests:
    - film-roll-ok-rewinds-at-the-end is now film-roll-ok-opens-the-panel-at-the-end: OK at the end opens the panel
      and the roll stays in.
    - film-roll-end-slip and the roll log test (film-roll-log-line-at-the-rewind) wind back on the row
      (OPEN_ROLL + REWIND(24)).
  - FILMROLL.BIN 15,680 B.
- **Camera (test 21, fr45): "that worked!"** (OK no longer rewinds; the slip's new wording; rewound on the row).
- **Owner's tweaks after test 21:**
  - On the film window: "its pretty useless. I think you should just keep it as it works for standard .41b".
  - "when the film roll is finished, is there a way that we could click ok and it opens to the film rewind roll
    setting in color profiles?"
- **fr46 (test 22, card files only): the film window (C4) is taken out.**
  - During a roll the picture-mode label is the camera's own again ("COLOR 1", "FILM 3").
  - fw_load loads only the slip, at the roll's end. WINDOW.BIN holds just the three slips (entries 0..2 = 24 / 36 /
    72; 20,864 B, was 186,896); firmware/mkwindow.py makes only those.
  - Test film-roll-film-window is now film-roll-no-film-window-during-a-roll; film-roll-end-slip follows (entry 0
    for a 24 roll).
  - FILMROLL.BIN 15,604 B.
- **OK at the roll's end opens Picture Mode on the Film Roll row (fr47, test 22; om-emu, camera test pending).** Owner:
  "Yes, keep digging".
  - **The GUI's state machine:** object 0x62ce5864 (LG_GUI). Byte 0 is the super-state (1 SS_COMMON, 4
    SS_MENU_LV...), byte 1 the state; the shooting screen is 1 / 8, Picture Mode 4 / 24 (0x1804 read as a halfword).
    - Groups: 0x614f2d60, 12 descriptors {+0 states, +6 events, +8 map, +12 handlers, +16 event list of {event, index}}.
    - The dispatcher 0x610f5f88 (a0 the machine, d0 the event, d1, a1) calls the handler for (state, event); it returns
      (super-state << 8) | state.
    - The GUI task's loop (0x610fd0f7) feeds it from its messages.
  - **The shooting screen's "open screen" event 0x9715:** its handler 0x6124cf5d reads its parameter (the message's
    +12 arrives as a1): 0 the control panel (OK); 3 / 12 / 13 state 23; **4 or 14 Picture Mode, 0x0418**
    (0x6129af6c(2 / 3) notes where it came from at 0x6037ea9c; the control panel's way gives 1).
  - **Who sends it:** the camera application's table post 0x61199f.. (event from the table 0x6150088c, d1 the
    parameter), via gp_build 0x610f48c3 at 0x6119a06b and gp_send 0x610f48ef at 0x6119a080. OK sends 0x9715 / 0 at its
    release. Any GUI event can be sent with 0x61296ccb (d0 the event, d1 the parameter; 171 callers).
  - **First tries (om-emu):**
    - The OK turned into the CP button's press: nothing.
    - The key swallowed and 0x9715 / 4 sent from rl_key: Picture Mode opens, but the camera application stays in
      its shooting mode. Up does nothing there, and MENU goes to SS_COMMON / ID_ST_BLACK_SCREEN, then the main menu.
      0x6037ea9c set to 1 does not help.
  - **Built (card file only, two more card-file hooks):**
    - rl_key: an OK press on the shooting screen at the roll's end sets rl_wpm 1 (any other OK press: 0). The key goes
      on as always.
    - fb_tpost (hook at 0x6119a06b, stock `dd 58 a8 f5 ff`): with rl_wpm 1, the request 0x9715 / 0 gets parameter
      4, rl_wpm 4. The camera application goes into its menu as for the panel, so its keys reach Picture Mode.
    - fb_tsend (hook at 0x6119a080, stock `dd 6f a8 f5 ff`): after that request is sent, one Up (0x9004 / 0x9005
      through 0x61296ccb). Picture Mode opens on its first row (item 111), and Up takes it to the last, the Film Roll
      row (5374), as the owner's "OK, OK, Up".
    - The log: "; OK at the end: hooks 1 1, Picture Mode N, Ups N".
  - **om-emu results:**
    - OK at the end: GUI ID_ST_DIRECT_PICTUREMODE_ART, hb_item 5374.
    - Left winds a frame back (wound count 0 -> 1 -> 2).
    - MENU and a half-press: as from the panel's way (om-emu's MENU goes to the main menu there too).
    - Before the end OK opens the control panel.
    - om-emu does not redraw Picture Mode after that first Up (nor after a real first Up), so its screenshot still
      shows the first row. How it looks on a camera: the camera test.
  - **Test:** film-roll-ok-opens-the-panel-at-the-end is now film-roll-ok-opens-the-film-roll-row-at-the-end.
  - FILMROLL.BIN 16,140 B (of 16,448).
- **Camera (test 22, fr47): "it works!!"**
  - The camera's own label showed during a roll.
  - OK at the end opened Picture Mode on the Film Roll row. The log: "OK at the end: hooks 1 1, Picture Mode 1, Ups
    1"; Rolls 005 (24 of 24) and 006 (72 of 72); no restart.
  - Owner: "not the text for the rewind slip needs to be changed".
- **fr48 (test 23):** the slip's second line is the mock-up's again, "Shutter locked · press OK to rewind"
  (352 x 64; FW_SW 352, FW_MAX 6400; WINDOW.BIN 18,712 B).
- **Camera (test 23, fr48): "looks good"** (the slip's "press OK to rewind").
- **The canister on Picture Mode's film selection row (fr49, test 24; om-emu, camera test pending).** Owner (test 23):
  "are we able to add to the right hand side of the screen the film canister in the film selection row?"
  - That row (item 111) goes through the same case of the column update switch 0x615510cc as the Film Roll row
    (0x611d04af, key 105 = 111 - 6; the switch's table: {key, target} pairs). So fb_tcs sets the + 268 mark for key
    105 too, and on both rows bumps fb_req, so fb_tr13 waits for fb_art's page of the new value.
  - fb_tr13 draws on hb_item 111 as on 5374.
  - fb_art: fb_sel (GUI 6148 and hb_item 111) -> the film picked on the strip now (cm_val, as rl_hp; once a roll
    started, its film), at the roll's length (no roll: 36); the canister only (no panel or slip there).
  - om-emu (no drawing side, so the key only): COLOR 1 -> entry 61, Right -> 64 (COLOR 2), -> 67, five more Rights
    (FILM 4) -> 10; the next row down -> -1. cm_val follows the strip live.
  - Test film-roll-canister-on-the-film-selection-row. FILMROLL.BIN 16,324 B (of 16,448: 124 left).
  - Camera-only: the drawing itself, and how it sits with the strip at the bottom.
- **Camera (test 24, fr49): "that looks pretty good".** Owner:
  1. "can they be on the right side of the screen?"
  2. "every film roll lists its expousre count as 36. since this hasnt been set yet, shouldnt that be blank?"
- **fr50 (test 25, card files only):**
  - fb_draw puts the 256 x 256 drawing at the surface's right edge, 16 px in (x = w - 272; the middle in height, as
    before). This is for every drawing: the canister on both rows, the rewind panel. The roll then sits about where
    the colour wheel is (om-emu: the wheel's box at about x 542..848 of 900).
  - ROLLART.BIN gets 24 more entries, 72 + film: the same rolls without "N exp" (mkrollpath film(exp=None);
    entries 0..71 byte for byte the same; 327,160 B).
  - fb_art: the film selection row with no roll -> the roll without a length; with a roll, its length as before.
  - Test film-roll-canister-on-the-film-selection-row: COLOR 1 -> 92, COLOR 2 -> 93.
- **Camera (test 25, fr50): "almost there".** The canister sits on the right, but "the reset hold ok text over laps the
  film canister so it needs to be moved up a little bit". Calibrated from the owner's test 12 photo: the 928 x 600
  surface shows about 1:1 on the screen, and the centred roll sat at y 202..395 from the top.
- **fr51 (test 26):** fb_draw puts the drawing 80 px above the middle ((h - 256) / 2 + 80 in OpenVG's y-up), so the
  roll is at about y 122..315. FILMROLL.BIN only (ROLLART.BIN and WINDOW.BIN as test 25's).
- **Camera (test 26, fr51): "that looks great!"** (the roll clear of the Reset text).
- **The length on the film selection row: the rear dial (fr52, test 27; om-emu, camera test pending).** Owner: "can we
  improve the film shot selection row? ... It looks tacked on, boring and ugly. also, if possible, it would be nice to
  combine it with the film selction row. so I could pick film 4, 36 shots on the same row"; then "Combine, rear dial"
  (the poll mock-up's screen 1: front dial the film, rear dial the length).
  - **The dials in Picture Mode (om-emu):** both step the film strip on that row. The camera application sees
    0x01010002 (its event +4: 2 front, 3 rear). The GUI gets 0x9032 (front) / 0x9031 (rear), a1 -1 / +1, from the
    table post at 0x61199b78 (built there, sent at 0x6119a080). The arrows are 0x9004 Up, 0x9006 Down, 0x9008 Left,
    0x900a Right (+1 each release). Picture Mode's state 4 / 24 sends all of them to one handler, 0x6125becc ->
    0x6124f6c7 (its screen object).
  - **Dead ends:**
    - The rear dial with a1 0: the strip still moves (the step is read elsewhere), but the row update and
      0x60b1ced8 still run.
    - INFO on that row: no update at all.
    - Up, Left/Right, Down posted after the dial (through the Film Roll row and back): the posted Down press never
      reaches the dispatcher (its release does; the send 0x610f48ef's masked list at 0x62b8f2a0 is empty: not found
      why). Without the releases, the keys count as held and repeat.
  - **Built (card files):**
    - fb_tgui, a hook at the GUI task's dispatch (0x610fd0f7, `call 0x610f5f8d,[d2,d3,a2,a3],48`, stock `cd 96 8e f0
      30`). On GUI 6148 and hb_item 111, the rear dial calls rl_row with the Film Roll row's value (fc_rval) + a1,
      wrapping in 0..3. That is the length, or a frame wound back during a roll, or, once rewound, the roll out and
      the new length.
    - The event then becomes Down's press, with Down's release and Up's press and release posted after it. The row
      is left and come back to, so Picture Mode redraws it and fb_tcs asks for the new page.
    - The front dial and Left/Right still step the film.
  - **OK at the roll's end:** the extra Up (fb_tsend) is taken out, so Picture Mode opens on the film selection row
    and the rear dial winds back there. fb_art draws on that row as on the Film Roll row (the rewind panel while
    winding, the slip at the end). The drawn slip reads "Shutter locked · rear dial to rewind" (mkscreens.py).
  - **The log:** "; OK: hook 1, PM N; dial: hook 1, steps N"; five labels shortened to fit.
  - **om-emu results:**
    - No roll: None -> 24 -> 36 -> 24 -> None; the canister follows (60, 61, 60, 92); the cursor stays on item 111;
      Right steps the film (COLOR 2: 93).
    - A full 24 roll: OK -> the film row; each rear-dial click winds a frame (wound count 1, 2), with the panel
      drawn.
    - A 24 roll with 3 shot: 3 clicks wind it back; the next takes it out (a new 24 roll, none shot).
  - **Tests:**
    - film-roll-rear-dial-picks-the-length is new.
    - film-roll-ok-opens-the-film-roll-row-at-the-end is now film-roll-ok-opens-the-film-row-at-the-end.
    - Full rolls are wound back with DIAL_BACK(n) after OPEN_END.
  - FILMROLL.BIN 16,364 B (of 16,448).
  - **Camera-only:** how the Down / Up bounce looks (a flicker?), and the dial's direction on the camera. The old Film
    Roll row stays in Picture Mode's list until a reflash takes it out.
- **Camera (test 27, fr52): "that is looking good".** Owner:
  1. "the shot selection row is still at the very bottom";
  2. "when I go to adjust the shot count on the film selection row, if the film isnt in the center of the screen it
     jumps that film to the center position. this is jarring";
  3. "we need to clarify/add some sort text to signify what changing that shit selection count".
- **fr53 (test 28, card files only):**
  1. **The Film Roll row left out:** fb_tpm, a card-file hook at our flashed pm_color (5 B `fc df 88 9a f4`, `mov
     pm_list,a3`): the count 18 instead of 19, so Picture Mode lists no Film Roll row (om-emu: Up from the film row
     wraps to Border, 5381). The length and the rewind stay on the film row (fb_tgui; rl_row with fc_rval, which
     rl_sync still keeps). Test 19's clear bottom bar on that row (fb_tic's 10957 / 10939 / 10941, fb_clr_*) is taken
     out with it: FILMROLL.BIN 16,144 B.
  2. **The label:** ROLLART.BIN's rolls get two lines above the roll, "Rear dial" (grey) and "36 exposures" ("No roll"
     without a length). The letters are flattened coarser (steps 2) so the largest record stays under SC_PAGE: 8,896 B.
     Those rolls are the only ones with the label (mkrollpath film(labelled=True)); the rewind panel's is without.
  3. **The strip's jump (not fixed):** it comes from fb_tgui's Down / Up redraw. Picture Mode puts the selected film
     in the middle when the row is entered again.
     - Tried: the screen object *(0x6037dfa0) (0x624677b0 in om-emu) holds no scroll field that changes. om-emu no
       longer redraws the film row since its view mark (+ 268, test 24), so the scroll is never recalculated there.
     - The other way, the canister's own redraw without the GUI, is the GUI side's UPDATE request 0x604331b9 (d0 13,
       d1 1, a0 a 52-B request built on the GUI task's stack by 0x60b1ced8, with pointers into that stack). It goes
       to the C3D interface on CPU 1 through the IPC layer 0x60416fac. om-emu does not run that side, so it is
       camera-only either way.
- **Tests:**
  - Those that picked a length on the Film Roll row use the rear dial (LEN_UP / LEN_DOWN, REWIND = the dial).
  - film-roll-length-free-until-the-first-photo checks the film row (111).
  - film-roll-crank-hides-the-bar is taken out.
  - film-roll-rear-dial-picks-the-length also checks the row is gone.
- **Camera (test 28, fr53): "looking good! This is working well".** The Film Roll row is gone and the label shows.
  Still open: the strip's jump to the middle on each rear-dial click (fb_tgui's Down / Up).
- **The strip's jump (fr54, test 29; om-emu, camera test pending).** Owner: "lets work on fixing the strip jump".
  - **Where the dial's turn lives:**
    - The screen task's pre-dispatch filter (0x612949d2 -> 0x61295218..) gets the raw turn from a callback.
    - It keeps it at 0x6037ea90 (0x6129964b sets it, 0x61299654 reads it) and writes its sign into the message's +12
      (0x6129526d; the GUI loop's (408,sp), passed as a1).
  - **A "turn of 0" does not exist:**
    - With a1, (408,sp) and 0x6037ea90 all 0, the strip still steps back one (om-emu, cm_val's film 23 -> 22 ...).
    - The row is updated each time, though.
  - **Built (fb_tgui):**
    - rl_row (the length, or a frame wound back) as before.
    - Then the camera's own dial event goes on (the strip a step, forward when its turn > 0; the row updates).
    - The arrow the other way (0x9008 Left / 0x900a Right, press and release) is posted after it, so the film comes
      back.
    - No row is entered again, so the strip is not centred.
  - **om-emu results:**
    - No roll, COLOR 4: the film stays 23 through 24 / 36 / 24; two row updates a click; the row stays 111.
    - A roll with 3 shot: a frame wound back a click, with the panel.
  - **Camera-only:**
    - The picture mode is set twice a click (the next film and back), so the live view may flash.
    - The strip itself (om-emu no longer draws the film row).
  - FILMROLL.BIN 16,172 B.
  - A comment left open over `bgt` in the first build: caught by the comment scan before any test.
  - **During a roll** the dial's step asks sx_set for the next film. rl_lk gives the roll's film instead, so the
    picture mode never changes, and the arrow back meets the same value: one "lock rewrite" a crank click (om-emu: 5
    clicks, 5). Tests film-roll-locks-the-film-and-rewinds and film-roll-rewind-crank-3-clicks accept any lock count
    now. All 25 Film Rolls tests pass on fr54.
- **Camera (test 29, fr54): "it works, but there is a weird flicker on the screen when switching exposures".** Each
  click set the next film and then the film back.
- **fr55 (test 30):** while a click's step and its arrow back go through, film sets are held:
  - fb_tgui sets fb_gfz before the dial event goes on and clears it at its arrow's release.
  - rl_lk (sx_set's 901 through fc_lk) answers the film choice as it is, so the camera never switches.
    - First build: it answered sget(901), the raw setting. For a FILM that is its base COLOR (FILM 2: 54 = COLOR 1),
      so a click after picking a FILM turned it into COLOR 1 (ISO 400): film-roll-iso-is-the-film-box-speed and
      film-roll-iso-box-speed-800 failed.
    - Fixed: it answers cm_val (PVAL, the choice the row shows: FV0+j for a FILM), as the roll's lock does; if cm_val
      gives 0 the set goes through as usual.
  - The log's "held N".
  - om-emu: 2 clicks, held 4, the film unchanged (COLOR 4 through 24 / 36); a Right afterwards steps the film as
    usual. FILM 2 then a click: FILM 2 kept, ISO 200.
  - The strip's own highlight may still step and come back (the GUI's), camera-only.
  - om-emu's WATCH does not stop on the card file's code (heap): counters are the way to see it run.
  - FILMROLL.BIN 16,384 B (cap 16,448).
- **Camera (test 30, fr55): "that looks great!"** No flicker, the strip stays put. Camera-tested.
- **fr56: the roll's ISO from ROLLART.BIN** (2026-11-25; the LookLab session's design, owner: "Looks good, go on": a
  film made in LookLab carries its own ISO onto a roll). Emulator only.
  - ROLLART.BIN gains an ISO table between the index and the records, at 8 + 8 x 96 = 776: 'OM3I', then 24 u16, the
    camera's ISO setting (Sv x 256: 200 1536, 400 1792, 800 2048, 1600 2304, 3200 2560, 6400 2816) of FILM 1..20, then
    COLOR 1..4 (1792). The index's offsets point past it, so fb_art (index only) is unchanged.
  - firmware/mkrollpath.py isotab() writes our films' box speeds there (never below 200, as before); fb_box (the same
    numbers inside FILMROLL.BIN) is gone.
  - rl_arms (the roll's first half-press): for FILM j it reads the 44 bytes at 776 (fopen / fseek / fread / fclose,
    as rl_rd; on its stack at (8..51)) and takes FILM j's value if the tag is 'OM3I', the read was whole and the value
    is 1536..2816. Otherwise 400 (no ROLLART.BIN, an older one without the table, or a value out of 200..6400).
    COLOR 1-4: 400 as before.
  - Behaviour change: a card without ROLLART.BIN (or an older one) now gives a FILM roll ISO 400, not its box speed.
    The card set always carries ROLLART.BIN.
  - FILMROLL.BIN 16,444 B (cap 16,448: 4 B left). Two log words shortened for room, no test reads them ("command 13
    kinds" -> "c13 kinds", "waits given up" -> "gave up").
  - Tests: film-roll-iso-from-the-drawings-file (FILM 2 written as 2560 -> ISO 3200) and
    film-roll-iso-400-without-the-table (the tag broken -> ISO 400); the two box-speed tests now run with ROLLART.BIN
    on the card.
- **Camera (test 31, fr56; the LookLab session's ROLLART.BIN on the card: FILM 1 at 3200, FILM 2 at 800):**
  - **The ISO from the drawings file works:** ROLLS.TXT "Roll 010, FILM 1, ISO 3200, 36 exp". Camera-tested.
  - **Owner: "when rewinding the film, if you do it quickly, it changes the film and rewinds the film".** The photos'
    ImageDescription: FILM 1 up to the end of Roll 010, COLOR 1 from the first photo after its rewind (Roll 011).
    The log: dial steps 75, held 150 (exactly 2 a step), lock rewrites 4, rolls out 2.
  - om-emu does not reproduce it: quick clicks (`sub-1 sub-1 sub-1`) and the strip's last value (a probe build that
    logged rl_lk's incoming value) come back to the film every time.
  - **Reading (analysis, not proven):** on the camera the strip can miss a step (a dial step or our arrow while it is
    still moving), so its position drifts from the film kept: COLOR 1 is FILM 1 four steps to the left (the strip:
    COLOR 1..4, FILM 1..20, wrapping). The film itself is held through each click, but the strip's own position is
    what the camera keeps once nothing holds it.
- **fr57 (test 32): one strip step at a time, the arrow back only when the strip moved, checked after.** Emulator
  only.
  - rl_lk's hold notes the strip's value (fb_gin, the value asked) and the film kept (fb_gkp, cm_val).
  - fb_tgui, a rear-dial click on the film row:
    - always rl_row (a frame wound back, or the length);
    - if a step is still out (fb_gfz), that is all ("waited"): the drawing follows the last value anyway (fb_tr13
      waits for fb_req);
    - else the dial event goes to the camera with the hold on; when it is back (gui_disp is synchronous: the strip's
      set comes inside it, om-emu: held 2 a click), the arrow back is posted only if the strip asked for another film;
      if not, the hold ends there.
    - At our arrow's release (fb_gout arrows out, the last one): the strip on the film kept? Then the hold ends; else
      the arrow again, 3 times at most ("again").
    - Out of Picture Mode (GUI not 6148): nothing held or out.
    - The event is dispatched with the loop's own registers ((396 / 408 / 412,sp), (0x603713a4)), as 0x610fd0e5..f7
      loads them; the loop loads d0 and a0 again after the call.
  - Log: "dial: hook 1, steps N, held N, again N, waited N".
  - Room: FILMROLL.BIN 16,316 B. Ten diagnostic fields left the renderers line (no test read them): "VG error / with
    one / context", "roll: command 4 / draw on / drawings / surface W x H", "loads put off", "DRAW.TXT"; "image
    review off" now opens with "; ". Their counters stay in memory.
  - Tests: film-roll-rewind-keeps-the-film (a FILM 2 roll wound back and out: FILM 2 after) and
    film-roll-one-strip-step-at-a-time (a step out: the click winds / picks, the strip left alone; catches fr56).
- **The end slip on the film row (owner, test 31: "the end of roll screen you have to rewind on: the text is tiny"):**
  SCREENS.BIN's slip (mkscreens.py slip) uses the whole 256 box now: the count at 54 px, "End of the roll" 24 px,
  "Shutter locked" / "Rear dial to rewind" 17 px on two lines (was one strip: 34 / 17 / 9 px). Largest piece 6,700 B
  (page 10,240). Camera-only (om-emu doesn't draw the row).
- **Camera (test 32, fr57): "the slip is easier to read. however the rewind function still moves through the film
  sims".** The film kept: Roll 013 FILM 1 (ISO 3200) rewound and taken out, the log after it "FILM 1"; dial: steps 28,
  held 48, again 0, waited 4. What the owner sees is the strip's step and its step back on every click.
- **fr58 (test 33): the click never reaches the strip.** Emulator only.
  - How the camera redraws a row after a step (om-emu, a WATCH on one rear-dial click, stock path): the GUI loop ->
    0x6125becc (the machine, the event) -> 0x6124f6c7 (a0 the screen object *(0x6037dfa0)). It gives the event to
    the screen's first widget, *(screen + 0) (the strip, 0x62460730 in om-emu). When that one took it (d0 1), it
    calls the second widget's first method, *(screen + 4) (0x6246e4c0, vtable 0x615513cc ->
    0x611d02a9, a `movm` prologue: entered with `calls`, a0 = the widget). That method rebuilds the page's rows, and
    for the film row it gives the column update (key 105 -> 0x611d04af -> 0x611d0c7f, fb_tcs's mark).
  - fb_tgui now: rl_row; then the screen's row widget's method called directly (only when *(screen + 4)'s vtable is
    0x615513cc); and the click goes no further: no step on the strip, no arrow, no film asked for. rl_lk's hold
    (tests 30..32) and its variables are gone.
  - **Picture Mode's idle timer:** without the click the screen saw no event and closed 30 s after the last one (om-emu:
    24 steps). The strip's key handler arms timer 500 on every key (0x611c28ac etc., our PM_IDLE_SITES: 30000 ms):
    fb_tgui arms it the same way (TMR_ARM 0x612970e8, d0 500, d1 30000). Tried first: an Up release (0x9005) passed on
    in the click's place: does not arm it.
  - Log: "dial: hook 1, steps N, redrawn N".
  - FILMROLL.BIN 15,688 B.
  - om-emu: the crank's "lock rewrites" are 0 again (no film asked for on the way, as before test 29). Tests back to 0:
    film-roll-locks-the-film-and-rewinds, film-roll-rewind-crank-3-clicks; film-roll-rewind-keeps-the-film (a FILM 2
    roll: lock rewrites 0, FILM 2 after, redrawn 3, the film row marked); film-roll-rear-dial-keeps-picture-mode-open
    (Picture Mode open 18 steps after a click that came 30 steps after its last key; catches a build without the
    timer). film-roll-one-strip-step-at-a-time is gone with the hold.
  - The canister's redraw is camera-only (om-emu doesn't draw the row). film-roll-rear-dial-picks-the-length's
    drawing keys (24 -> 60, 36 -> 61, none -> 92, Right -> 93) still follow.
- **Camera (test 33, fr58): "ok that works well".** The strip stays put; the canister follows. Camera-tested. Two
  new points from the owner:
  1. "if i pick a number fo shots for the roll, like 24, if i put it on fast burst it will take more than 24 photos. I
     was able to take 55 photos after selecting 24 shots." ROLLS.TXT: Roll 015 photos 8743..8766 (24 counted), then
     8767..8797 (31 more) before Roll 016. Test 31 showed the same (Roll 010: 14 past its 36), test 32 (Roll 013: 3).
  2. "can we have every click be worth 2 rewinds. so 24 would require 12 clicks".
- **fr59 (test 34): 2 frames a click.** rl_row's crank adds 2 to RL_P, at most RL_S (an odd count's last click winds
  1). Tests: REWIND(shot) is (shot + 1) // 2 clicks; film-roll-rewind-crank-3-clicks (5 shot: 2, 4, 5, then out)
  catches fr58. Emulator only.
- **Why a burst runs past the roll's end (analysis, not proven; om-emu runs no capture):**
  - The lock (rl_rel at .hook_rel 0x60b0cdad, ctrlRelease's isCtrlReleaseEnable) is asked per press, and frames are
    counted in ex_hook (rl_shot), once per photo as it is processed, so well after its exposure. A burst that started
    with frames left goes on while the button is held; the frames after the end are neither stopped nor counted.
  - The camera's own limit for a burst: a virtual method 0x60ceb717 (in 9 vtables, 0x60eca72c..0x60eeba48: the
    shooting sequences) sets **_continueMaxShootCount**, u16 at (160, the sequence), 65535 or from setting 857 / 1495
    (0x60cad99b), and logs "[%s][%d] _continueMaxShootCount [%d]" (0x60ceb800). Capping it at the roll's frames left
    when a burst starts would stop it there. Not reached in om-emu (no capture), so camera-only; when the method runs
    (each burst, or once per mode change) is not known yet.
  - Other leads: the exposure engine's "[TakeExp]:conti_stop" byte (+38 of its struct, the dump at 0x605ade45);
    OlyHfwOpeShoot::getAvailableShootCount ("available %d waitSave %d", 0x60b0e643): the camera stops a burst when
    the card is full.
- **fr59's probe (test 34):** a card-file hook at 0x60ceb800 (fb_tmx; stock `fc cc 71 fa ec`, the 6-byte `mov
  0x60ecfa71,d0` before 0x60ceb717's log) counts the method's runs and keeps the last limit ((160,a2)) and the roll's
  frames shot then; the replaced instruction, then on at 0x60ceb806 (mx_ret). Nothing changed. The log: "burst: hook
  H, limit set N, last V, at frame S". om-emu: hook 1, never run. On the camera it tells whether the limit is set at
  every burst (then capping it at the frames left stops the burst there) or only now and then. FILMROLL.BIN 16,020 B.
- **Camera (test 34, fr59):** 2 frames a click (Roll 017, 36 exp: 20 dial steps). **The probe: "burst: hook 1, limit
  set 6, last 4979, at frame 15".** The photos (FAT times): 2 singles (8824, 8825), bursts of 3, 5 and 5
  (8826..8838), then a long one 8839..8896 (58 photos, frames 16..36 and 37 past the end). So the limit is set at
  every press (6 presses, 6 runs), the last one at the long burst's start with the roll at 15 frames shot, exactly;
  the camera's limit was 4979 (about the card's room). Camera-tested.
- **fr60 (test 35): the burst limit capped at the frames left.** fb_tmx (at 0x60ceb800) now lowers (160,a2) to the
  roll's length - frames shot when a roll is in, not being wound back, and that is 1 or more and less than the
  camera's limit; it keeps d1 and a0 (fb_mx1 / fb_mx2) and counts ("capped"). The method then logs the new limit.
  - Test film-roll-burst-stops-at-the-roll-end (direct call, om-emu takes no stills): 36 roll at 15 -> 21, a fresh 24
    roll -> 24; no roll, a lower limit, being wound back, at the end: left alone; d1 / a0 / d0 as at the site.
    Catches fr59.
  - Camera-only: that the camera stops a burst at this limit (its name says so), and the lag: frames are counted as
    they are processed, so a burst started while the last one is still being saved may be capped a little high.
  - FILMROLL.BIN 16,236 B.
- **Camera (test 35, fr60): bursts stop at the roll's end. Camera-tested.** "burst: hook 1, limit set 5, last 4929, at
  frame 0, capped 5". Roll 018 (24): 8897 single, 8898..8899, then a burst 8900..8920 that stopped at frame 24; Roll 019
  (24): one burst from frame 1, 8921..8944, exactly 24. Photos this power-on 48 = 24 + 24, none past either end;
  shutter refused at the end 2.
- **Release tidy-up (owner, 2026-11-25: "Tidy for release"); build v0.41-fr7, the release candidate.** Emulator only so
  far; a reflash.
  - **Card file (fr61):** out: the E1 probe's hook on the Color Creator renderer (0x610507ba, fb_tcc: it drew our roll
    over the ring only with DRAW.TXT, counted otherwise) and the counting-only hooks on renderers 3 and 12 (fb_tr3 /
    fb_tr12); DRAW.TXT (its test drawings, the amber clear, the canister on the colour wheel row) and "Not developed"
    (fb_art's path; its SCREENS.BIN pieces: 443 -> 162, 372 KB -> 195 KB); the diagnostic counters (kinds, surface,
    VG error). fb_tr13 now: on the film selection row (item 111) our drawing, anywhere else the stock renderer. The
    hook table's records are labelled (fh_*), the log reads their results by label. Linker symbols no longer used out
    (cc_back, cr3_back, cr12_back, gui_post, vg_err, vg_ctx).
  - **The Film Roll row out of the firmware:** editor.s's Picture Mode code back to v0.41-beta's (pm_color, pm_list,
    the item entry, gr_lc, st_get, sl_slot / SL_VAL / sl_gb / sl_cnt / sl_set0b, fl_isdef); build.py: no RL_IT switch
    cases, the item count 33, Tone Balance's slider cases back as v0.41-beta. frcard.s: no fc_row / fc_str stubs, no
    fc_rcnt, no switch cases or row data; the card file's entry table renumbered with it (rl_txt 40, rl_upd 48, rl_vs
    56, rl_rel 64, rl_idle 72; the tag ties the card file to its firmware). Card file: no row strings (rl_str and its
    helpers), option lists, Picture Mode hook (fb_tpm) or the row's key in fb_tcs (key 105 only). What stays flashed:
    the loader and the stubs at lg_pr, lg_wk, lg_now, sx_set, ex_hook, rc_go, .hook_rv, .hook_rel, screen info.
  - Sizes: FILMROLL.BIN 13,456 B. Firmware 92e846fb, GUIDES.BIN 677f0ec7 (VERSION "v0.41-fr7 (Film Rolls on the card,
    release candidate)").
  - Tests: all 32 Film Rolls tests pass; film-roll-no-playback-during-a-roll checks the Color Creator's site stays
    stock and the canister's renderer is hooked; film-roll-screens-from-the-card without DRAW.TXT (the rewind panel is
    SCREENS.BIN entry 3 now).
  - Docs: docs/USING.md "Film Rolls" and the card files table; ROADMAP.md (Testing); release notes drafted in
    FILM-ROLLS-ROADMAP.md.
  - **Full suite on fr7 (`--stock`): 193 pass, 2 FAIL, both static, for the owner's review** (no --write-hooks):
    static:hook-list, the two flashed Film Rolls hooks: .hook_rel 0x60b0cdad (ctrlRelease's isCtrlReleaseEnable call
    -> fc_rel: the stock call unless the card file is loaded and a roll's frames are all shot; at start-up key_1st is
    0, a pass-through) and .hook_rv 0x610cd5c4 (the GUI variable setter -> rl_vg: var 34 only, and only with the card
    file loaded; else the 7 stock bytes); static:changed-bytes, 21 runs, v0.41-beta's own count (its Picture Mode
    pages, not recorded yet): Film Rolls adds none now that the row's switch cases are gone. Everything else passes,
    so nothing outside Film Rolls changed.
