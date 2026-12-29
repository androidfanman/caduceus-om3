---
date: 2026-12-29
status: emulator
areas: [video, tone-colour, stock-reuse]
branch: fix/films-out-of-video
stock-index: none
---

## Films kept out of video and S&Q, and the photo film kept through a visit there (#283)

**Problem (main at 0e7de6db, om-emu):** photo and video share the settings of COLOR 1-4 and the choice of picture mode
(the camera's own behavior), and a film lies over one COLOR. So Picture Mode in video listed FILM 1-20, and a COLOR picked
there kept the settings of the film on it. FILM 6 in photo, FILM 7 picked in video, restart: photo said FILM 6 with
FILM 7's values, and the next film change saved them as FILM 6's own changes, for good. Turning through the list was
enough.

**What it does now:**
- In video and S&Q the Picture Mode list and the control panel's dial step have COLOR 1-4 only, and no film name is
  shown (`fl_get`, `fl_sel`, `fl_film` read `UI_PSW`).
- A COLOR picked there gets its own settings (`vf_set`, from `fl_set`). So does the COLOR shown when Picture Mode opens
  (`vf_open`, from `gx_map`): OK on the COLOR already chosen sets nothing, so our code cannot see that pick. The rows then
  edit the COLOR, not the film. Its own changes made in video are saved as its own on leaving (`vf_close`).
- Before the first setting changes, the film is saved with its changes in the P group's copy (`vf_kp`: `ss_put`, `ss_wr`),
  and the COLOR is marked in the custom-mode record (`CM_VF`, byte 45 of 'OM3C', 0 before).
- The next photo look enters the P group again from that copy (`vf_back`) and `rc_put` writes the marked COLORs' films
  back (`vf_mk`). The mark is then cleared. A marked COLOR is never saved into its film (`vf_gd`).
- The Creative Dial position keeps its photo choice (`dm_rec`), and a turn of it in video sets no film (`43:` in sx_set).

**Writes (#53):** none of ours at the switch to video or at a half-press there. om-emu counts 0 runs of `fl_sw`, `rc_put`,
`pf_put1`, `ss_put` and `cm_wr` there, and as many settings-manager calls as main. Opening Picture Mode in video, with a
film on the COLOR shown, does write up to 18 settings at that moment. **Whether live view stays free of the #53 freeze
there is camera-only: om-emu cannot show that freeze.**

**Power lost:** the camera saves its settings and our records together, at its own moments. Three cuts in om-emu (in
the open list, after a pick there, back at the shooting screen) all start again with the film and its changes.

**Checked (emulator):** 12 new tests, all caught on main. C1 with a film of its own, the Creative
Dial, Color Mix, a film with its own WB, S&Q, five visits over two power-ons, Picture Mode opened right after switch-on.

**Size:** 976 bytes: 832 in `.ext12`, 144 in `.ext11` (544 left there). No new hook.

**Limits:**
- With a film on for photos, a clip has the film's basic settings until Picture Mode is opened or a COLOR is picked in
  video.
- When the last photo mode was C1..C5 and video is used on P / A / S / M / B, our code still holds the custom mode's
  films, so a COLOR picked there keeps the film's settings (`vf_is` answers 0). The film itself is not changed by the
  pick. Using a photo mode P / A / S / M / B once ends it.
- After a restart in photo mode the film's settings are back from the first half-press on, not before.

**Seen on the way, on main too and not changed here:** Assign in the *movie* Custom Mode menu also gives the *photo*
custom mode of that number the films in use, because both menus call the same facade entry (`cm_asg`).

**Camera, 2026-12-29, on 0.42-vf1 (main + the fixes for #281 and #283), SD card version.** The owner's words: "that all
looks good". They did not name single steps. The header stays `emulator` because of what the log shows:
- 0.42-vf1 ran, with one start and no restart in the loader's log. The last log entry is at 99 s, after 36 half-press and
  release events and one switch from photo to video, with no warning. No photo was taken.
- FILM 1 was on COLOR 1 the whole time and was loaded from the camera's memory. Up to the last entry nothing had marked or
  put back a film (`films-put-back: count=0`, `waiting=no`). In om-emu, opening Picture Mode in video or one dial step on
  the panel gives `COLOR 1` and `waiting=yes` in this log. So the log shows **no Picture Mode opened and no COLOR picked in
  video**, and no film brought back.
- **Still open on the camera:** whether live view stays free of the #53 freeze when Picture Mode opens in video, the film's
  return, and its return after a restart.

**The log's `wb-star` line in video:** `fl_film` answers "no film" there, so the line gives the film's shift as 0 and
`changed=yes` for a film with a shift of its own (seen on the camera: set G-M -1, film G-M 0). Only the log line is wrong:
the film's record is not touched, and in photo mode the line is right again (om-emu, a film with A-B -5).
