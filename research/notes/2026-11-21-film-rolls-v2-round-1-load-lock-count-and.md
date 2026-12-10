---
date: 2026-11-21
status: emulator
areas: [film-rolls]
branch: feature/film-rolls-2
seq: 234
---

## Film Rolls v2, round 1: load, lock, count and rewind a roll (2026-11-21; emulator only, camera test pending; branch feature/film-rolls-2)
Owner (2026-11-21, reopened after r1..r3 on v0.29.x, `feature/film-rolls`): a roll you load, shoot and rewind, as strict
as a real roll ("you can't peek at film"); it lives with the SD card ("our main cad doesn't get affected by this if you
switch to a new sd card"); frames left where the camera shows its shots left (mock-up 2a); rewind by turning a dial,
"easy and not cumbersome". Playback locked until the rewind: round 2. Ideas from OMKit (necrostaz/omkit, OM-5 II,
Apache-2.0 / CC BY 4.0; read only, nothing taken): its film cassette pictures, for a later round.
- **Built on v0.40.3-beta3** (5a74a60; this checkout rebuilt it byte for byte, 8614c121). VERSION "v0.40.3-r1".
- **Card switch:** only a card with `OM3MOD/FILMROLL.TXT` (any content) has Film Rolls: `rl_hp` opens it once per
  power-on at the first shutter event with the films in, behind the debug log's card gate (`hl_ok`), as DEBUG.TXT.
  Without it the row reads "off", nothing loads, nothing locks. Card swap within a power-on: not looked at again.
- **The row** "Film Roll", last in Picture Mode on COLOR 1-4: item `RL_IT` 5375 (it_tab 33 entries), class 18, bars
  `RLB` 0x7eb8 + k (row 11, after FRB), strings 0x7fa0.. (`rl_str`, per-id buffers; the camera asks several before it
  draws). Before the first photo its values are None / 24 / 36 / 72 (the length; free to change); with frames shot
  they are the rewind's 13 steps (0 "Roll", 1..11, 12 out), forward only. The row's count is dynamic (`rl_rcnt`).
  om-emu: the title for value 0 shows the row's own title ("Film Roll"), not our value text, so the film / ISO of a
  roll is not on screen yet (the debug log has it).
- **Starting:** each half-press with a roll loaded and nothing shot notes the film and ISO now (`rl_arms`; ISO Auto is
  set to ISO 400 = setting 6 value 1792 through the manager); the first photo (`ex_hook` -> `rl_shot`) starts the roll
  with them. **Lock** (photo modes, after the first photo): `sx_set` 901 / 6 -> `rl_lk` rewrites to the roll's film /
  ISO; `rc_go` -> `rl_fix` (ISO, family 897 = 901, film via cm_load, after cm_go); a half-press that finds another film
  asks rc_go (rc_pend). Video is free (no count: rc_in +24 is 0 here in every mode, so the count's video test is that
  code; the screen uses the updater's movie flag, (2116, this) as Screen Info).
- **Counter on the screen:** `screeninfo.s` si_upd's end jumps to `rl_upd`: var 34 +8 = frames left when the field is
  shown (+12), on a photo screen, after the films load. om-emu: 36 after loading 36, 33 after three (rl_shot called),
  none in video.
- **Record** 'OM3F' at M + 0x3C800 (20 B: roll, film, frames shot, ISO, rewind steps; after Screen Info's 'OM3I' at
  +0x3C000, 40 B), written as cm_wr writes at the row and at half-presses. Older firmware ignores it.
- **Room:** ext11 / ext12 / ext14 were full: `st_get` (290 B) moved from .ext11, `ex_hook` from .ext12, `lg_rzn` from
  .ext14, all to .ext15 (all section 6, loaded together before the camera application runs); one `bne st_stk` became a
  long jump. ext15 ~8 KB used of 136 KB.
- **om-emu (out-rl3/rl4):** row and strings; loading, ISO Auto -> 400; three photos (rl_shot via ncall) -> 33 on the
  screen; film strip pick refused 5 times with frames shot; kept over a power-off; rewind 12 steps -> roll out, film
  free again; no card file -> off; video: no number, no count; back in photo 22 (24 - 2).
- **Tests:** film-roll-off-without-its-card-file, film-roll-length-free-until-the-first-photo,
  film-roll-locks-the-film-and-rewinds (a roll poked into RAM: om-emu takes no photo), film-roll-waits-for-the-first-look
  (watch: none of rl_hp / rl_ld / rl_wr / rl_iset / rl_arms / rl_fix / rl_row / rl_shot before cm_go).
- **Camera only:** real photos, bursts and RAW+JPEG counting once each (ex_hook per frame?), the ISO lock against the
  camera's ISO controls (om-emu: not driven), the Creative Dial and custom modes with a roll, the viewfinder, the
  number on the camera's own screen, start-ups.
- **cad's review (2026-11-21): cleared.** Its rebuild of f61103b matches. Its suite run: 140 pass, the one FAIL is
  `static:changed-bytes` (entry 25 of the row-switch tables, as RZ's row; hooks.json waits for the owner's OK). Its
  emu-coverage checks pass, but they ran on a card without FILMROLL.TXT, so no roll was loaded. Camera risk to watch:
  with a roll in, `rl_fix` makes manager writes (ISO, 897, cm_load) inside rc_go, which also runs from sx_set's 1440
  (the camera's own mode change): the timing class of #99's restarts (fix99-1/2). If the camera restarts at a C mode /
  mode-dial change with a roll in, move the put-back to the half-press (as fix99-5).
