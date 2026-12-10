---
date: 2026-11-24
status: emulator
areas: [film-rolls]
seq: 243
---

## Film Rolls E2: "Not developed" in Playback, from the card (2026-11-24; om-emu, camera test pending)

- **Owner:** Q10 "is it possible for playback to display a screen like in our mockup?", Q9 nothing may happen on it;
  then "Playback research".
- **How Playback picks its first screen (om-emu, two cards: empty / one JPEG in DCIM/100OLYMP):** the GUI goes
  0x0501 PREPARE -> 0x0502 DRAWING -> 0x0508 DISP_SIMPLE with a photo, and to **0x0505 SS_PLAY_SINGLE/ID_ST_NO_PICTURE**
  without (state ids: the table at 0x615f5d18, parent << 8 | child; state log site 0x61293070, a0 the new state, from
  om-emu's STATE_LOG). The choice is in the play app at **0x61110574..0x611105e6**: `calls (64,vtbl)` of 0x60b36f7f's
  object (d0 2 or 8, d1 32767, the count at (20,sp)); 0 -> event 9 (or 56) through 0x610fdabe, the empty-card screen.
  That screen's entry 0x6126ee21 counts again (the same call, (16,sp) at 0x6126ee8f; 0 -> event 9, else elsewhere).
  Its text is string 190 "No Picture " (requested through our st_get, WATCH: only at Play). checkNoImage
  (0x60d29435) and startPlaySubAppStatePlay's canStartPlayService are not on this path (no hits).
- **Built (card file only; E1479999.BIN unchanged, fr6's 94730fcb…):** three runtime hooks in fb_htab:
  0x61110589 (`mov 0x61364622,d0`, 6 B, line 0x..80-8f) -> fb_tnp: count := 0; 0x6126ee84 (`mov (16,sp),d0; mov
  d0,(8,sp)` + the log call, line ..80-8f) -> fb_tnp2: count := 0, then the replaced instructions and the call
  (pb_log), back at 0x6126ee8f; our st_get (0x60f49f72, `cmp 0x7fa0,d0; bcs st_rlx`, line ..70-7f) -> fb_tst: string
  190 -> "Not developed: N exposed, M to go" (UTF-16, own buffer; the font has no middle dot: om-emu drew blanks).
  All only while fc_lock is 1 / 2 and all three hooks are in (fb_ndq); rl_key then lets the Playback key through
  (D1's removal stays the fallback when a hook is not in). editor.ld: np1_back, np2_back, pb_log (symbols only).
- **om-emu:** a roll of 24 with 17 shot and a photo on the card: Playback -> ID_ST_NO_PICTURE with the line (screenshot);
  half-press back to shooting; after the rewind Playback -> DISP_SIMPLE (the photo). A generated 640 x 480 JPEG plays
  in om-emu like a camera photo (the test's fixture: nobody's picture). Test `film-roll-playback-not-developed`
  (replaces film-roll-no-playback-during-a-roll).
- **Camera-only / open:** the real screen's look; other ways into Playback during a roll (the playback of the Image
  Review after a shot is off; the Fn / touch shortcuts, Wi-Fi / OI.Share, a card reader: not covered); the shooting
  screen's slip (still only in the renderer test of E1 / Part E).
- **Camera, fr6 + FILMROLL.BIN 5e236ab7 (owner, 2026-11-24): FAIL.** Playback during a roll showed the line ("how
  many photos are exposed and how many are remaining"), but leaving it with a half-press or a full press **froze the
  camera (battery pull)**. The log on the card (card-backups/2026-11-24-film-rolls-fr6-test1, a later power-on): roll
  24, 5 shot, all six hooks in, "not developed 1 text 1". om-emu does not reproduce it: s1 leaves 0x0505 for shooting
  (state 0x9000 at 0x61293070), and neither count hook runs on the way out. So the freeze is in what om-emu does not
  model (likely the real play pipeline: a card with photos whose count was reported as 0). Card back to v0.41-beta
  (the owner is shooting). Next: not this way as built; D1 (Playback refused) is the fallback until found.
- **Owner (2026-11-24): "im ok with playback doing nothing."** E2's Playback hooks (0x61110589, 0x6126ee84, st_get)
  and their log fields are taken out of frblock.s again; D1 (the Playback key removed during a roll) is the behaviour.
  The card file is again 11,960 B, byte for byte E2's screens build (fr13). Test film-roll-no-playback-during-a-roll is
  back, now with a photo on the card (refused during the roll, the photo after the rewind).
