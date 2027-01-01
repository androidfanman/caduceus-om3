---
date: 2026-12-31
status: camera-tested
areas: [films, stock-reuse, video, debug-log]
branch: feature/films-native
issues: [203, 154, 155]
---

## Films with their own values, Extras and ticks

The build after [films on their COLOR's settings](2026-12-29-native-films-on-their-colors-settings.md). Nothing of a film is
in a COLOR's settings or slot any more. The camera results are below. The rest is emulator only. The space figures are the firmware build's.

**Where a film's things are**
- Its 18 camera values and its tick: `EDITS.BIN` record j (+24..+35, +41..+46, +63 `FO_HIDDEN`, 1 = not ticked). `fo_get`,
  `fo_set` and `fo_def` answer COLOR 1's 18 ids from it while the film is on.
- Its Extras: slot 4 (P + 32 + 256, `FL_FSLOT`) while it is on, record j otherwise. Its curves: `cv_ram`'s ed[j].
- Every custom mode's set (`OM3S`) holds its own `EDITS.BIN` image, so a film's changes and tick are per custom mode, as a
  COLOR's are.
- Video with "Same as photo" has no COLOR and no film ("No COLOR in video", below). The film is back in photo mode
  (`fe_load`, `FE_KEPT`). `videofilm.s` is gone.

**Settings from an earlier release** (`ss_mig`, `fl_mig`)
- A film loaded into COLOR k goes to its record, and COLOR k gets its own settings back from record 20 + k.
- Checked on settings that v0.42-beta itself left, for a first start in P, in C1 and in video. Started in video, COLOR 2
  shows the film until the first half-press in photo mode.
- The mode code stays 0 for the whole session after a power-on in P / A / S / M (`ss_real`).

**Picture Mode Settings, stock's ticks** (om-emu)
- COLOR 1 to 4's are settings 1072 to 1075. Stock keeps them per custom mode: COLOR 2 unticked in P is still ticked in C1.
- OK on a tick calls the facade's SetValue 0x60b8781f with d1 = 3, a toggle. The page reads through GetValue. So a film's
  tick needs no hook of its own: ids 0x2c00 + j (`FLT`) go through `cn_sv` to `fl_tick`, and `fl_get1` answers them.
- After the write stock runs 0x603f22cf (`after_set`) and 0x603f2bb8 (`tell_set`). `fl_tick` runs both for 1072, so the
  camera leaves a hidden film that is on for COLOR 1.
- A record made only for the tick starts with the film's own curves, not what an older record left in ed[j].

**RAW and JPEG Edit**
- Camera: JPEG Edit offers no COLOR and no film, as on stock. So its lengthened list shows in RAW Data Edit only.
- The lists leave out a film without a tick (stock's shown table 0x61645af0, lengthened).
- Their '*' check asked 0x6129ba07 for COLOR 1 to 4 only. One byte at 0x612ce129 sends every other mode there too. It
  answers 0 for a mode that is neither a COLOR nor a film.
- A copy names the film it was developed with. The photo's record goes over the copy's after the develop fill, so `en_fill`
  keeps the profile at 0x618e60c6 and `en_text` writes the name at 0x618e57c3. It checks that the kind of edit is the
  same, so a canceled develop does not name the next copy. When the name changes the photo code goes, since it is the photo's film.

**Initialize All Settings** (0x60bb5025): `fo_all` puts the 18 values and the ticks back in every set, as stock does for
COLOR 1 to 4. The Extras stay, as a COLOR's do.

**Profile-number readers, traced.** All are safe with a film's number.
- 0x611ebb92 reads the picture mode and drops it.
- 0x60ce4971 and 0x60cca07a keep copies of settings and compare them to see a change.
- 0x612242e1 hands the mode left to 0x61226e34, which looks it up in 12 ART and scene modes (0x615ae8e8).
- 0x60619398 is the remote app's record. OI.Share has no Picture Mode control.

**SD card build: nothing more flashed** (analysis, on a camera result)
- The camera's start waits for the card code (#223's hold). The SD card build of 81a7726e, not reflashed, kept its film
  through a power cycle and a dial turn while off (camera, 2026-12-31). So the stored picture mode is read again or first
  read after the converters are in. Which of the two is not known.
- `CADUCEUS.BIN` writes its blocks and tails before the hooks, so `fe_refresh` never runs without `fo_refresh`.
- A flashed start-up block was designed and dropped. It needs about 1005 B, and 968 B are free behind the loader. It also
  has a cost: with no card, stock's screens would get a picture mode they do not know. Without the block stock takes a
  stored film for COLOR 4.
- A start in video with a film on works (camera, below). The prototype froze there before the hold existed.

**Camera, SD card build, 2026-12-31**
- Passed:
  - a film through a power cycle
  - a film's edit with its '*' and held-OK reset
  - COLOR 1 keeping its own values
  - a film without a tick
  - the films in RAW Edit
  - a photo's look
  - C1 keeping its own version of a film after an edit in P
  - a start in video with an edited film on
- Playback shows "FILM 6", not the film's name.
- Fixed after the first run: the shooting screen and the control panel said "COLOR 1" for a film (`fl_pcp` asked
  whether COLOR 1 holds a film), INFO offered to rename COLOR 1. Found beside them: the color wheel and the H / S / L
  bar read COLOR 1's Saturations through `aget`, which `fo_get` does not cover. All passed on the second run.
- In RAW Edit, REC redraws the preview and also switched Night Mode, its Button Function. The first fix ignored a press
  while GUI_STATE's group is 12 (`SS_EDIT`, a guess from the state table's names) and failed on the camera. RAW Edit's
  state is 3/2 (`WIZARD_MENU`, playback's OK menu): read on the camera over USB, with `ds_key` patched in RAM to store
  the state at the press. `ds_key` now ignores a press in 3/2 and in group 12, for Dial Swap too. Passed on
  the camera, with Night Mode, Dial Swap and other functions on REC.
- No other Button Function runs there (om-emu, playback's OK menu, the same 3/2): a REC press reaches the dispatcher
  only from the key handler (0x61084dbf), 6 times, and none of the other 84 callers. The key handler only asks which
  function it is. Night Mode and Dial Swap act on that question, so they alone needed the check. Picture Mode, Metering
  and Image Aspect act from the shooting screen's handlers.
- Seen once: off in M, the dial turned to C1, on: C1 showed M's film until a turn to C2 and back. C1 had been assigned
  on an earlier build. After a new Assign it did not come back: C1's own film showed at once, before the first half-press,
  and the log has `pictures_set=0` (the camera recalled the film itself, mode code 0, dial 7).
  Likely cause (analysis): the picture mode the camera had saved for that C1 was not the film our record keeps, and we
  correct that only at the first half-press or dial turn. No settings are written before that on purpose: start-up
  writes once froze the camera. On Reset such a C1 comes back at each power-on until it is assigned again.
  om-emu, C1 assigned on main (51bd472d), then this build: C1's film in all eight orders tried, but it takes its first
  look without a half-press, so it cannot show the state between.
- As designed: B shares its film with P / A / S / M.
- Passed on the third run: RAW Edit's looks per film and COLOR 1's, the saved copy, an extra on a film through a power cycle and video.
- Started with an empty slot, FILM 6 on: COLOR 4 shows. Then off, card in, on: still stock. Read over USB: the start event was the
  power switch (12), `h_st` 0x0b, `sl_st` 4 with 0 tries, so the loader had found an empty slot at 0.9 to 1.0 s, and the card was
  mounted later in that same start. So the camera had not restarted at the switch-on (analysis). After a wait of a few seconds
  it does, and Caduceus loads. Fixed in the loader, see [a card put in at the power-off](2026-12-31-sd-build-card-put-in-at-the-power-off.md).

**Bugs fixed on the way**
- Before the first refresh with the films in, slot 4 holds no film yet. A Color Mix or RGB curve step on a film then went
  into COLOR 4's curves record. `cv_lk` now answers the spare record there (emulator).
- The XMP film number and name were wrong or missing for a film in slot 4.
- A picked film's curves did not follow a new `CURVES.BIN`.
- A film's border preview was not live.
- A film in P was lost after a COLOR in video.

- The Border row's first step from None on a COLOR or film page shows at once (camera, 2026-12-31).

- Reported on the camera: a Border set on FILM 6 was gone after a normal power cycle. Read over USB: FILM 6's record had no
  Border. Cause: a change made after a power-on and before the first half-press or dial turn went into the films block,
  but not into the mode's own set (`ss_pm` waited for the first look). The next start loads that set over the block, so
  the change was lost. v0.42.1 has the same code. `ss_pm` now goes by `ss_cur` alone, which the early load sets once
  the set is in. Test `edit-before-the-first-half-press-lasts-a-power-off` fails on the build before (emulator).
  Passed on the camera (SD card build of 7291f2bb): Border, a second Extra, a film's reset, and C1 with P's film unchanged.
- A start with an empty slot and a film on showed COLOR 4 most times and ART 16 twice. Both are stock firmware with a
  picture mode it does not know. Read over USB in the ART 16 session: start event 0x1506 (the card switch), no card, none of our
  code in. Taking the card out had woken the camera, and it was switched on in that same start.

- Camera, flashed build of 32b49536 (package `1c4f1ac1…`, new loader flashed with OK held) passed:
  - a film at power-on
  - the dial turned while off
  - a start in video then photo
  - no card
  - a photo on a film
- The film is back from video at once,
  with no half-press.

**The film comes back with no half-press** (emulator, 2026-12-31)
- Checked with no half-press before the check: photo to video and back with COLOR 2 picked there, a start in video then
  photo, and C1 and P turned to in video. All kept the right film.
- One case did not: COLOR 2 picked in video, a power-off there, then a start in photo showed COLOR 2 until the first look.
  The film kept for photo was in RAM only. It is now a byte of camera memory, `FE_KEPT` (M + 0x3C11C, after the start-up
  copy), saved together with the COLOR picked. Test `photo-film-back-at-a-power-on-after-a-pick-in-video`.
- The film is given back only with the switch (`UI_PSW`) at photo.
- Camera, flashed build of 330bb448 (package `fc124278…`): COLOR 2 picked in video, off, on in photo: FILM 6 at once. Off
  and on again in video: COLOR 2 stays. Then photo: FILM 6 at once, and it stays after a half-press and a photo.
- Video entered from photo with a film on starts on COLOR 1, not on the COLOR last picked in video. As designed.
- om-emu, a start in video with a COLOR stored loads no settings list. With a film stored it loads mode 76's.
- `.ext1` is full: 1744 of 1744 bytes.

**No COLOR in video** (emulator, 2026-12-31)
- Our COLOR rows are not tested in video, and a change made to a COLOR there reached the photo COLOR. Now video and S&Q use
  the standard family (setting 898: Natural first, then its own last choice) when the Creative Dial, or a position mapped
  to COLOR, asks for COLOR. Different from stock and from the release.
- The settings lists loaded and saved at the photo / video switch carry 111, 898 to 902 and 1111, not 897, the family in
  use. Only the dial handler (0x610934f5) writes 897. It runs at the camera's start, at each turn of the photo / video
  switch and at a dial turn. Our manager hook sees each write, since `hook_dmg` stops the handler skipping it.
- So `sx_set` writes 898 in place of 901 while `UI_PSW` is not 2, also before the films are loaded. In photo the same
  write puts 901 back, with no half-press. 1111, 901 and `FE_KEPT` are as before, so the photo COLOR or film is untouched.
- SD card build: the start-up hold puts our code in before the camera's app runs, so the handler's first write comes here
  too. om-emu runs no hold, and there a start in video stayed on COLOR: a start the hold does not cover (switched off
  with an empty slot) may do the same. `dm_vid` (from `gx_map`, each GUI state change) writes the family again when video
  is still on COLOR. Test `start-in-video-has-no-color` (sdcard41_test.py), which failed before it.
- The live view label, Picture Mode and the control panel show Natural with the camera's own rows only (screenshots).
- An SD card build with no card in is stock, so COLOR 1 to 4 are in video there.
- Initialize All Settings now clears `FE_KEPT` too.
- Camera, flashed build of 76d11fc0 (package `f6fe7ed9…`): passed. Same as photo gives Natural and no COLOR, film or row of
  ours, in video and S&Q. An edit there leaves FILM 6 alone, and FILM 6 is back at once, also after a power-off in video.
  The dial to MONO and back, a start in video, and a clip are right. The SD card build's `dm_vid` case is emulator only.
- An edited standard picture has no '*' and no reset, and photo and video share its values. Stock does the same (the same
  edit on the stock image in om-emu).

**Test driver:** `PSET0` sets the photo / movie switch before the camera's start. It was set after it, so a test's start in
video was a start in photo and then a turn of the switch. `ncall` steps past the library call at 0x603f1812 as `getv` does. Without it, a test that read a film's
values by single steps ran into empty memory (`playback-labels-a-photo-by-its-own-film`, `look-in-photo-hook-writes-the-look`). With a true start in video the menu opens on the
wrench tab's first page, so `video-button-set-to-picture-mode-before-reads-off` walks from there.

**Review before the next camera test** (2026-12-31)
- `aget` calls in the built image: 1132. None reads one of COLOR 1's 18 settings by a constant id, straight or
  through a jump. The wheel pictures' reads go to `tn_poly` and `fo_get`.
- Camera, SD card build of 2373fca4 (loader `2cf322de…`): quick and slow starts with a card put in, quick power cycles, Border live on
  a COLOR and a film page and in the viewfinder, a film's edit and reset with COLOR 1 unchanged, a photo on a film: passed.
- A film's Halation, Border and Color Mix stay off COLOR 1 (emulator, `films-extras-stay-off-the-color`).

**Removed:**
- the Looks page's code (no way led to it)
- the `NAMES.BIN` loader (only that page used it)
- the look code in `LIDX`
- `names=` in the debug log

**Decisions left for the pull request**
- A custom mode saved before Caduceus with COLOR 1 shows COLOR 1 with its own values and WB.
- A new film set that changes a film without a tick shows it again.
- Initialize All Settings now reaches the films.

**ART BKT: only the first frame is the film's (camera-tested, 2026-12-31, SD card build).**
- Only the first frame has the profile that is on. The others are ticks, and no COLOR or film can be ticked (#114).
- The EXIF fill 0x60456793 runs once per shot, for the first frame. It gives a film's frame COLOR 1's code 9
  (0x604568fb: any number but 2 to 4), and playback then shows the film from the photo's own text.
- Fault, also in v0.42.1: the burst loop 0x60548c9d saves every later frame from the same record. So an Art Filter frame
  kept the first frame's "FILM n Name" and photo code, and its XMP got the look of the film that is on.
- Fix: `bk_text` (0x60548ca2, after the frame's profile is in the record) puts stock's blanks back. `bk_own` gives a frame
  whose own picture mode (record +37689) is not 11 no look in its XMP, from the second frame on to the next shot or edit.
- 0x60549a78, with the two code maps, runs for the later frames only (its one caller is 0x60548cb1). So `fe_bk1` and
  `fe_bk2` never met a film, and are removed (36 B of `.ext1`).
- Tests `art-bkt-later-frames-name-no-film` and `art-bkt-later-frames-get-no-look`: both fail on the build before.
- Camera: a burst on FILM 6 with two Art Filters saved every frame. The first frame has the film's name, photo code and
  look. The two Art Filter frames have none of them. A normal photo after it is tagged as FILM 6.
