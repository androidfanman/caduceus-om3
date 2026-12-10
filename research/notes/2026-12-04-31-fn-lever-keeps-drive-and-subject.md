---
date: 2026-12-04
status: emulator
areas: [buttons-dials, bugs]
issues: [31]
seq: 269
---

## 2026-12-04: #31 Fn lever keeps Drive and Subject Detection per position (research; emulator + analysis, no build)
Issue #31 (MoRkusReX): each Fn lever position keeps its own Drive and Subject Detection (e.g. position 1 = Pro Capture
SH2 + Birds, position 2 = Silent Sequential + Dogs & Cats), ideally chosen per setting. Branch `experiment/fn-lever-31`
(notes only). om-emu runs on a v0.41-beta7 build with a `lever:N` token (`s.switch_input('lever', N)`) added to a
scratch copy of `tools/emulator/sess7.mjs`. Nothing here was seen on a camera.
- **What the stock camera keeps per position (manual p.357-360):** Fn Lever Function Off / mode1 (dial functions,
  `Dial Function` per position) / mode2 (AF Mode, AF Target Mode, AF Target Point, each ticked in mode2's INFO list).
  Drive and Subject Detection are not in it, and nothing in the firmware's focus "mode types" keeps them per lever:
  the focus controller's override layers are MF / PREMF / AFSET / LEVER / MFCLUTCH / SUBJECT_DETECT (its SDK usage
  text at 0x60e331dd); SUBJECT_DETECT is the layer that forces S-AF / C-AF while detection is on, not a per-lever bank.
  So the feature needs its own memory and its own writes (analysis).
- **Settings (correction to dl9's "Fn lever's state 534"):** 534 is the stills **Fn Lever Function** and 1326 the
  movie one (the handler prints 534's value as `MODE_LEVER_SWITCH_TYPE`; it reads 1326 when 0x610b6882 says movie).
  Values by the handler's switch: 7 = no effect at all (Off, analysis); 4 = clear + the focus bank swap (mode2: om-emu's
  saved state has 4 and the swap runs at each flip); 0 / 1 / 2 / 8 = clear only (mode1 among them: the dials read the
  position themselves); 3 / 5 / 6 = other bodies' modes (vtable +244 with 11 and 16). The lever's position is not a
  setting: interface slot 236 (-> 0x60af2e05), 0 = position 1, 1 = position 2; the handler keeps the last one at
  0x62b7f7d4 and the last function at 0x62b7f7d8. 15260 = Fn Lever / Power Lever (0 = Fn; else no flips reach this).
  Drive = **3265**, Subject Detection (stills) = **1712** (dl9's quick panel walk: the cell between AF Mode 289 and Flash
  16 is Subject Detection on the panel; om-emu). Value names of both: not mapped yet (dl9 camera log: drive 32 -> 30).
- **Where a flip is handled (om-emu, confirmed by trace):** the camera application's sub-app module LeverSwitch (names
  from its log strings): receiveChangeLeverSwitch 0x6108c3d9 -> checkChangeLeverSwitch 0x6108c445 (function and
  position against 0x62b7f7d8 / 0x62b7f7d4) -> **changeLeverSwitch 0x6108c62e** (d2 = 534 / 1326, d3 = position) ->
  clearLeverSwitchFunc 0x6108ca2a, for mode2 endCheckChangeFocusFunc 0x6108cb39 (the AF bank) and the focus
  controller's +488 (position) -> **0x6108c7a4** stores d2 / d3 and tells another object (+536). In om-emu each flip
  (1 -> 0 -> 1) ran 0x6108c62e exactly once, with d3 0 / 1 / 0; right after the bank swap the handler itself called the
  facade setter 0x61085d05 (`ar_setv`) for 679 and 680 (the same pair a mode-dial turn writes). So the stock lever
  path already writes settings through the very setter our Creative Dial code uses (camera-tested there). At power-on
  0x6108c445 runs too (from 0x61094617); with the lever where it was it calls nothing more. With the lever moved while
  off it would run 0x6108c62e during start-up (analysis): the moment the v0.27 dial-mode builds hung in (dr3..dr6).
- **Checked and not possible in om-emu:** the debugger's facade setter call hangs (`setv:` 534, 51 -> 3M steps, no
  change), and the getter hangs for 3265 / 289 (known from dl9), so a drive write and its effect could not be watched;
  the quick panel did not open reliably by script. om-emu takes no photos, so Pro Capture, Silent and live view are
  camera-only anyway.
- **Design that fits (analysis):**
  1. *Apply:* one hook at the end of changeLeverSwitch (0x6108c7a4, after the stock AF bank swap), stills only (the
     function read from 534), Fn Lever Function not Off: for each linked setting, if the position has a remembered
     value and the facade says it is selectable now (vtable +40, as `sl_sel`), `ar_setv(3265 / 1712, value)`. Same
     task and same setter as the stock writes there. Skip it until the first half-press after power-on (no settings
     write in start-up: the dr3..dr6 lesson); a lever moved while off is applied at that half-press instead.
  2. *Learn, like mode2:* in `sx_set` (our facade SetValue hook, which already sees the menus' and panel's writes),
     a write of 3265 / 1712 that is not our own is remembered for the position the lever is on now. Unknown: whether a
     custom mode's recall and Delete's Subject Detection toggle reach `sx_set` (C modes are known to use other paths
     for 897); C-mode values should not be learned.
  3. *Memory:* 4 values (2 settings x 2 positions) in a record in store M's tail (camera-tested to survive power-off,
     mp1 / f2), or 4 spare setting ids as the dial modes' 1958 / 1277 / 1275 / 1284.
  4. *Switch:* simplest a card file (as the other optional features) or LookLab; nicer but more GUI work: two more
     ticks "Drive" / "Subject Detection" in mode2's INFO list (the screen-info tick rows show the way). Owner's call.
- **Room:** one new hook (about 6 B at 0x6108c7a4, the stock `mov d2,(0x62b7f7d8)` redone in our code; it must be
  reviewed and added to `tools/test/hooks.json`), roughly 300-500 B of code in `.ext16` (section 4, ~295 KB free,
  camera-proven), a few dozen bytes in the `sx_set` path, 8-16 B in store M. No room problem.
- **Risks to test on the camera:** start-up with the lever moved while off (no lag / freeze); a drive change taking
  effect before the next half-press (Pro Capture's buffer starts at the half-press; Silent / ProCap change live view);
  drive values the mode refuses (High Res, Live ND / GND, bracketing, focus stacking) are skipped, not forced;
  Subject Detection on forces S-AF / C-AF (stock), so mode2's own AF Mode bank and ours must end in the right order;
  video untouched (1326 path ignored); C1..C4 recall wins until the next flip; Fn lever as power lever: nothing runs.
- **Cheapest first camera step:** a listening build: one debug-log line per flip (function, position) and per drive /
  subject-detection change (value, the position, whether `sx_set` saw it), no behaviour change. It names the values,
  shows which paths reach `sx_set`, and tells whether a flip during start-up happens.

### #31 listening build fl1 (2026-12-04; emulator only)
Owner: "Yes, listening build". `firmware/src/fnlever.s`, VERSION "v0.41-fl1 (...)": v0.41-beta7 + notes only, no
settings write.
- **Hook `.hook_fl` 0x6108c7a4** (6 B, stock `mov d2,(0x62b7f7d8)`, the end of changeLeverSwitch): `jmp fnl_g` (.ext1)
  redoes the store and, once section 6's ready bit is set, `fnl_flip` (.ext11) redoes the next store
  (`mov d3,(0x62b7f7d4)`), counts the flip and notes {function, position, the log's event number} in a ring of 32
  (`.ext16`, section 4's gap, data only), then back at 0x6108c7b0. Before section 6 is in: the stock stores only.
- **sx_set** notes every 3265 / 1712 write that reaches it ("drive set" / "subject set"); the summary compares sget of
  both with the last seen and notes a change that came another way ("drive now" / "subject now").
- **Log lines** (summary, after #91's): `#31 lever fn F, movie fn M, pos P, drive D, subject S, flips N` and
  `#31 events: | evE KIND VALUE posP ...` (up to 32).
- **om-emu:** om-emu leaves SEC_READY at 1 (section 1 only), so the tests poke 0x3ff first. Flips: om-emu's lever
  bit 1 = position 1, 0 = position 2; each flip noted once with the right position (36 flips -> the last 32 shown).
  Drive in the quick panel (Single -> silent single, ♥) went through SetValue: "drive set 30". **Subject Detection in
  the quick panel did not** (Off -> the motorsports icon: "subject now 1" at the next report): the panel writes it
  another way, so a "learn by use" feature needs another place to see it (to be confirmed on the camera).
- Tests: `fn-lever-flips-in-debug-log`, `fn-lever-drive-change-in-debug-log` (session_ed1.mjs gained `lever:N`).
  hooks.json: the hook added after review (RAM notes only, nothing before section 6) and the arrow-key list pointer
  0x6061a468 (moved by sx_set's 24 more bytes; an existing patch site).
- Space: .ext1 1668 / 1744, .ext11 65520 / 65536, .ext12 130912 / 131072, .ext16 1984 B.
- Package `fn-lever-listen-1` (not in the repo): E1479999.BIN 82962918…8dc9, GUIDES.BIN 9f0ca29c…3b63 (rebuilt from
  the commit: same).

### #31 fl1 on the camera (2026-12-04; camera-tested, one log)
The owner's OM-3 ran fl1 through the test steps; one debug log, written at shutter event 32, one power-on.
Summary line: `lever fn 4, movie fn 4, pos 2, drive 0, subject 6, flips 9`.
- **Fn Lever Function mode2 = 4** (534 and 1326): camera-tested.
- **Flips:** 9 noted, each once, positions alternating 2 / 1 as the lever moved; Drive and Subject Detection did not
  change at a flip (stock: one value for both positions). The hook at 0x6108c7a4 sees every flip: camera-tested.
- **Subject Detection does reach SetValue on the camera** ("subject set 0..6", every step as the owner scrolls through
  the choices), unlike om-emu's quick panel (`subject now`). So learn-by-use in sx_set works for both settings on the
  camera. Values 0..6; the names (likely 0 = Off, then the subjects in menu order) are for the owner to confirm.
- **Drive** also reaches SetValue at each scroll step: values seen 0, 11, 30, 32 (om-emu: 30 = ♥ silent single;
  the others to be named by the owner). The log's shutter table showed Drv 32 until the change to 0 at event 24.
- **A custom mode's recall does not go through SetValue:** at C5 (events 29-30) "drive now 30 / subject now 0"; back
  to A (event 32) "drive now 0 / subject now 6" (A's own values come back). A feature must leave C modes alone or
  re-apply after a recall.
- Exactly 32 notes printed (the ring's size): the earliest could have been dropped, but the "now" lines at event 2
  show no Drive / Subject write came before the first half-press.
- **Step 8 (lever moved while off, then switch on): the owner did it, start-up normal** (owner, 2026-12-04: "Yes,
  start-up normal"). The log holds only the earlier power-on (no log was written after that switch-on), so whether the
  lever routine runs at start-up for a lever moved while off is still not seen: a real feature must not write at
  start-up anyway (the start-up rule), and can apply at the first half-press.
- Log: `test-builds/2026-12-04-fn-lever-listen-1/camera/CADLOG-1.TXT` (not in the repo).

### #31 fl2: each Fn lever position keeps its own Drive and Subject Detection (2026-12-04; emulator only)
Owner: "Build the feature" (after fl1's camera log). `firmware/src/fnlever.s`, VERSION "v0.41-fl2 (...)", on fl1.
- **Learn:** every 3265 / 1712 write that reaches `sx_set` (camera fl1: the menus and the quick panel, both settings)
  is kept for the position now (0x62b7f7d4). Not our own put back (`fnl_self`), not with Fn Lever Function Off (534 = 7)
  or the lever as power lever (15260 != 0), and not before the first release after power-on (then only noted,
  `fnl_pre`, and learned at that release). A custom mode's recall does not reach `sx_set` (fl1): not learned.
- **Put back:** in the lever hook after the stock stores (`fnl_fl`): stills only (the handler's own movie check
  0x610b6882 = 1 skips), the same Off checks; for each setting kept for the new position (0xff = none) that differs
  from now (sget) and that the facade says is selectable (vtable +40 via `FNL_FAC` 0x60b8696a): `ar_setv`. A refused
  value is left (debug log "refused"). The hook's d2 is the lever's function **value** (4 = mode2), not 534 (fl1's log
  "flip fn 4"; fl2's first draft compared it with 534 and never put anything back).
- **Start-up:** nothing before the first release (`fnl_hp`, from lg_pr through `fnl_cm`, which takes cm_hp's call:
  `.ext13` is full to the byte). There: if the lever was flipped before it, or it is not where the record says it was
  last, the position's values are put back; else only what was set before it is learned. At a release, never while
  the button is held (Pro Capture's buffer starts at the half-press).
- **Memory:** record 'OM3L' 20 B at M + 0x3C400 (free: between 'OM3I' +0x3C000 40 B and the old 'OM3F' place +0x3C800):
  magic, u16 1, u16 20, CRC-32 of 12..19, Drive pos 1 / 2, Subject Detection pos 1 / 2, the position last seen. Read
  once (`fnl_rd`), written as `si_wr` (both aliases, UB_DIRTY; while UB_BUSY: `fnl_pend`, again at the next shutter
  event). Values > 254 are not kept.
- **Code:** all in `.ext16` (section 4's GX5 gap, now 4064 B: section 4 loaded to 0x60a90800, was 0x60a90000); `.ext1`
  only `fnl_g` (fl1's, gate 0x20 before the jump into .ext16). First code (not only data) in .ext16: the gap is
  camera-proven to load (GX5), code there not camera-run before this build. Calls to stock addresses go through
  `editor.ld` names: a `call` to a `.set` address assembled to a wrong target (om-emu crash at the first release).
- **Debug log:** fl1's lines plus `#31 kept: drive A / B, subject C / D, last pos P, live yes|no, put back N, record
  writes W`; events gain "drive / subject put back", "drive / subject refused", "live".
- **om-emu:** Drive on position 1 (30) and position 2 (11) in the quick panel, flip back to 1: "drive put back 30 pos1"
  (`fn-lever-puts-drive-back`); a new power-on (om-emu starts on position 2, the record says 1 = moved while off): at
  the first release "drive put back 11 pos2" from the record (`fn-lever-drive-kept-over-power-off`, S-NVRAM). fl1's
  two tests still pass. Full suite on 466973a: 221 pass, 0 FAIL. static: all pass (hook list unchanged from fl1). Subject Detection put back: camera only
  (om-emu's quick panel does not write it through SetValue).
- **Camera-only / open:** Pro Capture and Silent drives switched by a flip; Subject Detection's AF mode force after
  mode2's AF swap; C modes (the lever wins at a flip; a change made in a C mode is kept for that position);
  the first photo after a power-on with the lever moved while off, taken without a half-press first, has the old drive.

### #31 fl2 on the camera, and fl3 (2026-12-04)
- **fl2, camera-tested (owner: "the drive mode switch worked, however subject detection did not"):** the log holds the
  last power-on only (the lever moved while off): `kept: drive 30 / 32, subject 255 / 4, last pos 1`, at the first
  release "drive put back 30 pos1". So Drive per position works on the camera, also after a lever moved while off,
  with nothing odd at start-up reported. Subject Detection for position 1 was never kept (255): the change made there
  did not reach sx_set as a 1712 write (which way it was set is not in the log; fl1 had seen panel changes as
  SetValue), so nothing could be put back. Whether `ar_setv(1712)` is accepted is still not seen on the camera.
- **fl3** (VERSION "v0.41-fl3 (...)", commit b265e0c): `fnl_app` keeps the Drive and Subject Detection the camera has
  at a flip for the position being left (`fnl_lrn`: sget -> the record; "kept for the position left" in the log),
  then puts the new position's back. The first release after power-on does the same when the lever moved while off
  or was flipped before it (the camera keeps its values over power-off: they belong to the position last seen), unless
  Drive / Subject Detection was set before that release (left as set). `sx_set` no longer learns (only the notes).
- om-emu: new `fn-lever-puts-subject-detection-back` (om-emu's quick panel sets 1712 without SetValue, the kind of
  change fl2 missed): Subject Detection 6 on position 1, to 2 -> "subject put back 0 pos2", back -> "subject put back
  6 pos1"; `--without` fl2: caught. The drive tests now set Drive on position 1 only (position 2 keeps its own).
  static: all pass; full suite 222 pass, 0 FAIL. Section 4 loaded to 0x60a91000 (.ext16 4144 B).

### #31 fl3 on the camera (2026-12-04; camera-tested)
- **Owner: "that works well!!"**: Drive and Subject Detection come back per Fn lever position on the owner's OM-3.
- The log holds the last power-on only (one flip; "Look at: nothing unusual"): at the flip to position 2, "drive kept
  for the position left 30" / "subject kept for the position left 4" (position 1), "drive put back 32 pos2"
  (position 2's), then a Subject Detection change at position 2 ("subject set 5", a SetValue write: kept at the next
  flip). `kept: drive 30 / 32, subject 4 / 4`. The Subject Detection put backs of the earlier power-ons are not in
  this log; the owner saw them work.
- Not seen yet: refused values, C modes, movie, Fn Lever Function Off. Still always on (a switch per setting is the
  owner's call). Not in any beta; branch `experiment/fn-lever-31` (b265e0c), not pushed.

### #31 fl4: fl3 on Film ISO (2026-12-04; emulator only)
Owner: "rebuild it based on the ISO commit I just did for github" = `try/v0.41-beta7` dec057f (Film ISO, #130).
Merged (no rebase) into `experiment/fn-lever-31`: 287c51b, VERSION "v0.41-fl4 (...)". Only NOTES.md conflicted (both
added a section at the end: both kept). Film ISO fills `.ext12` (fl3's sx_set check 16 B too many): the check moved to
`fnl_sx` (.ext16), entered by a `jmp` from sx_set in its frame and back at `fnl_sxb` (.ext12 now 131072 / 131072).
hooks.json: the Delete menus' pointer words to dl_moks (0x61510880, 0x615108c8; build.py's Delete rows, released patch
sites) back to beta7's 5-byte runs: the pointer's low byte no longer matches stock now that the code moved. Film ISO's
M record 'OMPL' at +0x3CC00, ours at +0x3C400: apart. Full suite: 238 pass, 0 FAIL (16 film-iso, 5 fn-lever).
Package `fn-lever-4` (not in the repo): E1479999.BIN 07eb88d7…707a, GUIDES.BIN c81da07d…b891, ISOLOCK.BIN 436d2c4d…7ff7.

### #31 fl4 camera test (2026-12-05; camera-tested: two quirks)
Owner: after moving the lever while the camera was off, the position's own Drive / Subject Detection "doesn't always"
come back; and a flip needs a half-press before the right Drive / Subject Detection is "recognized". Log (the last
power-on only; camera started on position 2, the record said position 1):
- First release (ev1): live; the values then (drive 30, subject 5) kept for position 1; "drive put back 11 pos2",
  "subject put back 4 pos2". **No "set 11" / "set 4" note**: on fl2 / fl3 (camera) and in om-emu (fl3 and fl4) every
  put back is preceded by sx_set's "set" note, so here ar_setv never reached the camera's setter. At ev2 the camera
  still had drive 30, subject 5 ("now" notes): the put back did not take, but it was counted.
- The flips after that (ev12, ev14) kept 30 / 5 for each position left, so both positions ended at 30 / 5: the
  record lost position 2's own values. That is the "doesn't always switch" quirk; a put back that does not take
  spreads to the record at the next flip.
- Why ar_setv did nothing at that release: not known (analysis). The half-press quirk is not visible in this log
  (no flip had anything to put back). Before the first release after power-on, flips are only noted and applied at
  that release (the start-up rule), which looks like "needs a half-press".
- Next (fl5, proposed): after ar_setv, read the setting back; a put back that did not take is noted ("did not take")
  and tried again at the next shutter event, and the values are not kept for a position while its put back is still
  pending.

### #31 fl5: put backs read back, tried again, not kept while waiting (2026-12-05; emulator only)
Commits 6516daa, 9caaac7 (the section-7 gate in fnl_rt a short branch). Full suite 240 pass, 0 FAIL. fnl_one reads the setting back after ar_setv: equal -> "put back" (counted); else "did not take"
(kinds 'T' / 'U') and the setting's bit in fnl_pb. fnl_rt (from fnl_hp, at releases once live, stills, lever where the
record says) tries the waiting ones again, at most 4 times (fnl_pt). fnl_app keeps no value for a setting still
waiting on the position being left, then clears the wait for the new position's put backs. A set through sx_set not
ours ends that setting's wait. Debug log: "#31 kept: ... waiting BITS / TRIES". Emulator: the two new tests mark a wait
by a poke (`fnl_rk`, `fnl_pb`), since om-emu's camera always takes the write; why the camera ignored fl4's write at
the first release is still not known (camera only). Package `test-builds/2026-12-05-fn-lever-5` (not in the repo).

### #31 fl5 camera test (2026-12-05; camera-tested: Subject Detection not back after a lever move while off)
Owner: "if I switch while in the off position, it still doesnt return to the other subject detection". Log (the last
power-on, written at event 10):
- ev0: the camera's lever routine ran during start-up (after section 6's ready bit) for position 1: noted, nothing
  done (the start-up rule). fl4's log had no such note: there the start-up store came before the bit, by the stock path.
- ev1 (first release): position 2 kept the values then (32 / 4); position 1's 30 / 5 put back, **both read back
  right** ("set" notes, no "did not take"). ev2: flips to 2 and back to 1, both put back and read back right.
- **At the log write (ev10) the camera's lever store 0x62b7f7d4 says position 2, but no flip was noted after ev2**;
  the record says position 1, and Drive 30 / Subject 5 (position 1's) stayed. So the lever position changed by a path
  that does not pass our hook (end of changeLeverSwitch, 0x6108c7a4).
- Other stock writers of 0x62b7f7d4 (search of the main block, objdump): 0x6108c0e9 (with the function at
  0x6108c0ef), 0x6108c125 (function at 0x6108c117), 0x6108c171, 0x6108cd25; changeLeverSwitch's own 0x6108c7aa is the
  hooked one. Which one ran, and when (camera off / asleep / a menu open), is not known (analysis).
- Next (proposed fl6): at each release once live, compare 0x62b7f7d4 with the record's position; a difference is a
  flip not seen, handled there as a flip (keep for the position left, put back the new one's), noted "missed flip".

### #31 fl6: a lever move the hook missed, caught at the next release (2026-12-05; emulator only)
Owner (2026-12-05): the lever was moved **while the camera was off**. Reading of fl5's log with that (analysis): the
power switch's "off" did not end the power-on (the log's events go on, live stays), and the move reached 0x62b7f7d4 at
switch-on by one of the other stock writers, not changeLeverSwitch's end. Commit b0a400a: fnl_ms (from fnl_hp before
fnl_rt, at releases once live, stills, the Fn lever on) compares 0x62b7f7d4 with the record's position; a difference
is noted "missed flip fn F" and handled by fnl_app (keep for the position left, put back the new one's); the lever
line adds "missed N". Applied at the release after the move (not while the button is held), so the first half-press
after switching on still shows the old values until it is let go. Test `fn-lever-move-the-hook-missed-caught-at-a-release`
(the store poked to position 2 while om-emu's lever stays on 1): pass on fl6, caught on fl5.

### #31 fl6 camera log (2026-12-05; camera log, the owner's verdict pending)
The last power-on: lever moved while off from 2 to 1; at the first release Drive 30 / Subject 5 put back for position
1 and read back right (position 2 kept 32 / 4); lever, record and settings agree at the log; no missed move, nothing
waiting, nothing unusual. The missed-move catch did not have to act in this power-on.

### #31 fl7: the lever's settings at the end of start-up, no half-press (2026-12-05; emulator only)
Owner (2026-12-05, after fl6 worked: "it did"): "is there a way we can have to switch without the halfpress when the
camera comes on? It already works for the af in camera." Owner: "Yes, build fl7" (the start-up exception explained:
the moment the films and the #83 crop already use). Commits 605fb8e, 5773a72.
- gx_map (.ext11, after cr_el's block) calls `fnl_el` (.ext16) at every GUI state change. Gates as cr_el plus the
  switch: SECBITS 0x3ff, UI_PSW 2 (photo), cr_pho (a photo mode); then section 7 ready (in fnl_go / fnl_mv).
- Not live yet: `fnl_go` (also the first release's path, unchanged in what it does): live claimed under LOCK (the GUI
  and HLS_EVENT tasks could meet), "live 1" (start-up) or "live 0" (a release); the moved / flipped lever's values put
  back. After a start-up put back both settings wait (fnl_pb 3) so the first release reads them again and puts them
  back if the camera wrote its own after ours (crop83-2's lesson); a set not ours ends the wait.
- Live: `fnl_mv`, the missed-move check (fnl_ms at a release uses it too): the lever not where the record says is
  handled as a flip. This covers fl5's case, where the camera's "off" did not end the power-on.
- om-emu cannot boot in video (it sets the movie switch only after the GUI's first state change, as #83 found): the
  photo-only gate is tested by direct calls (`fn-lever-start-up-photo-only`: photo switch and P go on; movie switch,
  S&Q switch, a video code, section 10 not copied stop). Boot tests: `fn-lever-moved-while-off-put-back-at-start-up`
  (ev0 "live 1", put back before any shutter event; caught on fl6), `fn-lever-move-the-hook-missed-caught-at-a-screen-change`
  (caught at the menu opening, ev3; caught on fl6).
- Camera-only: start-up time and freezes with it (an ar_setv or two at the GUI's first state change, beside the films'
  and the crop's), a start-up in video, and whether the camera writes its own Drive / Subject after ours.

### #31 fl7 camera test (2026-12-05; camera-tested: works)
Owner: "it works great!" (the lever's Drive / Subject Detection back at switch-on with no half-press). Log, the last
power-on: "ev0 live 1" (live at the GUI's first state change), lever and record on position 1, nothing to put back,
nothing waiting, "nothing unusual". Our code at the first shutter event 164 ms (fl4 119, fl5 101, fl6 89): the lever
code did nothing there in this power-on; to watch, not explained (analysis). Not seen on the camera yet: a start-up in
video with the lever moved, C modes, Fn Lever Function Off. The feature is always on (a switch is the owner's call).

### #31 fl7 in video (2026-12-05; camera: Subject Detection not switched in video, as designed so far)
Owner: "the subject detection doesnt switch in video mode". As built (fl2 on), the feature is stills only: Drive 3265
and stills Subject Detection 1712, nothing in a movie mode (FNL_MOV, the start-up switch gate). Video has its own
Subject Detection setting, **not mapped yet** (analysis: the camera keeps separate stills / movie AF settings; the
lever's own mode2 swap in movie writes 679 / 680 as in stills). The log on the card (`fn-lever-7/camera/CADLOG-2.TXT`, not in the repo)
is a photo power-on (written at event 2, switch 2): lever moved while off, put back at start-up (Drive 30, Subject 6
for position 1), then "waiting 3 / 1": the first release's check counted a try but stopped at a gate before reading
the values (the camera's reads at that event: 534 read 0, several CAMERA items "-"); harmless, the values were right.
**Decided (owner, 2026-12-05): photo mode only** ("no thats fine. I just want to note it that it will only be for
photo mode"): the feature stays stills only; video Subject Detection is not added.
