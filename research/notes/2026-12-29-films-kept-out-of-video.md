---
date: 2026-12-29
status: camera-tested
areas: [video, tone-colour, stock-reuse]
branch: fix/films-out-of-video
stock-index: none
---

## Films kept out of video and S&Q, and the photo film kept through a visit there (#283)

**Problem (main at 0e7de6db, om-emu, movie Picture Mode on Same as photo):** photo and video share the settings of COLOR 1-4 and the choice of picture mode
(the camera's own behavior), and a film lies over one COLOR. So Picture Mode in video listed FILM 1-20, and a COLOR picked
there kept the settings of the film on it. FILM 6 in photo, FILM 7 picked in video, restart: photo said FILM 6 with
FILM 7's values, and the next film change saved them as FILM 6's own changes, for good. Turning through the list was
enough.

**What it does now (with Same as photo; with a video preset nothing of ours runs, see below):**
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
`pf_put1`, `ss_put` and `cm_wr` there, and as many settings-manager calls as main. Opening Picture Mode in video, with Same as photo and a
film on the COLOR shown, does write up to 18 settings at that moment. **Whether live view stays free of the #53 freeze
there is camera-only: om-emu cannot show that freeze.** The third camera run below shows no sign of it.

**Power lost:** the camera saves its settings and our records together, at its own moments. Three cuts in om-emu (in
the open list, after a pick there, back at the shooting screen) all start again with the film and its changes.

**Checked (emulator):** 12 new tests, all caught on main. C1 with a film of its own, the Creative
Dial, Color Mix, a film with its own WB, S&Q, five visits over two power-ons, Picture Mode opened right after switch-on.

**Size:** 976 bytes: 832 in `.ext12`, 144 in `.ext11` (544 left there). No new hook.

**Limits:**
- With Same as photo and a film on for photos, a clip has the film's basic settings until Picture Mode is opened or a
  COLOR is picked in video.
- When the last photo mode was C1..C5 and video is used on P / A / S / M / B, our code still holds the custom mode's
  films, so a COLOR picked there keeps the film's settings (`vf_is` answers 0). The film itself is not changed by the
  pick. Using a photo mode P / A / S / M / B once ends it.
- After a restart in photo mode the film's settings are back from the first half-press on, not before.

**Seen on the way, on main too and not changed here:** Assign in the *movie* Custom Mode menu also clears the films and
the Fn lever set of the *photo* custom mode of that number, because both menus call the same facade entry (`cm_asg`).
Fixed in [#285](2026-12-29-video-custom-mode-assign.md).

**The camera's movie Picture Mode setting (om-emu, 2026-12-29):** video menu, page "2. Picture Mode/WB", first row. This
entry's COLOR 1-4 in video are there with **Same as photo** only (the photo camera icon, the emulator's start value).
- **Any other choice** (Cine1, Cine2, Flat, OM-Log400, HLG): Picture Mode and the panel's dial go through these presets.
  H.264 offers all but HLG, H.265 only OM-Log400 and HLG. From Same as photo, H.265 gave OM-Log400, and H.264 again gave
  Same as photo again.
- **With a preset our code does nothing there.** Counts are 0 for `vf_open`, `vf_set`, `vf_own`, `vf_close`, `vf_kp`, `fl_sw`,
  `rc_put`, `pf_put1`, `ss_put` and `cm_wr`, with Picture Mode opened and a preset picked, in H.264, H.265 and S&Q (S&Q in
  H.264 only). COLOR 1-4 and the photo film stay as they were. No guard is needed.
- The list's pictures are the same on the unmodified firmware, main and this branch (H.264 and H.265).
- **Its setting id is not known.** Ids 800 to 3799 were compared by the getter. 1909 and 1910 change too, but only with the
  menu page last opened (they change with nothing picked). 1636 follows some presets, and reads the same for Same as photo
  and Flat.

**Camera, 2026-12-29, on 0.42-vf1 (main + the fixes for #281 and #283), SD card version, two runs.** The owner's words:
"that all looks good", then "works as intended (and for the record video mode doesnt have a color 1-4 it has its own presets,
but those are present and where they need to be)". So the camera was on a video preset, and those work.
- Both logs: one start, no restart, no warning, one switch from photo to video, no photo taken. The film stayed on COLOR 1 and
  nothing had to be put back (`films-put-back: count=0`, `waiting=no`). That is what om-emu gives with a preset, whether or not
  Picture Mode was opened. The log has no line for the codec, the movie Picture Mode setting or an opened preset list. It
  shows only that no COLOR list was opened.

**Camera, 2026-12-29, third run of 0.42-vf1, SD card version, movie Picture Mode on Same as photo.** The owner followed written
steps (the COLOR list without films, COLOR 3 picked, a half-press with a check that live view keeps moving, the film back in
photo) and said: "tested everything. it looks good". The log shows:
- One start, no restart, no warning, no photo taken. FILM 1 on COLOR 1 in photo.
- **COLOR 3 picked in video:** the half-press there at 80.3 s reads `COLOR 3`.
- **The film put back** at the next photo half-press (86.2 s): `FILM 1` again, `films-put-back: count=1 settings_written=4`,
  `films-changed: none`.
- **No sign of the #53 freeze:** eight more half-press and release events follow the half-press on COLOR 3, in photo and in
  video. The log does not measure live view itself; that it kept moving is the owner's word.
- **Not in the log, so emulator only:** the film's return after a restart (the log has one start), the user's own changes to a
  film (FILM 1 had none), S&Q, and C1..C5.

**The log's `wb-star` line in video:** `fl_film` answers "no film" there, so the line gives the film's shift as 0 and
`changed=yes` for a film with a shift of its own (seen on the camera: set G-M -1, film G-M 0). Only the log line is wrong:
the film's record is not touched, and in photo mode the line is right again (om-emu, a film with A-B -5).
