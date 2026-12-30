---
date: 2026-12-29
status: camera-tested
areas: [custom-modes, films, video]
branch: claude/project-thread-dzi43o
stock-index: none
---

## The video Custom Mode menu no longer touches the photo custom modes' films (#285)

**Problem (main at 2e73bed6, om-emu):** the movie tab has a Custom Mode menu of its own, with its own C1..C5. Its Assign > Set,
Assign > Reset and Recall call the same facade entries (18, 19, 20) with the same slot 0..4 as the photo menu, and our
hooks `cm_asg`, `cm_rst` and `cm_rcl` took them for the photo ones:
- **Set and Reset in video or S&Q emptied the photo custom mode of that number:** its films and its Fn lever set. Photo C1 with
  FILM 1 reads `films="not assigned"` and lever 255s at the next photo start, and a turn to C1 gives FILM 5.
- **Recall in video, then photo without a restart:** P got the photo C1's films and Fn lever set. After a restart P has its
  own film (`cm_force` is not saved), but still the lever set.

**Why Set emptied it:** the video menu passes d1 = 1 where the photo menu passes 0, and `cm_rec` takes any d1 but 0 as Reset.

| Entry (d0 = 0, C1) | d1, photo | d1, video | d1, S&Q |
|---|---|---|---|
| 18 Assign > Set | 0 | 1 | 1 |
| 19 Assign > Reset | 0 | 1 | not measured |
| 20 Recall > Yes | 0 | 0 | not measured |

So d1 cannot tell the menus apart for Recall.

**Fix:** `cm_rec` and `cm_rcl` do our part only with the switch on photo (`UI_PSW` 2). The camera's own routine runs as before. The
switch is enough: with it on photo the movie tab's Custom Mode is greyed out ("This item cannot be selected"), and with it on
video or S&Q the photo tab's is greyed out (om-emu's screens). No new hook.

**The Fn lever's own check:** `fnl_as` asks `FNL_MOV` for movie mode, yet the lever set was cleared. `FNL_MOV` reads camera key
15209, which stays 0 in om-emu with the switch on video and on S&Q. What it reads on the camera is not known, so the camera
may have kept the lever set before. The new check comes first and does not depend on it.

**Menu:** movie tab > 1. Basic Settings/Image Quality > Custom Mode > C1 > Assign > Set or Reset. Recall asks Yes / No, on No.
C1 and C2 come named OM-Cinema1 and OM-Cinema2.

**Checked (emulator):** five new tests. Each counts one run of the camera's own routine, so a missed menu fails.

| Test | main | fix |
|---|---|---|
| `video-custom-mode-assign-keeps-the-photo-films` | caught | pass |
| `slow-quick-custom-mode-assign-keeps-the-photo-films` | caught | pass |
| `video-custom-mode-reset-keeps-the-photo-films` | caught | pass |
| `video-custom-mode-recall-keeps-the-photo-film` | caught | pass |
| `photo-custom-mode-reset-empties-its-films` (unchanged behavior) | pass | pass |

With the custom-mode, Fn lever, films-in-video and `static:*` tests: 77 pass, 0 known, 0 FAIL on the fix (these five included).
The full suite has not run. `static:hook-list` passes with no change to the list.

**Limit, the camera's own Recall:** photo and video share COLOR 1-4 and the picture mode chosen. Recall of a video C1 that was
never assigned sets them, and our films lie on them. One assigned with other settings should do the same (not run).
- With the fix, a Recall of the never-assigned video C1 and then photo without a restart: P is on COLOR 1 with FILM 5, not
  FILM 6, and FILM 5 and FILM 6 are marked changed (`films-changed: films="5, 6"`). The same after a restart.
- On main the same steps give P the photo C1's films, none marked changed. With a restart in between, main too marks FILM 5
  and 6 changed.
- A video C1 assigned with the settings in use changes nothing. Not fixed here.

**Camera, 2026-12-29, 0.42-ls1 (main + this fix + PR #273), SD card version.** The owner's words: "all tests passed". The steps:
photo C3 assigned with FILM 1, FILM 6 picked in P, video Custom Mode > C3 > Assign > Set, then photo. P shows FILM 6, C3 shows
FILM 1, also after a power-off. Emulator only: Reset and Recall in video, S&Q, and the Fn lever set.

**A warning in that log, not from this fix:** `reset-mismatch: count=14 last_set=C5 color=2 setting=979`, on a turn through C5 on the way
to C3 (C5 on Reset, FILM 3 and FILM 6). `ss_chk` found camera settings other than those noted when C5's set was made. It only logs.
This change runs only outside photo and only for the slot assigned (C3), so it does not reach C5's set. Guess, not tested: C5's note
is out of date, since older logs show C5 on Hold from 2026-11-26 to 2026-12-20 and on Reset since, with no turn to C5 logged after that.
The one older log with a count above 0 is from v0.29.5-dev (2026-11-15).
