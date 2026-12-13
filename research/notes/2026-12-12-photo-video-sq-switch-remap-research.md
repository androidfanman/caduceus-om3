---
date: 2026-12-12
status: emulator
areas: [buttons-dials, video, custom-modes]
branch: experiment/left-dial-remap
---

## The photo / video / S&Q switch: how the camera reads it and what a remap could do (research; emulator + analysis, no build)
The owner asked how viable it is to remap the left-shoulder switch (photo, video, S&Q). Research only: no build, nothing
on a camera. Stock OM-3 1.1 addresses; v0.41.1's main.bin has the same bytes at every site below (checked). Emulator
runs: om-emu at main's pin, stock firmware, RAM pokes (`write:`), E147.

**How the camera reads it (analysis + emulator)**
- UI_IN position switch `0x1909` (query code `0x02021909`), its byte at `0xa32d9d0d` (UI_PSW, beside the mode dial's
  `0xa32d9d0c`). The firmware's adjustment table names its levels: 1 STILL, 2 MOVIE, 3 S&Q (raw 0 is read as 1).
  om-emu's positions 2 / 1 / 0 give the levels 1 / 2 / 3.
- A change posts `EV_CHANGE_ACTION_DIAL` (0x226; key table row at `0x60e68930`: `0x02021909 -> 0x226`), app event
  `OLY_CHANGE_ACTION_DIAL` (0x01010001; the mode dial's is 0x01010000). The firmware calls the switch the "action dial".
- **One reader decides the mode:** `0x604504ce` (reached by `0x6044fbb4`, 9 callers, and by the app's
  `getModeDialState`, interface `0x60b33831` -> `0x60af2e58`). It reads the mode dial (`0x02021901`) and the switch
  (`0x02021909`), works out the dial's mode code, then at `0x6045065c`: `cmp 2,d3; beq; cmp 3,d3; bne; mov 10,d2`
  (`af 02 c8 06 af 03 c9 04 8a 0a`): **a switch at MOVIE or S&Q replaces the dial's mode with 10**, the code our notes
  already call "video and S&Q" (rc_in + 24). `0x60af2e58` also turns the raw switch into a level through the table at
  `0x60de9110` ({1,1}, {2,2}, {3,3}, {0,0}; stored as u32 pairs).
- In the main block no other code reads `0x02021909`, only a status dump at `0x6183ca3b` (reads). The other decoded
  blocks hold no code that reads it (the three byte matches there are data).
- Both events, mode dial and switch, run the same app handler (`0x61091192..`): the resolver `0x6108dfb4`
  (getModeDialState, then custom-mode and movie sub-mode mapping), then `changeShootingModeSubAppModuleRelease`
  `0x6109022a(d0 = mode, d1, a0 = switch level, a1)`, which calls `changeMode` (`0x61090aee`) and sets setting 2188
  `MODE_ACTION_DIAL` = level - 1 (0 photo, 1 video, 2 S&Q) through the app setter `0x61085d05`. Setting 44
  `MODE_MOVIE` reads 1 in video and S&Q, 0 in photo (emulator). Traced in om-emu (switch to video: `0x610911da` ->
  `0x6109022a(d0 5, a0 2)`; S&Q: `a0 3`; back to photo: the dial's mode, `a0 1`).

**Emulator trials (stock firmware + RAM pokes; nothing built)**
- *Video position as plain photo:* `write:0x6045065e=7f` (the `cmp 2` never matches) + `write:0x60de911c=01` (level 2
  reads as 1). Switch to video: setting 44 = 0, 2188 = 0, and S2 saves `P1010001.JPG`. Control without pokes: 44 = 1,
  2188 = 1, no JPG. The same works for S&Q with `0x60450662` and `0x60de9124`.
- *Video position as C1:* `write:0x60450666=35` (`mov 53,d2`, C1's code) + the level poke. Switch to video: the same
  handler and the same `changeShootingMode(15, level 1)` with the same five settings writes (679, 680, 682, 2188, 1440)
  as turning the real dial from P to C1; the shooting screen is identical (C1 / P mode icon). A dial turn to M while the
  switch holds C1 keeps C1, but runs the whole C1 entry again (same calls and writes). Back to photo: M, and S2 saves
  a JPG. A photo in C1 stops om-emu (fault at `0x6104c0c9`) with the real dial on C1 too, so that is om-emu's, not
  the poke's.

**What a remap could be, ranked by effort and risk (analysis)**
1. **Video and / or S&Q position does photo** (the dial's own mode). Two flash bytes per position, no code, no hook,
   no code space. The movie button still records from the photo position as today (#68). Fixed in the build: a card
   file or menu choice needs a hook (see 2).
2. **Video / S&Q position picks a mode dial position, e.g. a custom mode C1..C5.** The camera then does its own
   custom-mode entry, and our per-mode films (OM3C) and the #144 Fn lever sets follow the mode code by themselves.
   Needs one hook replacing the 10 bytes at `0x6045065c` with a jump to ~30-60 B of code (a 4-entry table by switch
   level; pure register code, safe in any task) and the level kept at 1 for a remapped position (table bytes, or a
   second small hook). Space: tens of bytes, to be checked by build.py (.ext16 / .ext15 hold the newest code).
3. **A position does photo plus something of ours** (a film, a look, a Fn lever set) without a custom mode: 1 plus our
   own reaction in the mode-change path, with settings writes on the event, the same family as `cm_go` / #144 and
   their start-up lessons. Most of it is already covered by 2, since a custom mode carries its films and lever sets.
4. **Not recommended:** changing what video or S&Q do inside, or anything on recording start-up. Remapping the photo
   position too would leave the mode dial with nothing to do.

**Our own code to follow along (analysis):** `ss_photo` reads UI_PSW while the mode code is still 0 after a power-on,
`mx_photo`, `cr_el`, the Fn lever's live check and the debug log's mode line read the raw switch, and emu_test.py's
cases set it; a remap build must give them the same mapping.

**Open, camera-only or not settled**
- Whether the re-run C1 entry on a dial turn puts C1's stored settings back over changes made since (a stock camera
  never re-enters the same custom mode). om-emu can settle it with a changed setting before the turn (the session's
  `SET:2` and front-dial attempts did not take here); the camera can too.
- A power-on with the switch held at a remapped position (the reader runs at start-up, before our card files load:
  a choice from a card file would come too late for the first read; a choice fixed in the build would not).
- Whether anything outside the main CPU (the sub-CPU) acts on the switch: nothing found, not provable here.
- A camera trial without flashing: over USB, the two RAM bytes of option 1 (power-off undoes them). Only with the
  owner's OK.

**2026-12-13: could the two positions be new custom modes C6 / C7? Where C1..C5 live (analysis)**
The owner asked to start on "video and S&Q as custom slot 6 and 7". What a custom mode is inside the camera:
- Assign > Set (facade entry 18, `0x60b8764c`) -> `0x60bb50b5(d0 = 0..4)`: `0x60bb64c4` turns 0..4 into the mode
  code (53..56, 63), then photo `0x603f07aa` / movie `0x603f0d50`. The table at `0x6035f530` (8-byte rows {u16 code,
  u8 kind (0 photo, 1 movie), u8 bank, ...}, ends at code 0) maps mode code + kind to a **bank**: P/A/S/M/B bank 0,
  photo C1..C5 banks 1..5, **movie C1..C5 banks 6..10**, video / S&Q (code 10) none.
- The bank copy (`0x603fe05d` -> `0x603fe0fc` -> `0x60405a22`) walks the photo list (1507 setting ids, table
  `0x605ff36c`) or the movie list (1143 ids, `0x605fff32`), chosen by byte 7 of the bank's record, and stores each
  value with `0x6041980b(id, bank)`: item `bank * 2256 + id` of store 0x8b64 (4-byte items; pointer at `0x62a90f40`).
  `0x60405c12` accepts banks 1..10 only.
- Bank records: 10 B each at `0x606216ec` (bank 0..10: {u16 bank, u16 3000 + bank, u16 Save Settings id (1880..1883,
  2176 for C5, 2177..2181 movie), u8, u8 kind, u16}). The table is followed at once by other data (`000CALIB`).
- So **there are no spare banks**: a real C6 / C7 means a bigger store (two more 2256-item banks, ~18 KB in RAM and in
  the saved settings image M, whose free tail our own records already use), a moved and longer bank table, a longer
  mode table, and every five-entry list in the menus (Assign, Recall, Save Settings, names, the mode icon). Not
  attempted; high risk (the camera's saved settings).
- **The movie banks 6..10 already exist and are saved.** With the switch's video / S&Q positions taken for photos,
  movie custom modes could no longer be reached, so banks 6 and 7 could in principle serve as photo C6 / C7 (their
  record's kind byte says which list is copied). Untried: whether the photo list fits the movie banks' saved part,
  and how C6 / C7 would be assigned (no menu lists them).
