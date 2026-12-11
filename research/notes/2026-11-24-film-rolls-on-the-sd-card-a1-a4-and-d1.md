---
date: 2026-11-24
status: emulator
areas: [film-rolls]
branch: feature/film-rolls-card
seq: 239
---

## Film Rolls on the SD card, A1-A4 and D1 (2026-11-24; emulator only, camera test pending; branch feature/film-rolls-card, uncommitted)
Owner (2026-11-24, while travelling): build Film Rolls so it lives on the SD card, from the newest build (v0.41-beta),
following `FILM-ROLLS-ROADMAP.md` (repo root of this branch); no commits, nothing on a camera or card by Claude.
- **Why the card is the only way now:** v0.41-beta's flashed tails are nearly full (.ext15 296 B free, .ext4 468) and
  GUIDES.BIN's code block is at its 16448 B malloc cap. r2b + r3's Film Rolls is ~8 KB.
- **The card file** `OM3MOD/FILMROLL/FILMROLL.BIN` (frblock.s, built by build.py `make_frblock`): r2b + r3's
  filmroll.s as a relocatable block, made as GUIDES.BIN's code block is (linked at two bases, every moving 32-bit field
  listed; its firmware symbols from p.elf's nm via --defsym; constants it adds together from `frsyms.inc`). Tag
  'F' + 3 bytes of the image's SHA-256 at `fc_tagref`: a file built for another firmware is refused (fc_st 6). 8,564 B.
- **The flashed part** (frcard.s): `fc_load` at the first shutter event that may read the card (lg_pr -> fc_hp,
  hl_ok's gates as the debug log): fopen / fseek / ftell / malloc / fread, the tag, `calls` entry 0 (relocate, fb_init:
  rl_on 1 and the row's option lists into its it_tab entry `fc_it`), then `fc_tab` = the block. Each stub (FRJ): fc_tab
  0 -> as stock. `fc_tab`, `fc_rcnt` / `fc_rval` (the row's count and value), `fc_lock` in .ext4 (section 4).
- **The row:** RL_IT **5374** (r2's 5375 is Split toning's now), bars RLB 0x7eb8 + k, strings 0x7fa0..0x7fc7, class 18;
  last in pm_list, counted by pm_color only while fc_tab is set. Two stock 32-entry row switches (0x61536b2c,
  0x61536c2c) had one slot left after the Split toning row: the Tone Balance row's cases (TB_IT, out of Picture Mode
  since p4) are no longer added, and RL_IT takes the slot. Its left column and switch cases (rl_lc, CHC rl_a..rl_f,
  lc_rl) stay flashed (.ext15), rl_tab / rl_title / the file name / the log string in .ext8.
- **Hooks:** as r2 / r3: .hook_rv 0x610cd5c4 (-> rl_vg in .ext4; var 34 -> the block's rl_vs), .hook_rel 0x60b0cdad
  (-> fc_rel -> rl_rel), plus D1's .hook_pk below. Call sites as r2b (lg_pr, rc_go, ex_hook, sx_set, gr_lc, st_get,
  sl_slot, SL_VAL, sl_gb, sl_cnt, sl_set0b, fl_isdef, lg_now, si_upd's end).
- **D1, no Playback during a roll (om-emu):** the Playback key reaches the camera application's key handler
  **0x610beb04** (on every key; om-emu WATCH: s1, play, menu, ok), which asks **0x61089d28** at 0x610beb1a and, when
  that says 1, its removal predicate **0x6108546c** ("isRemoveEventToDispOutputOffMenuOrPlaySubAppMdlKeyCtrl",
  `[d2,d3,a2,a3],40`, 1 = remove: the caller zeroes the event's code and its copy at (16,sp)). On the shooting screen
  0x61089d28 says 0, so the predicate never runs for Playback. **Hook .hook_pk at 0x610beb1a** (7 B `dd 0e b2 fc ff a0
  10`, `call 0x61089d28,[d2,a2],16`) -> `fc_pk` (.ext4): with `fc_lock` set (the block: a roll in with frames shot) a
  Playback event (0x01000022..25) is removed as the predicate's path does ((a0) and the caller's (16,sp) = (32,sp) here
  set to 0, d0 0); else a tail call to 0x61089d28. om-emu: `play` leaves the GUI on SS_COMMON/ID_ST_CA_REQ_DISP and the
  camera goes on (s1, menu); after the rewind `play` opens playback. The handler runs while the camera starts (S-CAMAPP
  start), so fc_pk must be in an early section: a first try in .ext15 crashed om-emu at start-up.
- **Pitfall found:** `jmp 0x61089d28` (a number) assembles as a PC displacement of that size, not a jump to it (an
  om-emu crash at 0xc1b194f5 in a throwaway experiment): name every stock target in editor.ld (`pk_gate`).
- **Tests (om-emu, all pass on fr2):** film-roll-off-without-its-card-file, film-roll-card-file-of-another-firmware-
  refused, film-roll-length-free-until-the-first-photo, film-roll-locks-the-film-and-rewinds, film-roll-shutter-stops-
  at-the-end-until-the-rewind, film-roll-waits-for-the-first-look (fc_open / fc_tagref after cm_go),
  film-roll-number-only-on-the-shooting-screen (direct calls at rl_vg), film-roll-no-playback-during-a-roll.
  emu_test: card files in sub-folders; the block's fields by name through fc_tab's pointer (frblock.json).
- **Camera-only:** everything a photo, a burst, the EVF, start-up lag or the real card's file system decides; Playback
  on a camera with photos. Package (private): `test-builds/2026-11-24-film-rolls-card-2` (v0.41-fr2).
- **B1 (owner, 2026-11-24: "the roll belongs to the card", "very little to nothing on the camera"):** the roll is no
  longer in M (r2's 'OM3F' record at M + 0x3C800 is not read or written: an old one from r1 / r2 on a camera is simply
  ignored). It is OM3MOD/FILMROLL/ROLL.BIN and its copy ROLL2.BIN, the same 20 B record (magic, version, length, CRC-32
  of 12..19, the roll), read once at the first shutter event (rl_ld -> rl_rd: ROLL.BIN, else ROLL2.BIN, else no roll).
  Written only by the debug log's writer task (lg_wk, #85's rule: a poll with the shutter button up and no shutter
  event since the last one): a call `fc_idle` there -> the block's rl_idle, when rl_dw is set: rl_dw cleared, a copy of
  rl_ram taken under LOCK, header and CRC, then both files (fopen "w", 20 B, fclose; fixed size, as the camera's "w"
  does not shorten a file). Without DEBUG.TXT there is no writer (lg_on 2): rl_hp makes it with lg_write's own lg_mkw
  from the second shutter event (lg_on known by then; never two). A shot marks rl_dw from the capture (RAM only).
  om-emu tests: film-roll-kept-on-the-card-not-in-the-camera (kept over a power-off; the same camera with a card that
  has no roll files: no roll), film-roll-torn-record-uses-its-copy, film-roll-written-without-the-debug-log.
  Camera-only: the write's time on a slow card, a power-off right after a shot (the last frame may not be written if
  the camera goes off within the writer's 100 ms poll).
- **D3 (owner, Q4: rewind "like our mockup"), version 1:** the key check moved into the card file (`fc_pk` in .ext4 is
  now only FRJ -> the block's `rl_key`, else `jmp pk_gate`). `fc_lock`: 0 no roll / nothing shot, 1 frames shot, 2 the
  roll's end (rl_sync, and rl_shot from the capture). rl_key: Playback (0x01000022..25) removed at 1 or 2; at 2 on the
  shooting screen (GUI 0x0801) OK (0x0100001a press / 1b release, om-emu) removed too, its press rewinds (rl_clr, as
  None on the row). Key codes seen at the hook (om-emu, WATCH after `mov (a0),d2`): OK 1a / 1b, MENU 1e / 1f, INFO
  2e / 2f, left 12 / 13, Playback 22 / 23 (Playback is removed in the menus too). Test film-roll-ok-rewinds-at-the-end
  (before the end OK opens the control panel, ID_ST_MENU_DTL_SCP; at the end it rewinds and the shutter is free).
- **D2 research (Image Review off during a roll, owner Q3):** the setting is not found yet. No "Rec View" text in the
  firmware image (the UI's strings are elsewhere); the firmware's own names: Shooting::getRecViewState / cancelRecview,
  OlyHfwOpeShoot::*RecView*, rec_view_exec; at a full press om-emu reads ~110 getter keys not read at the half-press.
- **Pitfalls met:** `movm` saves only d2 / d3 / a2 / a3 (not d0, d1, a0, a1); a call right after `movm [..],(sp)`
  overwrites the saved registers ((0,sp) is the call's); `movbu` / `movhu` into an address register is not allowed.
- **B3 (owner, Q6: "Yes, use a roll log"):** OM3MOD/FILMROLL/ROLLS.TXT, a line per finished roll ("Roll 001, FILM 15,
  ISO 400, 24 exp, 24 shot", CR LF). rl_clr notes a roll with frames shot (rl_ls: length, film, shot, ISO, number;
  rl_lw); the log writer task's rl_idle -> rl_log formats it (rl_aa / rl_dd, ASCII, its own buffers: rl_str runs in
  the GUI task), reads the file (to RL_LB 3072 B), drops the oldest lines while the new one would not fit, appends,
  pads with spaces to the old length (the camera's "w" does not shorten a file) and writes it back. The roll's number
  is the record's +19, counted up at each roll's first photo (rl_shot), kept over rewinds. Test
  film-roll-log-line-at-the-rewind (two rolls, two lines; the card file read back with card.mjs). Only the card file
  changed: the same flashed firmware as fr4. Not in it: the photos' file numbers (not traced).
