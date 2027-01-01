---
date: 2026-12-29
status: emulator
areas: [films, stock-reuse]
branch: feature/films-native
issues: [203]
---

## Films on their COLOR's settings

Step 1b of the [plan](2026-12-29-film-names-as-live-text-plan.md), built and checked in om-emu. It replaces the
step 1b design in that note.

**Decided (2026-12-29): no separate value area.**
- Film j is still a layer over COLOR k = j / 5 (look j % 5 + 1, `LIDX`), as on `main`. Its 18 values stay in COLOR
  k's settings, where `fl_set` and `fl_sw` put them.
- What changes: the camera stores picture mode 66 + j for it (COLOR number 5 + j), not COLOR k's. `FV0` is now 66,
  so the lists, setting 901's table and the custom modes' choices carry the real picture modes.
- So the prototype's `SAVED` area, `film_get` / `film_set` in place of 0x603f0111 / 0x603f011a, `film_default` and
  `all_reset` are not needed: every setting id still names the COLOR whose settings hold the film. Edits, the reset
  and `EDITS.BIN` need no migration.
- Cost: the five films on a COLOR still share its settings, as on `main`.

**What reads a film as its COLOR.**
- Start-up: `fe_refresh` sends a film on at its COLOR's branch of the refresh (0x6040331d with d2 = COLOR k's
  picture mode). `filmearly.s` no longer holds values: `.ext1` lost about 100 B.
- Video: a load into video gives the COLOR the film is on (`fe_colno`), not COLOR 1. `main`'s video code then finds
  the film on that COLOR as before. `video-picture-mode-lists-color-1-to-4` failed with COLOR 1 and passes now.
- `fl_k` gives a film's COLOR. `fe_color` (picture mode) and `fe_colno` (COLOR number, key 63153) do the same after
  each read of ours that compares with COLOR 1 to 4: `borderlive.s`, `editor.s` (3), `filmwb.s` (2 + 2),
  `modefilms.s`, `photofilm.s` (2), `splittone.s`, `xblock.s` (3).
- `dm_rec` (Creative Dial memory) tests for a film before `fl_k`, which now answers COLOR k for a film too.
- Stock's kind reads: the 19 `mov 111,d0` and 4 `mov 504|505|901,d0` facade reads before `calls (a2)` that the
  prototype found (`proto.py` `KIND_READS`) read `FE_KIND_111` (116) and `FE_KIND` + id. `fl_get` sends them to
  `fl_kind`, which answers the picture mode with a film as its COLOR's. Without them a film's held-OK reset did not
  reach the COLOR editor (`film-reset-keeps-the-colors-own-settings` failed: P+81 stayed fe).
- The Color Vivid wheel (0x60b1d08d) and the second wheel picture (0x60cce94e) read setting 903 (the COLOR number)
  through `aget`. Without a COLOR's number the wheel page never opens for a film (prototype note). `aget` reads the
  setting manager, not the facade, so a read of `FE_KIND` + 903 there never reached `fl_get`: it read an id stock
  lacks, on COLOR 1 to 4 too, and down from Curves no longer reached the Color wheel row (emulator: 21 suite tests
  failed, all of them on the pages below Curves, since 94aea1be). Now the `call aget,[],4` after each goes to
  `fe_cn` (`hook_fecn1` / `hook_fecn2`, .ext1): `aget`, then `fe_colno`.
- The left column's "row changed?" switch (0x611d1a31) reads 903 through the facade into (12,sp). On a film that
  gave 5 to 24, so `b5_star` (the H&S row's `*`, its Blacks / Whites against the film) fell through to stock:
  `five-point-curve-star-only-when-changed-from-the-film` and `-reset-of-blacks-whites-` failed (emulator). It is a
  kind read now, `FE_KIND` + 903, answered with `fe_colno`. The other facade reads of 903 stay stock: 0x611d1618,
  0x611c2934 (the held OK on the picture mode row) and 0x612014de each only test it for not 0 (against d3 = 0),
  which a film's number passes as a COLOR's does.
- The shooting screen's '*' picture (0x61247500, 52 + COLOR number): `fe_star` gives a film its COLOR's.
- `fe_shown` (the shown-id lookup): a film goes by `FLB + j` once `fl_mk2` sets `fe_on`, so `fl_get` answers it (on
  the card, photo only). Before that by Natural's.

**Writes.**
- `fl_set` (a pick): after the `LIDX` and `fl_sw` work, the manager sets 901 = FV0 + j for a film, COLOR k's picture
  mode for COLOR k itself.
- `modefilms.s` (a mode's films put back): the choice is the picture mode itself, a film's own.

**Migration.** The custom-mode record in camera memory (`OM3C`, M + 0x3B000) held a film's choice as 100 + j. Version 3
holds 66 + j. `cm_ld` reads a version 2 record and turns 100..119 into 66..85 (`cm_fv`); the next write makes it version
3. An older release ignores a version 3 record, as it ignores version 1. No card file holds a choice.
`custom-mode-film-choice-of-an-earlier-release-taken` pokes a version 2 record with FILM 6 as 105: FILM 6 comes back as
picture mode 71 (caught on the build without `cm_fv`).

**Tests (om-emu, build of this step).** Pass: `boot-smoke`, both `film-kept-*`, `playback-names-the-film-of-a-photo`,
`film-wb-mode-and-kelvin-set-on-pick`, `curves-file-grain-and-radius-follow-the-film`, `film-iso-film-sets-its-iso`,
`c5-hold-keeps-a-film-picked-there`, `picture-mode-rows-in-order`, `photo-on-a-film-carries-its-name-and-code`,
`film-reset-keeps-the-colors-own-settings`, `photo-film-back-after-a-color-in-video` (and `-and-a-restart`),
`video-picture-mode-lists-color-1-to-4`, `slow-quick-picture-mode-lists-color-1-to-4`,
`video-panel-dial-steps-color-1-to-4`, `photo-film-kept-when-power-is-lost-in-video`,
`photo-film-kept-when-video-opens-picture-mode-again`, `live-dial-turn-holds-the-label`,
`video-switch-and-half-press-write-no-film`, `creative-dial-film-kept-after-a-color-in-video`,
`custom-mode-films-back-after-a-color-in-video`, `new-film-set-made-again-in-p`.
- `P_FILM_LINE` now expects `setting=71` (FILM 6's own picture mode) in place of COLOR 2's 55.

**Fixed: a film read as hidden after a group switch (om-emu, 2026-12-29).**
- Seen: `live-dial-turn-to-b-switches-the-films` and `video-custom-mode-recall-keeps-the-photo-film` ended on COLOR 1
  with FILM 5 (54) where `main` keeps FILM 6 (55).
- Cause: after `cm_load`'s manager write 901 = 71, stock's check 0x603f66e3 (d0 = id, d1 = value) asks the shown-id
  lookup 0x60400b6d for the value's "shown" setting and reads it with value_get 0x603f15b6. 0 = hidden: for 901 it calls
  0x6040234f with 54, which gives the first shown COLOR. `fe_shown` gave `FLB + 5`, and value_get never reaches
  `fl_get` for an id without a stock record (0x603f21af): it reads the stored value, 0. Only the list builder asks
  `FLB + j` through the facade. On `main` the value was COLOR 2's 55, whose own shown setting reads 1.
- Fix: `fe_shown` asks `fl_there` (`filmnative.s`, the check `fl_get` made for `FLB + j`, now shared). A film that is
  there goes by Natural's id, which stock always shows. A film not there (Empty, video, S&Q) keeps `FLB + j`, which
  reads 0 everywhere. The call is behind `SEC_READY` (section 6 in), moved from `crop.s` to `stock.inc`, and keeps MDR,
  which `fe_shown`'s `retf` returns through.
- Both tests pass, and are caught on the build without the fix. Traced with `pcdump` at 0x603f66f2 (id 0x7e75) and
  0x603f670d (0).

**Fixed: the shooting screen's label on a film (om-emu, 2026-12-29).**
- Seen: on a film the shooting screen showed no picture mode label. `main` shows "FILM 2" (screenshots of both).
- Cause: the label routine reads 111 with `gui_get` (0x61234bda, and 0x61234a36 on its other path) and looks the value
  up in table 0x615b2ee4 ({picture mode, picture id}), which has COLOR 1 to 4's 15706..15709 and no film's mode.
- Fix: both calls go to `fe_lvgv`, which reads as stock and gives a film's mode as its COLOR's (`fe_color`). Replaced by the lookup stubs, see "Tables keyed by picture mode".
  `main`'s `fl_lvp` then draws COLOR k's picture as "FILM n". Found by a `pcdump` on the table lookup 0x611c7751 (a1 =
  0x615b2ee4, return 0x61234c39).
- `shooting-screen-names-the-film-on` passes and is caught on the build without the fix.

**RAW and JPEG edits of a film photo (om-emu calls, 2026-12-29; camera test pending).**
- A film photo records its own picture mode (66 + j). The edits' lists (validator records 0x606195a0 / 0x606195b4, 48
  values) and their strip of pictures (0x61647118) know the stock modes only. The prototype copied both tables with the
  films added. Leaving them out was a mistake: plan step 2 makes the lists from the camera's own, and a copy made in the
  build is allowed (the rule is no stock bytes in the repo; `fl_l0` and the crops' 510 / 511 copy stock rows). It needed four camera rounds for the list,
  the strip, the copy's values (0x618e5ebc takes COLOR 1 for an unknown number) and its name.
- Done as before #203 instead: `main` recorded COLOR k for a photo on a film, so the edits opened it as COLOR k. Every
  write of 504 or 505 goes through the value -> stored row converters, which `fe_v2r` / `fe_v2r2` hook already. There
  `fe_row_of` now gives a film's mode for 504 / 505 as its COLOR's (`fe_color`), and stock converts that. No new table,
  RAM or hook. Films are still not offered in the edits' lists, as on `main`.
- `raw-and-jpeg-edit-take-a-film-photo-as-its-color` calls both converters: FILM 2's 67 gives COLOR 1's row for 504 and
  505, and 111 keeps the film's own row. Caught on the build without the change.
- For the camera: a film photo's RAW Data Edit and JPEG Edit show and develop it as its COLOR, as on `main`. Open: whether
  the photo's mode reaches 504 / 505 through the converter at all (om-emu cannot show it).

**ART BKT with a film on (om-emu calls, 2026-12-29; camera test pending).**
- Superseded 2026-12-31 ([films with their own values](2026-12-31-films-with-their-own-values-and-ticks.md), "ART BKT"): `fe_bk1` / `fe_bk2` are
  removed, and the later frames' text is fixed.
- Films are no ART BKT ticks, as on `main`: only the frame of the picture mode that is on can be a film.
- ART BKT's record fill 0x60549a78 writes each frame's maker-note code (tag 0x520) from its COLOR number (record
  +37719) with two maps of COLOR 1 to 4 only (0x60549b1c, 0x60549b64). A film's number (5 + j) got 0, and playback names
  no profile then (the prototype's camera test, 2026-12-28).
- Fix: `fe_bk1` / `fe_bk2` (`filmearly.s`, in `.ext1` since the maps are in section 2) give a film's number as its
  COLOR's (`fe_colno`), so the frame gets its COLOR's code as a single film photo does, and `main`'s playback label
  names the film. `.ext1` is 1728 of 1744 B.
- `art-bkt-frame-of-a-film-gets-color-1s-code` runs each map from its start on a made-up record: FILM 2 and FILM 7 get
  COLOR 1's and COLOR 2's codes, and stock's own numbers keep theirs. Caught on the build without the fix (code 0).
- Not ported: the prototype's `bracket_text` (frames after the first keep the first frame's ImageDescription). It is
  the same on `main` for a film on with other modes ticked, and is left for the camera to show.

**Tables keyed by picture mode (om-emu, 2026-12-29; camera test pending).**
- The control panel's picture mode cell was empty on a film (om-emu screenshot, `main` showed "FILM2"). A trace of the
  three {key, value} lookups 0x611c7738 / 0x611c7751 / 0x611c776b with key 67 (FILM 2) found the panel's name table
  0x615524e8 and its place table 0x61553c70. Both know COLOR 1 to 4's modes (54, 55, 56, 64) and no film's.
- Fix: `fe_tk32` / `fe_tk16` / `fe_tk8` (`filmnative.s`) take over the three lookups' entries. They search as stock does,
  and on a miss look a film's mode (66 to 85) up again as its COLOR's. Every table keyed by picture mode then answers
  for a film as for its COLOR, and `main`'s picture swaps (`fl_scp`, `fl_lvp`) draw "FILM n". The shooting screen's
  label goes through the same lookup (table 0x615b2ee4), so `fe_lvgv` and its two hooks are gone.
- Dead end on the way: the lookups run in the caller's `call ...,[d2,d3],8` frame, which is only the saved d2 and d3.
  Writing (0,sp) there overwrote the caller's d3, and om-emu trapped at start-up. The stubs take 8 B of their own.
- The lookups also run while the camera starts. Section 7 reaching the section 6 extension is allowed
  (`static:section-order`), and the stub's work there is stock's search.
- A table not keyed by picture mode could hold 54 to 57 and miss on a value of 66 to 85 of another setting: it would
  answer that value as a COLOR's mode now. None found in the sweep above. Unchecked beyond it.
- `control-panel-names-the-film-on`: ink in the panel's cell with FILM 2 on. Caught on the build without the fix.
  `shooting-screen-names-the-film-on` still passes without `fe_lvgv`.

**Open.**
- The SD card build (om-emu, 2026-12-29). `build_sd.py --v041` on this branch makes loader 4a92c2f4, the same as
  v0.42.1's, so its card files would go on a camera with that loader. `sdcard41_test.py`: 17 pass, 1 FAIL
  (`hooks-wait-for-a-page-being-drawn`), and the same test fails on `main`'s SD card build.
- **Not safe on the camera yet.** The films' start-up code (`fe_load`, the converters, `fe_refresh`, `fe_shown`, all in
  `.ext1` with their hooks in section 2) goes in with the card code, 1 to 2 s after power-on. The prototype showed on
  the camera that a start in video with a film on then gives a black screen until the battery comes out, and that a
  dial turn before the load loses the film (see 2026-12-25). So the start-up part has to be flashed with the loader.
- Why it does not fit as it is: the loader takes 0x6031e920..0x6031ec28 of `.ext1`, and the films' block (`fe_rows` to
  `fe_load`, 1015 B, 480 B of it the rows) does not fit in the 968 B after it. Flashing it means a new loader (SD card
  users flash once) and a new place or a smaller block. That is a decision for the project, not made here.
- Camera tests of this branch use the firmware build (flashed whole), which has none of this.

**Plan (2026-12-30; on hold until #223 was in `main`).** #223 is in `main` (2f532dd4). This branch is rebased onto
`main` 51bd472d (steps 1 and 3 under way, see "After the rebase" below). The plan as written while on hold:
1. Once #223 is merged into `main`, rebase this branch onto `main`. Watch `.ext1` (1740 of 1744 B here, and #223 may
   use it too), review new or moved hooks before `static_check.py --write-hooks`, and keep `stock-reuse.md` current.
2. Look again at the SD card build with the start-up hold. If the hold keeps the camera waiting until the card code
   is in, `fe_load` and the converters run in time, and a start in video with a film on may no longer freeze. Check
   it in om-emu (`sdcard41_test.py`, `sdload_test.py`), then on the camera. If it holds, the films need no flashed
   part: rewrite the SD card bullets above.
3. Build, static checks, the film tests, then the full suite on the rebased commit.
4. Camera test, firmware build (flashed whole), with this build's `GUIDES.BIN`: pick a film and power cycle; start
   in video with a film on; C1 to C5 recall, and a custom mode saved on v0.42.1 (the version 3 migration); a dial
   turn while off; ART BKT with a film on; RAW Data Edit and JPEG Edit of a film photo; the control panel and
   shooting screen names; the Color wheel page, Highlight & Shadow's `*` and reset on a film; playback labels.
5. Draft pull request, after asking: the suite results, the "Stock reuse" section, the camera results, and the
   decisions for androidfanman (the SD card build's flashed part and the reflash it needs, any behavior that differs
   from the release).
6. Before the pull request: take the README banner out, and remove this branch's builds from `~/om3-work`.

**After the rebase (2026-12-30).**
- Conflicts: `lk_hold` stays in `.ext15` with `main`'s new comment (#295: it jumps to `pg_hold`; its caller `ed_event`
  is in `.ext10`, reached from section 6's pages only). `emu_test.py`'s DIRECT table: `main` dropped SDEARLY, this
  branch adds EDITFILM and BKTCODE.
- Space: `.ext1` 1732 of 1744 B after `fe_cn` moved to `.ext13` (its hooks are in section 6's code, 0x60adb800 to
  0x60f49800). `.ext11` 608 B free, `.ext12` 3.4 KiB, `.ext13` 17 KiB, `.ext14` 320 B, `.ext15` 10.4 KiB (the loaded
  end is 0x60fbd000, `editor.ld`), the GUIDES.BIN block 15888 of 16448 B. `fe_rows` (480 B) stays a table: the
  converters hand stock a pointer to a row, and stock may hold two at once, so one shared row would not do.
- The SD card build of this branch has the same flashed package as `main`'s (`E1479999.BIN` ccedaa67…, `CORE.BIN`
  5fe57b9c…): only `CADUCEUS.BIN` differs, so it needs no flash beyond #223's.
- Step 2, not settled: the hold waits at the live view call (0x60215b60) and the hand-over (0x6021920b), with
  Caduceus in at 731 to 1081 ms on the camera. om-emu does not run the start-up tasks, so it cannot show whether
  stock first converts the stored picture mode (setting 111, through the hooked converters) before or after the
  load: in om-emu that comes early, at about 280000 instructions. A start with `DEBUG.TXT` writes the camera's own
  timeline (`SDBOOTn.TXT`); reading the first picture-mode conversion against it needs a camera start of the SD card
  build with a film on, which can freeze in video (the prototype). The SD card build stays not safe for films until
  then.

**Camera, 2026-12-31 (SD card build of 81a7726e, no flash).** Steps 1 to 4 of the plan's camera test passed: a film
picked, a power cycle, a dial turn while off, photos named in playback. RAW Data Edit lists no films, and Picture Mode
Settings has no film ticks (it names COLOR 1 and 2 after the films on them). Both are this branch leaving the
prototype's lists out, which #155 and the film ticks need. And since a film's values stay in its COLOR's settings,
RAW Data Edit with COLOR k developed the film on it (#154).

**#154: RAW Data Edit develops each profile with its own values (om-emu, 2026-12-31).**
- The develop fill 0x618e580d reads COLOR 1 to 4's values from the camera's settings (store_get 0x60063380, keys
  63178, 63194, 37769, 63241, 63257, 63273, index k; 0x60063356 key 63226 for the saturations, index 12k + i), and
  COLOR 1's for any other number. With a film on COLOR k those settings hold the film.
- `fe_ev` (`hook_feev`, 0x618e5ebc) asks `fe_evr` for the record that holds the profile's own values: COLOR k with a
  film on it gets EDITS.BIN record 20 + k (`fl_sw` keeps it there), a film not on its COLOR its saved changes (fl_sw's
  test) or the film as built. Its 18 values go into the copy's record at the prototype's places (camera-tested there).
  Else stock's fill runs for the COLOR `fe_evr` gives, the film's COLOR for a film that is on.
- `raw-edit-develops-each-profile-with-its-own-values` runs the fill from the hook with FILM 2 on COLOR 1. Without
  the hook COLOR 1 develops as FILM 2, which the test fails on. Each gets:
  - COLOR 1: record 20 (all 0)
  - FILM 2: the camera's settings
  - FILM 3: its LOOKS.BIN record
  - COLOR 2: stock's fill
- Dead end: a `.set` address as a `jmp` target assembles relative to the section, not the address. The joins are
  `editor.ld` symbols.

**#155: the films in RAW Data Edit and JPEG Edit (om-emu, 2026-12-31; camera test pending).**
- Native, as the crops' 510 / 511: `build.py` copies each stock table in front of the films' rows (`fe_er_*`,
  `filmnative.s`) and points stock at the copy (tables in `stock-reuse.md`). The films' pictures are the Picture Mode
  list's own (IC_FL0, IC_FM0). Their labels in the edit page are their names as texts (type 4), where stock has
  48-high pictures: whether that box draws a text is the camera's to show. The prototype drew pictures there.
- 504 / 505's validator records are in section 2, read while the camera starts: `static:section-order` failed on the
  build that pointed them at section 6. `fe_erl` (from `fl_mk2`) points them at the copies once section 6 is in.
- A film photo's 504 / 505 take its own stored row from `fe_rows` again, as 111 does (`fe_id`), not its COLOR's.
- `raw-and-jpeg-edit-offer-the-films` (renamed from `-take-a-film-photo-as-its-color`) checks the converters and
  every table's pointer and count.
- Not yet: a film's '*' on the edit page (the prototype's 0x612ce128) and the developed copy's name (`edit_profile`
  / `edit_text`).

**Decided (2026-12-31): films keep their own values, apart from COLOR 1 to 4 (#203).** The "no separate value area"
decision above was not the project's: #203 asks that COLOR 1 to 4 stay the user's own. Next: film j's 18 values in
an area of its own, the camera's reads of COLOR k's settings sent to it while film j is on (the prototype's
`film_get` / `film_set`), and `main`'s film features moved to the film's record.

**Films with their own values, design notes (analysis, 2026-12-31; nothing built yet).**
- Today a picked film's 18 settings go into COLOR k's camera settings (`fl_sw` -> `pf_put`), with COLOR k's own kept in
  EDITS.BIN record 20 + k. Anything that reads COLOR k's settings then sees the film: its Picture Mode Settings page,
  its '*', RAW Data Edit's develop fill (`fe_ev` works around that one), custom modes.
- The prototype keeps the films' values in the settings image (0x62920700 + 0x3c100) and sends reads and writes of the
  borrowed COLOR's ids there while a film is on: the menus' read 0x603f0111 and write 0x603f011a, GetDefault's call
  0x60b86e7f, and the refresh 0x60403316. 0x603f0111 and 0x603f039d both call 0x603f15b6, the shared read, so one hook
  there would cover both.
- The refresh needs the film's values at power-on, before section 6 is in, so its fill has to be in `.ext1`. The
  prototype's `refresh_mode` is about 140 B. A table-driven fill is about 70 B. `.ext1` has 36 B free (1708 of 1744)
  and `.ext2` 11 B. `fe_rows` takes 480 B of `.ext1`.
- Open: where the 70 B come from, whether the first refresh at power-on runs before section 6 on the camera, and how
  each reader the mapping found (writers, captures, '*' checks, mode recall, video, migration) moves to the film's
  values.
