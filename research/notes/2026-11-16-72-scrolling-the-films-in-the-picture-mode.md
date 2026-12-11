---
date: 2026-11-16
status: camera-tested
areas: [films, menus, start-up, bugs]
issues: [72]
seq: 102
---

## #72: scrolling the films in the Picture Mode list reboots the camera (2026-11-16..17; cause found, fix v0.30.4 test 4)
- Report (crombach, #72; owner: "trying to track down this bug for ages"): holding the arrow (or pressing it fast)
  through the films in the Picture Mode list reboots the camera, every time, on v0.30.3. Earlier sightings: the reboot
  on v0.30 test 12 and "reboot when resetting many films before a half-press" (above). om-emu never reboots.
- Camera tests (owner, 2026-11-16; full record on `try/v0.31a`, probe builds on `experiment/72-probes` and
  `experiment/72-probes-cd`): v0.30.3, slow scrolling: no reboot; COLOR 1 <-> COLOR 2 fast: none; **FILM 1 <-> FILM 2
  fast: reboot in about 10 s**. Probes, each one part of a film step off: A (no settings writes) rebooted; B (no cell
  redraws) rebooted later; C (a pick only notes the look: no load, WB, capture) rebooted; **E (the films' list cells
  given the camera's own COLOR 1 picture) did not**; F (our picture lookup `fl_ic` runs, then answers the camera's own
  picture) rebooted. So: the work `fl_ic` does when the camera asks for a film's picture.
- What it does (code, om-emu counts): for the film on its COLOR (the one just picked), `fl_fch` -> `fl_live` reads
  COLOR k's 18 settings through `fl_isdef` (about 67 checks per step) and compares curves and the slot, at every redraw
  of the list (about 3 per film step; 0 for a COLOR step, whose film neighbours are not on their COLOR). All in the GUI
  task (om-emu task ids), so not two tasks at once; analysis: the time spent inside the picture lookup while the
  screen is drawn, at the speed of a held arrow, is what the camera does not survive (om-emu has no such limit).
  Also seen (om-emu): one 28-byte Rhapsody event (`rhapsody/oxf/itronos.h` line 191) per settings-manager write, about
  20 per film step; not the cause (probe E kept them).
- **Fix (v0.30.4 test 1, branch `fix/72-film-switch` from v0.30.3):** `fl_lv`, per COLOR k the film's '*' (0 not
  known, 1 no, 2 yes). A pick (`fl_set`, after `fl_sw` loaded the film's saved changes or the film as built) sets it
  from the saved changes (`fl_fsv`, `fl_fch`'s own compare for a film not on its COLOR: memory only). `fl_fch` answers
  it; `fl_live` only when not known, once. Cleared (not known) by any load into COLOR k (`pf_put1`: mode changes, resets)
  and any edit (`sl_set` for every setting but 901 / 897 / 162 / 1440 / 2148, `s_dirty2`, `e_rst`, the curves page's
  edit and `cv_dty`). Debug log, NOW: "Film '*' read from the camera's settings for the list this power-on: N".
- om-emu: test `film-switching-reads-no-settings-for-the-star` (FILM 1 <-> FILM 2 six times, Tone Balance +1 on
  FILM 2, away and back): the '*' through `fl_fch` 0, then 1, then 1 (`expect:fch`, a new driver token), the count 2
  (both after the edit). v0.30.3 has no count line (caught).

- **Camera (owner, 2026-11-16): v0.30.4 test 1 still rebooted, "after about 30ish seconds"** (v0.30.3: about 10 s).
  Better, not fixed. Model (analysis): a film step's work is longer than the arrow's repeat, so something queues up
  until it overflows; the more work per step, the sooner. COLOR steps and probe E stay under it. Next: om-emu
  instruction counts per step for each build, and cut a film step below probe E's.
- om-emu measurements after test 1 (driver tokens `insns:` with INSNSTATS, SPWATCH, `peek:`): instructions per FILM 1
  <-> FILM 2 step about 18.7 M on v0.30.3, E, F and test 1 alike (E and F differ by about 25 k; C 11.9 M; a COLOR step
  13.4 M): **not the amount of work**. The GUI task (t168, 16 KB stack, 0x62458710..0x6245c710) goes at most about 8 KB
  deep, our picture code about 1.5 KB: **no stack overflow**. The camera's picture table (*(0x60379740)) holds ids up to
  about 16300; ours are 32656.. (IC_FM0 / IC_FL0), past its end (answered only by our ic_get hook, as far as the code
  shows: the table pointer is read only by ic_get).
- Probe G (73632d1, `5d31c7a8…`, camera test pending): our ids in the list, ic_get answers the camera's COLOR 1 picture
  for them at once (no fl_ic). Reboot -> the ids; none -> our picture code.
- **Camera (owner, 2026-11-16): probe G rebooted** in about 20 s (our film picture ids, answered at once with the
  camera's own picture, none of our picture code). With probe E (the camera's own ids) no reboot. **So the cause is our
  picture ids (32656..32707, past the camera's ~16300).** Some camera code keeps something per picture id; ours fall
  outside it. Fix: give the films' list pictures ids inside the camera's range.
- Which camera code minds the ids is not found: in om-emu our ids reach only ic_get (from 0x6128ac1b, which passes
  the slot on to 0x610db07a, no id) and none of the camera's other per-id lookups (0x610f5628 / 37 / 50). The
  difference E / G is only the ids in the list's entries (`fl_l1` / `fl_l2`). The left cells' ids (IC_FL0 + j) are
  asked for only when a film is selected (om-emu: none when switching COLORs), which fits FILM <-> FILM rebooting and
  COLOR <-> COLOR not. The camera's picture table: 16298 entries; 9381 of them point to one blank placeholder
  (0xa4693d78), the longest run 7736..8277.
- **Fix (v0.30.4 test 2 = test 1 + this):** IC_FM0 = 7800, IC_FL0 = 7820 (were 0x7f90 / 0x7fb0), inside that run.
  The list looks the same (om-emu screen). Test `film-list-pictures-use-the-cameras-ids` (the list entries' ids).
  Our other picture ids (0x7f60.., IC_BK.., DG0, AR_IC0) are past the table too; they are not in the films' list and
  did not reboot COLOR switching (left as they are).
- **Camera (owner, 2026-11-16): v0.30.4 test 2 still rebooted, after 50 s (timed).** Times so far for FILM 1 <-> FILM 2
  fast (estimates before this one): v0.30.3 ~10 s, probe C ~15 s, G ~20 s, test 1 ~30 s, test 2 50 s; **probe E
  was tested only 30 s** ("no reboot"), so it may only be later, not gone. COLOR 1 <-> COLOR 2 fast: none in 60 s;
  films slowly: none in 3-4 min. So every change made it come later, none removed it: something builds up with each
  fast film step and drains when slow (analysis). Next: probe E for 2 minutes, timed; if it reboots too, the picture
  ids are not the cause, and the fix is to not load a film's settings on every list step while the arrow is held
  (load it when the stepping pauses) - a behaviour change, the owner's call.
- **Camera (owner, 2026-11-17): probe E retest, FILM 1 <-> FILM 2 fast, timed: rebooted at 1 min 8 s.** So the picture
  ids are not the cause either (the "So the cause is our picture ids" line above is wrong: E's 30 s run was too
  short). Times now: v0.30.3 ~10 s, C ~15 s, G ~20 s, test 1 ~30 s, test 2 50 s, E 68 s (one run each, human tapping,
  so rough). Every probe delays it, none removes it. Probe C (no film loading at all, our ids) still rebooted at ~15 s,
  so the plan above (load a film only when the stepping pauses) is not expected to fix it alone (analysis).
  The debug log is from the half-press before the test (written at shutter events only): nothing about the reboot.
- Open: COLOR 1 <-> COLOR 2 fast was tested only 60 s, shorter than E's 68 s, so it does not yet show that the
  camera's own list survives. Next (no build needed): COLOR 1 <-> COLOR 2 fast for 3 minutes, timed. A reboot there
  means the camera's own list fails under fast stepping and our film steps only reach it sooner; none means our film
  steps leave something behind each time.
- **Camera (owner, 2026-11-17): COLOR 1 <-> COLOR 2 fast for 3 minutes (on probe E): no reboot.** So the camera's own
  list holds up under fast stepping; our film steps leave something behind each time, and both parts add to it:
  the film load (probe C, none: ~15 s) and our list pictures (probe E, the camera's own: 68 s) (analysis).
- **Probe H** (5e8dba1 on `experiment/72-probe-h`, `74cc3659…`): v0.30.4 test 2, but a film / COLOR pick in the list
  only notes the look (probe C's change: no capture, load, WB, '*'). om-emu: starts, picks, half-press keeps the pick;
  `film-switching-reads-no-settings-for-the-star` fails by design (no '*' at the pick: one read later, then cached).
- **Camera (owner, 2026-11-17): probe H rebooted at 13 s** (FILM 1 <-> FILM 2 fast, timed); test 2 with the loading
  rebooted at 50 s. So taking the film loading out did not help: it is not the cause, and it may even slow the
  stepping enough to make the reboot later. Analysis: the times may be largely random (a crash with some chance per
  fast step, not a fill-up), so one run per build cannot rank the probes; only "reboots" / "no reboot in 3 min" is
  solid. Solid so far: fast film steps reboot on every build; fast COLOR steps (3 min) and slow film steps (3-4 min)
  do not.
- What a FILM 1 <-> FILM 2 step does that a COLOR step never does (analysis): the list hands the camera the same
  picture mode again (COLOR 1 -> COLOR 1), which the stock list never does (every stock entry is its own mode). Probe H
  leaves almost nothing else of ours in a step except our list pictures. Next (no build): on probe H, FILM 5 <-> FILM 6
  fast for 3 min (FILM 5 is on COLOR 1, FILM 6 on COLOR 2, so the camera's mode changes each step, as with COLOR
  steps). No reboot -> the repeated same mode is the cause; reboot -> our list pictures. Then FILM 1 <-> FILM 2 again
  on H, timed, to see how much the time varies.
- **Camera (owner, 2026-11-17), probe H, no reflash: FILM 5 <-> FILM 6 fast for 3 min: no reboot. FILM 1 <-> FILM 2
  fast: reboot at 30 s** (13 s on the first run: the time varies a lot run to run). Both use our list pictures and
  neither loads the film, so **the cause is handing the camera the same picture mode again (COLOR 1 -> COLOR 1) at
  speed**: a step between two films on the same COLOR. A step that changes the mode (COLOR <-> COLOR, FILM 5 <-> 6)
  holds. Camera-tested on probe H; why the camera minds is not known (analysis next).
- Why (analysis, disassembly): the settings manager (0x60bb528f) runs, for 111 / 897..901 / 988, 0x6041b019(111, 0)
  before the write and 0x6041b0bd(111, 0) after it, with no same-value check; it always returns 1. fl_set handed it
  901 = COLOR k on every film pick, also when the camera was on COLOR k already.
- **v0.30.4 test 3** (72a95f4 on `fix/72-film-switch`, `b29daec0…`): test 2 + fl_set returns 1 as the manager does
  (`ret [d2,d3,a2,a3],68`), without calling it, when the look on COLOR k changed and sget(901) is COLOR k already.
  No look change (the camera's own 901 at a half-press): the manager as before. om-emu: all 29 pass; new test
  `film-step-on-one-color-sets-no-picture-mode` (driver tokens count: / expect:count:): 0 manager 901 calls in 12
  FILM 1 <-> 2 steps, 1 at FILM 5 -> 6; on test 2: "12, not 0" (caught). List and shooting screens pixel-identical
  to test 2 at seven points (FILM 2/1/2/3/6, shooting screen, after a half-press). Not known: whether live view
  follows a film on the same COLOR without the manager's 111 steps (om-emu shows no live view look): camera test.
- **Camera (owner, 2026-11-17): v0.30.4 test 3 rebooted at 11 s** (FILM 1 <-> FILM 2 fast). So the manager's call with
  the same 901 is not the cause either (om-emu: test 3 makes none in those steps; assumed the camera takes the same
  path). What still holds on the camera: every fast test between films on one COLOR rebooted (all builds); fast steps
  that change the COLOR never did (COLOR 1 <-> 2, 3 min; FILM 5 <-> 6 on probe H, 3 min). Analysis: a change of
  picture mode makes the camera do its own (slower) mode change, which may pace the list; steps on one COLOR are
  quicker and something of ours or the camera's list fails at that pace. Not proven.
- Owner's idea (2026-11-17): put adjacent films on different COLORs (FILM 1 on COLOR 1, FILM 2 on COLOR 2, ...), so
  every list step changes the COLOR, as the steps that held. Untested with film loading (probe H loaded nothing, and
  FILM 5 <-> 6 back and forth loads nothing after the first two steps).
- **Probe I** (045fe5e on `experiment/72-probe-i`, `b78037e5…`): test 3 with the list's films (fl_rec, fl_l0..2) in
  the order j = 0,5,10,15,1,6,11,16,...,4,9,14,19 (COLOR 1-4, then FILM 1, 6, 11, 16, 2, ...), so each step between
  films changes the COLOR; storage and film numbers as before. om-emu: starts; the list shows that order (screen); 12
  FILM 1 <-> FILM 6 steps make 12 manager 901 calls (each a change of COLOR). Eleven tests fail only on the step counts
  (they land on FILM 6 / another COLOR). Camera test pending: FILM 1 <-> 6 fast 3 min, the arrow held 2 min.
- **Camera (owner, 2026-11-17), probe I: FILM 1 <-> FILM 6 fast 3 min: no reboot; the arrow held through all films:
  reboot at 11 s.** So the order alone does not fix it: holding the arrow still changes a COLOR's film at every step.
  The pattern over every camera run: a reboot whenever a COLOR's film (P+LIDX+k) changes many times a second (also
  in probe H, where that byte was all a pick changed); none when fast steps leave each COLOR's film as it is (COLOR
  1 <-> 2; FILM 5 <-> 6 and FILM 1 <-> 6 back and forth: after the first two steps each COLOR keeps its film).
- What reacts to P+LIDX (analysis): since v0.30 (fcfdb7e, el_pk), sx_set marks every 901 write, and at the next GUI
  event cm_hp keeps the group's record: cm_save (LIDX, choice) -> cm_wr (cm_ram into M at CM_C and CM_U, UB_DIRTY)
  and ss_hp -> ss_put / ss_wr (the per-mode set's slots and looks, written when changed). The earlier reboot reports
  in #72 (v0.30 test 12, resetting many films before a half-press) are from the same release. om-emu, 12 FILM 1 <-> 2
  steps on test 3: cm_hp 12 times (cm_wr 0 there: the emulator's group may not hold; the owner's P/A/S/M/B keeps).
- **Probe J** (b7ca60c on `experiment/72-probe-j`, `4d36c6e1…`): test 3 without el_pk (cm_hp at shutter events only, as
  before v0.30). om-emu: 28 / 29; `film-kept-with-no-half-press-after-pick` fails (the behaviour el_pk added); cm_hp
  0 times in the same 12 steps. Camera test pending: FILM 1 <-> 2 fast 3 min, the arrow held 2 min.
- **Camera (owner, 2026-11-17): probe J: FILM 1 <-> FILM 2 fast 3 min and the arrow held 3 min: no reboot either way.**
  **Cause found (camera-tested):** the group's record keep (cm_hp: cm_save / cm_wr / ss_hp) run at the GUI event after
  every picture-mode change (el_pk, since v0.30 fcfdb7e), many times a second when a COLOR's film changes at each
  step. Why the camera minds is not known (analysis: the record copies into M under LOCK, UB_DIRTY, racing the
  camera's own use of M). Tests 1-3 and probes A-I were not the cause. Fix: keep the record once on leaving the list.
- **The fix (v0.30.4 test 4, branch `fix/72-record-keep` from main, without tests 1-3 / probes, which were not the
  cause; their record stays on `fix/72-film-switch`):** gx_map holds el_pk while the Picture Mode list (GUI state
  0x0418, bytes 04 18) or the super control panel (0x0403: its dials step the films too, om-emu: cm_hp 8 times in 8
  dial steps on v0.30.3) stays open: no state change (d0 0) or one between those two. The record is kept once at
  the state change that closes them (OK, MENU, a half-press). om-emu: all 28 pass; new tests
  `film-list-keeps-the-record-once-as-it-closes` (v0.30.3: "18, not 0", caught) and
  `control-panel-dial-keeps-the-record-once-as-it-closes` (v0.30.3: "8, not 0", caught); driver tokens count: /
  expect:count: (`*` = any d0).
- Behaviour that differs from v0.30.3 (om-emu): a film picked in the list and the camera switched off **with the list
  still open** (no OK / MENU / half-press) comes back on the film from before (v0.30.3: the new one; as before v0.30).
  Leaving the list first, or a half-press, keeps it (`film-kept-with-no-half-press-after-pick` passes). The owner's
  call.
- **Camera-tested (owner, 2026-11-17): v0.30.4 test 4 (`0e5708ea…`): no reboot after 3 minutes; "looks good".** Debug
  log: nothing unusual. Next (owner): a test merge of PR #70 and PR #73 with this fix before pushing.
- **v0.30.4 test 5 (try/v0.30.4 086a0a2, `2b62b341…`): test 4 + PR #70 (c430a40) + PR #73 (d9cc857)**, merged as
  written; conflicts only where both sides added lines (NOTES, emu_test.py, session_ed1.mjs: kept both). om-emu: 32 /
  35. FAIL: PR #70's `color-wheel-dial-label-follows-the-page`, `color-wheel-saturation-guide-names-the-page`,
  `color-wheel-tone-readout-keeps-the-callers-a2` (label stream sizes: e.g. Lum 1108 here, 1092 expected; the guide
  4124, 4132 expected). Also on PR #70 alone. A build of PR #70 with Pillow **without raqm** passes all three: its
  expected sizes come from a build without raqm text layout; release builds use raqm (`research/setup.sh`).
- **Camera (owner, 2026-11-17): test 5 on the camera, card read:** debug log "nothing unusual" (57 shutter events, 35
  log writes, 8 shooting-mode changes). Six photos (P, A, S, M; FILM 1 with split toning, a curve and Glow): each
  shows the full look. The movie clip: no split toning, curve or Glow, but dark corners (the film's own camera
  settings, which PR #73 leaves to video, its note); the S&Q clip: stock. **Camera-tested (owner, 2026-11-17): #72 and the wheel
  labels "Both worked".** Test 5 is the v0.30.4 candidate (PR #70's three label-size tests still to settle).
- PR #70's three label-size tests now take the sizes from the drawing code (1e02ceb): pass with and without raqm.
- **v0.30.4 released locally (2026-11-17, owner: "lets make two new releases"; with PR #70 and PR #73 merged):** VERSION
  "v0.30.4 (#72 fix + PR #70 + #73; camera-tested)", 47 characters as test 5's (a first try at 51 characters moved the
  debug log's strings: 13,002 bytes apart). main.bin vs test 5: 48 bytes (the name, the code-block tag twice, the
  built-in GUIDES CRC). E1479999.BIN 2814bfde…c0e; patch.py --release v0.30.4 and the default make it; v0.30.3 still
  60b6d954…f546.
- **Owner: "push 30.4 as an alpha, not full release" (2026-11-17):** as v0.28-alpha and v0.29-beta, a GitHub pre-release
  from its branch (`try/v0.30.4`); main stays v0.30.3 (the local merge into main, never pushed, taken back). VERSION
  "v0.30.4-alpha (#72 fix, PR #70, PR #73; tested)", 47 characters: main.bin vs test 5 47 bytes. Folder
  `releases/v0.30.4-alpha`, E1479999.BIN 90a0325a…27bd (patch.py --release v0.30.4-alpha and its default).
- **Published (owner's OK, 2026-11-17):** branch `try/v0.30.4` pushed (6609deb); GitHub pre-release `v0.30.4-alpha` at
  6609deb with patch.json, LOOKS.BIN, CURVES.BIN, DEBUG.TXT, the photo code kit and SHA256SUMS; the latest release
  stays v0.30.3. PR #70 and PR #73 stay open (their commits are on the branch, not on main).
