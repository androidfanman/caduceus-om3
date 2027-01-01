---
date: 2026-12-29
status: emulator
areas: [films, stock-reuse]
branch: feature/films-native
issues: [203]
---

## Film names as live text, and the plan

The native films prototype ([films as native COLOR profiles](2026-12-25-films-as-native-color-profiles.md),
`experiment/films-native-203`) moves onto `main` as `feature/films-native`.

**Why it cannot go over as it is.**
- Its card part is 426 KB, 396 KB of it pictures: a "FILM n" picture in each of 9 stock picture kinds for 20 films.
- `main` already fills ext11 to ext15 (about 397 KB) and its scratch RAM runs to 0x6103ef00, so the pictures have no
  room.
- `main` keeps films as a layer over COLOR 1 to 4 (5 films on each, `LIDX`, `fl_set`, `fl_sw`), and about 20 files in
  `firmware/src` follow that.
- 7 stock sites are hooked by both: 0x60457578, 0x6111341e, 0x61152282, 0x6129ba07, 0x610f56a6, 0x610f5611, and
  0x611c3cba inside `hook_rsp`.

**Decided (2026-12-29):**
- Film names: first decided as live text in the camera's font. Changed the same day: `main` already makes the
  "FILM n" pictures on the camera (`fl_mk`, `filmlist.s`: a stored "FILM" line and digits 0 to 9 in the COLOR cell's
  style, camera-tested) for the strip, the left column and the quick menu. Native films reuse it and extend it to the
  places it lacks (the shooting screen, the RAW edit lists). The live text findings below stay for a later try.
- The move to COLOR 5 to 24 goes ahead. `patch.py` converts the films and edits on the card, and the firmware converts
  the camera's own copy once at the first start.

**Where the text goes (om-emu, stock image).**
- The Picture Mode page's strip draws each "COLOR n" cell with the draw by descriptor 0x610eaf3d (a0 gc, a1 -> ->
  descriptor, the box packed y << 16 | x at (12,sp) and (16,sp)). The cells are at x 232, 344, 456, 568, y 517..592.
  The draw by id 0x610eb153 goes through 0x610eaf3d too.
- The strip does not call the picture lookup 0x610f5611 when it opens, so a hook on the lookup alone cannot reach it.
- The GUI bitmap draw 0x610f784f draws the strip's four cell frames (a0 the layer, a1 the same frame each time), not
  the labels.
- So one hook at 0x610eaf3d can draw a film's name with DrawText 0x610e7818 into the same gc and box. `rowtitle.s`
  draws camera-font text into a stock gc this way (camera-tested). Its font calls (GcSetFontById 0x610f459d, 0x610f4647,
  0x610f50d1) set the font as the camera's text objects do. Without them the text came out bolder and bigger.
- Open: the other 8 picture kinds are expected to go through 0x610eaf3d too. Only the strip was traced. Which font and
  size match the COLOR lettering is for the camera to show: om-emu draws text in a stand-in font.

**Plan.** Each step is checked in om-emu first.
1. Films as COLOR 5 to 24 on `main`'s firmware, with live names. The prototype's pick, edit, reset and restart checks
   pass.
2. The lists made at run time from the camera's own, with no stock data in the package.
3. `main`'s film features moved to the film's number one group at a time: modes, WB, ISO, curves and mix, grain,
   playback and EXIF, video. Each group's `emu_test` tests pass.
4. The move over: saved films, `EDITS.BIN`, custom modes. New tests start from a card saved by the current release.
5. The full suite, then a draft PR for the camera test.

**Room for the films' early code (build, om-emu, 2026-12-29).**
- Sections load in order 1 to 10 at start-up, and section 2's settings load can run before section 6 is in
  ([boot loop](2026-11-17-crop-round-7-the-boot-loop.md)). The prototype's early part hooks section 2 and lives in
  section 1's tail, which `main` had filled (1740 of 1744 B).
- `ed_get`, `ed_default` and `ed_set` with `s_cur`, `s_dirty`, `s_bad` and `s_stock` (766 B) moved from `.ext1` to
  `.ext15`. Every jump into them is in section 6's extension, plus `s_look` in `.ext3`, which only `ed_set` enters (a
  scan of the build's `dc` / `dd` targets). `.ext1` is now 976 of 1744 B. The 16 static checks, `boot-smoke` and the
  four color wheel tests pass.
- Then `ed_trig`, `ed_init`, `hl_lut`, `k_cur`, `pf_dflt` and `lk_hold` (296 B) to `.ext15` too: every jump, call, word
  and immediate naming them is in section 6, 7 (the COLOR editor records' words), 9 or 10. `.ext1` is 680 of 1744 B.
  The early part needs about 900 B (480 of them the films' stored rows). The 16 static checks, `boot-smoke`,
  `hue-lightness-follows-the-look`, `wb-reads-give-the-film-shift-on-color`, the four color wheel tests, the two
  `film-kept-*` tests, `film-reset-keeps-the-colors-own-settings` and `color-name-info-end-held-resets-nothing` pass.
- SD card build: only the loader is flashed. `CADUCEUS.BIN` writes the release's `.ext1` after every section is in, so
  none of it runs early. The early part has to join the flashed loader, as the prototype's `card_build.py` does. Users
  of the SD card build then flash once.

**Step 1a: the early part in `main`'s firmware (build, om-emu, 2026-12-29).**
- `firmware/src/filmearly.s` in `.ext1`: the films' stored rows, the four converters, the refresh, the shown-id lookup,
  and the settings list load (the prototype's `video_load` and `mode_load` in one, `fe_load`). Seven hooks in section 2,
  each over the stock bytes `build.py` checks. 1016 B: `.ext1` is 1696 of 1744 B.
- Every hook passes a stock picture mode straight on after a few compares. Only a film's mode (66 to 85) takes our
  path, so a camera with no film stored runs as before. No film can be picked yet: the card part comes next.
- The 16 static checks (with the seven hooks added to `hooks.json` and the index), `boot-smoke`, both `film-kept-*`
  tests and `video-picture-mode-lists-color-1-to-4` pass.

**Step 1b design (analysis, 2026-12-29).**
- The prototype builds each film's 18 picture-mode values into the code (`BUILT`) and copies them into the camera's
  settings image (`SAVED`) when the film set changes. The camera then keeps a film's edits itself.
- `main` keeps each film as a 64 B `LOOKS.BIN` record from the card or camera memory, with its edits in `EDITS.BIN`,
  and `fl_set` writes the record's 18 values into COLOR k through `pf_ids` (`editor.s`, record offset per setting).
- So on `main`: when the films load, fill `FE_SAVED` (M + 0x3C100) from the records through `pf_ids`, and name the set
  by a word that changes with the records (in place of `BUILT`'s). The camera keeps the edits of those 18 values.
- The extras (curves, mix, grain, WB, ISO, the edits' other fields) stay in `main`'s records and code, keyed by the film
  that is on: picture mode 66 + j in place of `LIDX` and COLOR k. That is step 3.
- The prototype's `film_get` takes over the body of 0x603f0111, which `main` also calls as `sget`; `main`'s own reads
  then see films too.
- `main`'s list already has the prototype's shape: item 111's three option lists `fl_l0` / `fl_l1` / `fl_l2` and
  setting 901's value table `fl_rec` (`filmlist.s`) are stock's rows (copied by `build.py`) plus a row per film, with
  `fl_str` names and `fl_mk` pictures. Its film values are stand-ins, `FV0` + j = 100 + j, that `fl_set` turns into
  COLOR k and `LIDX`. Native films use the real picture modes 66 + j there and let the camera store them through
  `filmearly.s`. So step 1b changes the values and takes out the COLOR k / `LIDX` play, rather than adding the
  prototype's lists.
- Step 2 is likely not needed: `patch.py` builds the package on the user's computer from their own firmware file, and
  `main` already copies stock rows into the build (`fl_l0`). The rule is no stock bytes in the repo, not in the build.
