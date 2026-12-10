---
date: 2026-11-09
status: emulator
areas: [split-tone]
branch: feature/v0.26-split-tone
seq: 41
---

## Split toning sp1: two wheels (2026-11-09; emulator only, camera test next; branch feature/v0.26-split-tone)
- Owner: "two wheels ... set the color and strength of the tone", the wheel's 12 colours, about 3x the probe.
- Engine (st_run, ext11): K = st_k[colour] x strength per channel (st_k: 12 colours x R G B, 4.8 Cb/Cr units at the
  weight peak per step; colours as HSV hues Y 60, O 35, OR 18, R 0, M 310, V 270, B 235, BC 205, C 180, GC 155,
  G 120, YG 85); slot +55 / +56 Shadows colour 0..11 / strength -5..5 (minus = the opposite colour), +57 / +58
  Highlights, of the effective COLOR; both 0 -> nothing. Curves kept rising by a running max (the 256 and the 64
  entries apart). Probe gate (COLOR 4) gone.
- Wheel pages: axis 5 Shadows, 6 Highlights; INFO cycle Color -> Color All -> Hue -> Luminance -> Shadows ->
  Highlights -> Color (k_step, W_TONE). sl_get / sl_set misses go to tn_get / tn_set (ext11) and the wheel drawing's
  48 reads to tn_poly (build.py) before ed_get / ed_set / ed_poly. A colour reads its strength when it is the page's
  colour, else 0; setting a non-zero value makes that colour the page's (with that strength), 0 on the page's colour
  turns it off. tn_get also restores the camera's dial label on the Color pages (else "Highlights" stayed there).
- Labels: dial label "Shadows" / "Highlights" (LABELS.BIN labels 27 / 28, XL_N 29, xb_vl); guide "Tone [INFO]"
  (GUIDES.BIN stream 3, the hidden Extras page's slot; 2836 B), gd_set maps pages 5 / 6 to stream 3.
- Files: LOOKS.BIN record +53..+56 (pf_lo -12 / -5 / -12 / -5; pf_bt pairs 53..56 <-> slot +55..+58, moved to ext3;
  pf_capto copies through pf_bt now, so EDITS.BIN and the '*' include them); BUNDLES.BIN ranges +55 0..11, +56 -5..5,
  +57 0..11, +58 -5..5 (build.py range_table). Older firmware rejects a LOOKS.BIN with these set (Control Panel
  "v0.26 or later" export only).
- Sizes: ext11 63552 of 65536, GUIDES.BIN 16068 of 16448, LABELS.BIN 12700.
- Emulator (outsp1): engine (research/splittone/probe_test.py with slot bytes): Cyan 5 / Orange 5 -> grey at input 16
  Cb +2.2 Cr -16.7, input 128 Cb -15.1 Cr +7.1, black / white unchanged, rising, second pass unchanged; strengths 0
  -> untouched; strength 11 clamped to 5. Pages: INFO reaches axis 5 / 6, the rear dial sets colour + strength, the
  front dial moves the cursor only; dial label descriptor "Shadows" 1380 B / "Highlights" 1804 B, guide 2836 B, the
  stock label back on Color; half-press save status 1; BUNDLES.BIN keeps 0/2/11/1 over a reboot; a film's values
  from LOOKS.BIN load with the film, changes kept over film switches and written to EDITS.BIN record 0.
- Control Panel: Look.split {sh_color, sh, hl_color, hl}; export "v0.26 or later (split toning; test build)" (fw 25)
  writes +53..+56; two wheels in the editor (click a colour, strength slider); the preview bends R, G, B the same way
  (src/split.ts); films.py `split=(shadow colour, strength, highlight colour, strength)`: Portra 400 / 800,
  CineStill 400D, Vision3 250D BC 1 / O 1; CineStill 800T C 2 / O 2; Kodachrome 64 B 1 / Y 1; Pro 400H C 1;
  Superia 400 G 2; Fuji C200, Fuji Eterna GC 1 (analysis: our own, to tune on the camera).
- Package sp1: E1479999.BIN 5a49c741…, GUIDES.BIN 238f5f4e…, LABELS.BIN ee0dc195…, LOOKS.BIN 742c70b2… (the 20
  films with toning, fw 25). New camera pictures ("Tone [INFO]", "Shadows", "Highlights") sent to the owner.
- Owner (2026-11-09): the new pictures ("Tone [INFO]", "Shadows", "Highlights") "look good, but it will depend on when it is in camera": approved for the camera test, final OK after seeing them there.

### sp1 camera result and sp2 (2026-11-09)
- **Camera (owner, sp1): "it's working, but with a big bug"**: with split toning on, changing the shooting mode
  (silent mode) and then half-pressing **restarts the camera**. Owner's fixes: guides "Shadows" / "Highlights"
  instead of "Tone"; the small dial label stays the camera's ("Vivid").
- Cause (analysis / guess, not reproduced: the emulator does not run that pass): st_run bent the tables on every pass
  through the stage list with key 11 / 12, after only an R = G = B check; another pass (silent mode's half-press)
  with an output whose +1252.. are not the gamma tables (equal by chance, e.g. zero) would get 1920 B written into
  something else. sp2 gates, in order: key 11 / 12; **R+14 = 0x1000 (still development)**; **O+3172 / 3176 / 3180 =
  O+1252 / 1892 / 2532** (the copier's own pointers: the tables are real); P valid; some COLOR slot has a strength
  (only then the getter); then the profile, K, and R = G = B. Emulator: toned as sp1; R+14 = 0 -> untouched.
- Guides: TONES.BIN ('OM3S', two streams "Shadows [INFO]" 3964 B / "Highlights [INFO]" 4396 B, 8380 B; GUIDES.BIN
  has no room: its malloc cap), loaded once per power-on at the half-press load (pf_load -> fl_mk2 -> tg_load,
  then fl_mk), kept at tg_ptr (ext11 RAM). gd_set -> tg_sel puts the page's picture in the guide descriptor; gd_sel
  first puts the camera's back when ours is there (so gd_set takes the descriptor as stock again). No TONES.BIN ->
  the camera's guide on those pages. The dial label code from sp1 is gone (LABELS.BIN back to 27 labels, = v0.25's
  d6c1b4ab…); GUIDES.BIN leaves the hidden Extras stream out too (13216 B, 3.2 KB free).
- Emulator (outsp2): Hue 2708 / Luminance 4052 / Shadows 3964 / Highlights 4396 / back to the camera's 4022 on Color;
  dial label the camera's throughout; values set on both pages; half-press save status 1. Without TONES.BIN: the
  camera's guide on pages 5 / 6, no fault.
- Package sp2: E1479999.BIN 6245db90…, GUIDES.BIN 2fffcee5…, LABELS.BIN d6c1b4ab…, TONES.BIN a5cd04e9… (LOOKS.BIN on the card kept).

### sp2 camera result and sp3 (2026-11-09)
- **Camera (owner, sp2): still restarts.** Owner's recipe: adjust COLOR 1's HSL, switch to silent mode (the photo is
  taken fine), then open COLOR 1 to adjust it -> restart. Also: the '*' stays when everything is back at 0, and
  holding OK does not reset everything.
- **Reproduced in the emulator, and also on the released v0.25 (fx3 = outrel): not split toning.** Tokens
  `s1 ok ok down info info main+2 s1 wait ok down down ok right ok s1 wait ok up up ok`: fault in gr_is
  (0x60f4b29b, `movhu (4,a0)` with a0 = 0x20041001) at Picture Mode's first update. Cause: sc_cap took any holder
  that loads scene 456 as the WB grid's holder (gr_cont); the drive mode list (FUNC_DIRECT, 0x....) uses 456 for its
  bottom bar too, then goes away; Picture Mode's first update read the freed holder. Fix: gx_map keeps the state it
  sends the GUI to (gr_st); sc_cap takes the holder only when that is Picture Mode (0x0418). Emulator: the recipe
  runs without a fault; the WB row's grid shows before and after the drive mode change.
- '*': ed_isdef read slot +52..55 as a word, so a split toning colour byte (+55) with strength 0 counted as a change;
  now +52, +53, +54 and the strengths +56, +58 (not the colours). tn_set clears the colour with the strength.
  Emulator: '*' on COLOR 1 / HSL with Shadows 1, gone at 0.
- Hold OK on the wheel / COLOR n cleared slot +0..54 only: now +0..58 (split toning too). Emulator: Hue and Shadows
  back to 0.
- The still-only engine gates of sp2 stay (harmless; the silent-mode report was this grid bug).
- Package sp3: E1479999.BIN 8fdec5af…, GUIDES.BIN f1d60781…, LABELS.BIN d6c1b4ab…, TONES.BIN a5cd04e9… (as sp2).
- **v0.25 has the drive-mode restart too** (the WB grid row): fix it in the next release (or a v0.25.1).

### sp3 camera result and sp4 (2026-11-09)
- **Camera (owner, sp3): the fixes work** (no restart with the drive-mode recipe, '*' and hold-OK reset right) and
  split toning works in photos; **not shown in live view**.
- Analysis: sp2's still-only gate (R+14 = 0x1000) excludes any other pass; the restart that prompted it was the WB grid
  holder (sp3). The emulator does not run live view's image processing (no hits at tone / st_run / hl_pp while idle in
  live view), so whether live view passes through this stage is a camera question. sp4: ST_STILL 0 (the gate off);
  the copier-pointer check and R = G = B stay. Emulator: stills as before; a request with R+14 = 0x2000 is toned too;
  the restart recipe still runs clean. Open: whether live view uses this stage at all; whether its copy is skipped
  when the curve object is unchanged (then a strength change would show only after the curve is copied again).
- Package sp4: E1479999.BIN 34df5bf6…, GUIDES.BIN 1189c811… (LABELS.BIN, TONES.BIN as sp3).

### sp4 camera result and v0.26 released (2026-11-09)
- **Camera (owner, sp4): works.** Split toning shows in live view as well as in photos, and nothing broke (camera-tested).
  So live view does pass through the tone stage with the copier pointers set, and `ST_STILL 0` is right.
- Released as v0.26 from build sp4 (`feature/v0.26-split-tone`): the branch rebuilds sp4 byte for byte
  (E1479999.BIN 34df5bf6…, GUIDES.BIN 1189c811…, TONES.BIN a5cd04e9…, LABELS.BIN d6c1b4ab…), and
  `patch.py --release v0.26` reproduces the same files. Optional LOOKS.BIN e742c70b… (the 20 films, fw 25 export).

### The 20 film sims: tuning draft 1 (2026-11-09)
- The owner tuned the 20 in the Control Panel from colour checker photos (fixed light, one photo per film) and sent the
  set as a looks link. Taken into `webapp/scripts/films.py` as `TUNED` (hue / light / sat, WB, tone, split): the
  recipe still gives Contrast, `SHARP` the Sharp, and a film without a split in the link keeps its recipe's.
- Owner's choices (2026-11-09): Contrast and Sharp were 0 in the link (six names were shortened the way the old share
  codes did, which drop those settings), so the old values stay; Gold 200's Sharp −1 was set by the owner and is kept.
  Seven films without a split tone in the link (Portra 400, Kodachrome 64, Pro 400H, Superia 400, CineStill 400D,
  Fuji C200, Vision3 250D) keep their old one. Checked: every film's colours, WB, tone and split equal the link's
  apart from those.
- Status: Control Panel defaults only (live 2026-11-09); the v0.26 release's optional `LOOKS.BIN` is still the
  earlier set.


### WB -7..+7 in LOOKS.BIN: test build wb7 (2026-11-09)
- Owner: the camera's WB shift goes −7..+7; the Control Panel stopped at ±5. Found (code): `pf_lo` limits LOOKS.BIN
  record +37 / +38 (A-B / G-M) to −5..5, and the range check refuses the **whole file** when any byte is out of range
  (`pf_load` returns 1, no films). The camera's own WB row and `wb_get` already go ±7.
- Emulator: v0.26 (34df5bf6) with a LOOKS.BIN whose FILM 1 has WB +7 / −7: bank not loaded (LPTR 0); the same card
  with the normal 20 loads (control). Build wb7 (`pf_lo` +37 / +38 = −7): the ±7 file loads (LPTR set). Emulator only.
- Package wb7: E1479999.BIN dec03d2f…, GUIDES.BIN d2476a54… (LABELS.BIN, TONES.BIN as v0.26). To be v0.26.1 after a
  camera test. Control Panel (live): WB −7..+7; export "v0.26.1 or later" (fw 26) keeps it, older settings save ±5.
- Same day: the preview's grain was too strong (owner: tool Med ≈ camera High): GRAIN_S 24 / 44 / 68 (analysis from the
  owner's comparison; camera texture gains 448 / 832 / 1280).

### wb7 camera result and v0.26.1 released (2026-11-09)
- **Camera (owner): wb7 works** (camera-tested): a `LOOKS.BIN` with WB past ±5 loads.
- Released as v0.26.1 from build wb7: the branch rebuilds it byte for byte (E1479999.BIN dec03d2f…, GUIDES.BIN
  d2476a54…), and `patch.py --release v0.26.1` reproduces the same files. Optional LOOKS.BIN 26998eeb… (the tuned 20).

### fernandezk26's fork: SD loading without a half-press, and the EDITS.BIN bad-bytes bug (2026-11-09)
Fork: github.com/fernandezk26/camera-stuff (Apache-2.0), branches `sdload/v0.26.1` (tag v0.26.1.1), `wbrecall/v0.26.2`,
`wbrecall/v0.26.3`. By their own notes everything there is emulator only.
- **SD loader** (their commit 3ec4ff8, taken as is; `docs/SD_LOADER.md`): a worker task (SDLOAD, priority 56, 2 KiB)
  polls every ~100 ms until the section masks and the card word allow a load, then wakes the HLS_EVENT task, which runs
  our own `pr_gate` (same once-per-power-on gate as the half-press). Hooks 0x60af0fb9 and 0x60af101c (stock calls).
  `nm_load` / `nm_pick` / `nm_path` moved from ext4 to ext11 for room.
- **Bug they found (in our v0.26 / v0.26.1):** EDITS.BIN records saved by v0.24 / v0.25 hold heap leftovers in
  +53..+63 (the image block was never zeroed; `pf_capto` did not write those bytes then). v0.26 reads +53..+56 as split
  toning. Seen in the owner's own card files (analysis of the 2026-11-09 card copy, not in the repo): 9 of 20 film
  records with out-of-range split bytes, and BUNDLES.BIN slots 2 and 3 carrying them.
  **Emulator, v0.26.1 (dec03d2f) with the owner's card files:** choosing FILM 9 gives slot tone 45/109/237/-113 and the
  half-press save writes it into BUNDLES.BIN. **Build sd1:** the same steps give 0/0/0/0 in the slot and in BUNDLES.BIN;
  a real split tone (FILM 5: 8/2/1/2) is kept.
- **Our port of the fix** (their v0.26.3, without its stored-WB parts): `fl_mk` zeroes the whole SP_BLK; `tw_san`
  (after EDITS.BIN's CRC passes) zeroes a record's +53..+56 as a group when out of range, +57..+62, and +63 on films;
  `ed_save` runs `sd_san` (sd_check's own table) over its image before the CRC. Difference from theirs: `tw_san`
  sign-extends the strengths before the range test (theirs reads them unsigned, which zeroes every negative strength:
  worth telling them). We did not take their per-slot `sd_san` after each film load (the three above cover it).
- **Build sd1** (branch `feature/v0.26.2-sdload-ff`): E1479999.BIN 0b676068..., GUIDES.BIN 43981bd4...; LABELS / TONES as
  v0.26.1. Emulator: card block published within 500 ms with no key (`session_autoload.mjs`, masks written by the
  harness); wheel pages, split toning set, drive-mode recipe run without a stop. **Emulator only.** Only a camera can
  show: AF / shooting while the worker polls, no card, card pulled, power cycles.
- Emulator note: this om-emu has no `PlaySession.lab_created`; the scripts push the worker's entry onto
  `CA_TASK_ENTRIES` instead (`OM_WORKER_ENTRY=<sdl_worker_entry>`, 60a8f623 on sd1). Needed for every session with
  this firmware.
- Their stored WB mode / Kelvin per film (v0.26.2 / v0.26.3) is not taken yet (owner: later, and with a Control Panel
  control). Space after sd1: see build output (ext11 nearly full); halation will need room.


### sd1 first camera result (2026-11-09)
- **Camera (owner): sd1 "works and works well"** (camera-tested, first look): films load without a half-press. The owner
  keeps testing before any release; no detail yet on AF / shooting speed, no-card start, card pulled, or the films that
  had bad bytes. Not released: wait for the owner's go-ahead.

### sd1 quirks on the camera, and sd2 (2026-11-09)
- **Camera (owner, sd1):** (1) after power-on live view does not show the film's look, and the shooting screen reads
  "COLOR1*" where Picture Mode shows FILM 5 (owner's photo); (2) on the super control panel the dials on the Picture Mode
  cell step through COLOR 1–4 only, not the films (a wish, not a regression).
- (1) Analysis / guess: live view and the shooting screen are built before the worker's load publishes the block, and
  nothing rebuilds them (the half-press used to). The emulator cannot show this (it runs no live view, and its start
  screen is drawn after the load: FILM 5 shows there).
- **sd2** = sd1 + `sdl_poke` (ext11) after the automatic `pr_gate`: when the block is published and the picture mode is
  COLOR k, the wheel's cursor setting 2197 + k is re-written with its own value (GetValue + SetValue through the facade,
  the editor's own poke after an edit). E1479999.BIN 12993ce6…, GUIDES.BIN da30267c…. Emulator only: the poke runs once
  after the load, DIRTY stays 0, the session goes on (Picture Mode, wheel, half-press). Whether live view and the label
  follow is a camera question; the SetValue runs on the HLS_EVENT task, not the GUI's (watch for a hang).
- (2) not started.
- **Camera (owner, 2026-11-09), flashing from sd1:** holding OK and switching on did not start the update at first (the
  camera just started); pressing OK before switching on and holding ~10 s did. Not known whether sd1 narrows the window
  (its receive hook loads the card on the OK key message, and the worker loads early) or it was the timing of the press:
  an open question. To settle before a release: flash a few times from the released build and from sd2 and compare; if
  the loader is the cause, drop its OK trigger and delay the worker's first load.
- **Camera (owner, 2026-11-09): sd2 "works well"** (camera-tested): after power-on, with no half-press, live view and
  the shooting screen follow the selected film. No hang reported. Still open: the flash-entry question above, and the
  longer test (AF / burst speed, no card, card pulled, power cycles). Not released.

### Super control panel: dials through the films (sd3 draft, 2026-11-09; emulator only, not for the camera yet)
- Owner: on the super control panel the dials on the Picture Mode cell step COLOR 1–4 only; wanted: the films too.
- Found (disassembly + emulator WATCH): the step is 0x611c6e44 (called from 0x611c59fd). It reads GetValue(111)
  (return 0x611c6e79) as "where am I", GetValue(897) -> the key into its own table at 0x615384b4 (6 x {key, count,
  default, records}; records 20 B {0, value, 0, 0, availability id}); entry 5 = key 901, COLOR 1–4 at 0x61538464. The
  helpers 0x611c74e0 / 0x611c75ce pick the next / previous record that is available (GetValue(availability id) == 1 and
  facade vtable +40 (id, value) == 1), then SetValue(901, value).
- sd3 draft: entry 5 -> `fl_scr` (ext11: the stock four, then FV0 + j with FLB + j; build.py asserts the stock entry),
  and `fl_get` answers the film value to the caller 0x611c6e79. **Emulator: the dials now go COLOR 2, 3, 4, FILM 1, 2,
  3 … and back with wrap (FILM 20, 19 …); SetValue(901, FV0 + j) -> fl_set loads the film (LIDX follows).**
- **Not solved: the cell and the title do not redraw when the step stays on the same COLOR** (FILM 1 -> FILM 2: both on
  COLOR 1, the picture mode value stays 54; no picture / title request follows: WATCH on ic_get / st_get). Tried, no
  effect in the emulator: (a) the editor's poke (SetValue 2197 + k with its own value) from fl_set; (b) the manager
  called twice (another COLOR, then COLOR k). (c) Answering the film value to the GUI's value cache (GetValue from
  0x610fd979) made it worse (the cell has no choice for an unknown value; the title stuck). Next idea: teach the
  panel's cell the film values (its value -> picture / title choice tables, as fl_l0..2 did for the Picture Mode screen),
  then (c) becomes right. The panel's own redraw after a step: 0x611c5a68.. (`0x611c65ec`, `0x612970e8` with 8000).
- Space: ext11 65248 of 65536 with the draft.

### sd3: the super control panel's label follows the film (2026-11-09; emulator only)
- Why nothing redrew: the panel's update (0x61157c..: widgets 200..204 from its model bytes) sets the Picture Mode
  cell's choice with `call 0x6128abe0` at 0x61157d30 (a0 widget, d0 16..19 for COLOR 1–4), and the title's string id
  (2755 / 2756 / 2757 / 4769) through 0x6128b0fd -> 0x6128b1d3 `call 0x6128ab86,[],4` (found with a value trace:
  sess7 `WVAL=2756 WRANGE=610c0000,612a0000`). Both setters do nothing when the value is the one they hold, and a film
  step inside one COLOR changes neither.
- Fix: `fl_set` sets two flag bytes (`fl_scf`, `fl_scf + 1`) when a film is switched. `fl_scw` (hook `.hook_scw`,
  0x61157d30, the same 7-byte call) sets the neighbouring choice (d0 ^ 1) first when the flag is up, then the real
  one; `fl_stw` (hook `.hook_stw`, 0x6128b1d3: the 5-byte call + its 3-byte `jmp 0x6128b2c6` replaced by `jmp fl_stw`
  + 3 nop) sets another of the four title ids first. The pictures / the name are asked again (fl_scp / fl_tt).
- **Emulator:** dials on the cell: COLOR 1 -> 2 -> 3 -> 4 -> FILM 1 (Portra 400) -> FILM 2 (Gold 200) -> FILM 3
  (Kodachrome 64), back, COLOR 4 ("Color Profile 4"), and before COLOR 1: FILM 20 (Agfa Ultra 100); cell and title
  right at every step; Picture Mode then opens on FILM 20 and the shooting screen reads FILM 20.
- Build sd3 = sd2 + this: E1479999.BIN / GUIDES.BIN checksums in the commit message. ext11 65392 of 65536 (144 left).
  0x6128b1d3 is a general text-widget path (every title set through 0x6128b0fd goes through fl_stw's flag test).

- **Camera (owner, 2026-11-09): sd3 "looks good so far"** (camera-tested, first look; the owner keeps testing). Not yet
  reported: whether the flash started on the first try, and titles elsewhere in the menus. Not released.
- **Camera (owner, 2026-11-09):** flashing sd3 from sd2 started normally ("flashed fine"), nothing odd in the menus so
  far. So the one failed start from sd1 looks like the timing of the press, not the loader (one good flash from a
  loader build; keep an eye on it).

### Grain + RAW+JPEG: the camera goes black after the photo (owner, 2026-11-09, on sd3)
- **Camera (owner):** with image quality RAW+JPEG, a photo with Film Grain (Low, Med or High alike) is saved, then the
  screen goes black, the camera tries to restart and freezes (battery out). JPEG only: fine. All the owner's grain
  tests so far were JPEG only. FILM 1, Contrast −1, Blk +1, WB A2, Sharpness −1 when found; the grain level does not
  matter. GitHub #12 (2026-11-09, "the image gets recorded, but then black screen and crash", glow + grain) reads the same.
- Not known: whether v0.25 / v0.26 / v0.26.1 do it too (likely: the fast grain route is unchanged since v0.25, and
  sd1–sd3 do not touch it), and why. The fast route gives a COLOR still Grainy Film II's work list and texture
  (`xb_wl`, `xb_tex`, `xb_dev`, `xb_c1e`); a RAW+JPEG capture presumably runs another development (the RAW's
  preview) or a different list through the same hooks. Analysis / guess; the emulator does not develop photos.
- The v0.21–v0.24 CPU grain was used with JPEG+ORF on 2026-11-07 (photos PB071392 / 93) without this.
- Dead end while looking for a way to tell RAW from the settings: the emulator docs' MODE_RAW (22) is about the mode
  dial's custom banks, not the image quality; the panel's image-quality cell (cursor id 861) does not open in the
  emulator. Getters during the capture are risky (v0.24's restart).
- Plan: a logging build (the fg1–fg3 GLOG logger on the current branch) and two grain-off photos from the owner, one
  JPEG and one RAW+JPEG, to see what the RAW capture adds; then keep the texture route off those requests (CPU grain
  or no grain there). Until then: grain with JPEG only.
- **Logging build lg1** (2026-11-09): sd3 with `XB_LOG 1` (not committed as the default). Firmware identical to sd3
  (836cafd6…), so GUIDES.BIN only: 43f35661…, 13756 B. Emulator: boots, Picture Mode, the half-press save runs. Run
  asked of the owner (as fg2 run 3: a row changed and back before the first and the last half-press): JPEG grain off,
  RAW+JPEG grain off, JPEG grain Low; then GLOG.BIN from the card. Afterwards sd3's GUIDES.BIN (c6b6728d…) back.
- **lg1 result (camera, 2026-11-09; GLOG.BIN decoded with `research/grain/glog3.py`):** a JPEG photo is one capture
  (key 11, 6 requests: 2 kind 0 + 4 kind 3). A RAW+JPEG photo is **two captures**: the same key-11 one, then a second
  with **key 2** (context 2, 4 requests) at 3200 x 2400 (request +1100 `0c80`/`0960` against `1440`/`0f30`): the
  RAW's preview JPEG (analysis). All key-11 requests are configured before the second capture's mark.
- **Fix try rj1 (2026-11-09, analysis / guess until the camera says):** the grain state is global and every job reset
  it: `xb_su` cleared `xb_tx` and moved `xb_S`, `xb_wl` cleared `xb_sw`, also for the key-2 job, while the JPEG's
  textured job (Grainy Film II's list, combiner 1 answered by `xb_sel2` only while `xb_tx` = 2) may still be running.
  Now only a COLOR job (job+5352 = 11) touches that state; and since the state can then outlive other jobs,
  `xb_dev` (attached case) and `xb_sel2` also require the request key 11. GUIDES.BIN only: 13248 B, sha256 70139a8f…;
  firmware unchanged (836cafd6…, = sd3). Emulator: boots, block loads, films step (it cannot develop a photo).
  On the owner's card 2026-11-09 (checksum verified). Test: RAW+JPEG with Grain; JPEG-only Grain; a non-COLOR
  picture mode after a grain photo. If it still freezes: log the order of `xb_cap` / `xb_wl` / `xb_su` calls.
- **rj1 camera result (owner, 2026-11-09): works; all four checks run** ("It took them and I did try all those").
  Photos on the card, centre-crop fine-detail measure (residual against a 3x3 blur, 8-bit rms): PB091584 RAW+JPEG
  light grain 8.6; PB091585 RAW+JPEG heavy grain 23.0; PB091586 JPEG only heavy grain 22.8 (same as the RAW+JPEG
  one); PB091587 JPEG no grain 5.1; PB091588 RAW+JPEG no grain 5.3 (clean after the grain photos). Each RAW+JPEG
  shot has its ORF. Keep rj1's GUIDES.BIN (70139a8f…) with sd3's firmware; goes into v0.26.2.

### sd4: "FILM N" missing from the shooting screen when COLOR k itself is changed (owner, 2026-11-09)
- **Camera (owner):** "if color profile 1 has had edits made, it shows up on the viewfinder for any of the film sets":
  the screen reads COLOR 1 (with its '*') instead of FILM N. Not caused by the rj1 grain change (firmware was sd3's).
  The owner's EDITS.BIN had record 20 (COLOR 1's own settings) valid with its changed flag (+63) set.
- **Found (disassembly + emulator trace with the owner's card files):** the shooting screen's label builder
  (0x61234c9d..) asks "COLOR changed?" (0x6129ba07, return 0x61234cb2; fl_pmod answers COLOR k's own flag there) and
  on 1 swaps in the '*' pictures **15710..15713** for COLOR 1–4. ic_get sent only 15706..15709 to fl_lvp.
- **Fix (sd4):** ic_get sends 15706..15713 to fl_lvp, which takes k = (id - 15706) & 3. A film reads "FILM N" on the
  shooting screen whether or not COLOR k's own settings are changed (no '*' there for a changed film: not drawn yet).
- **Emulator (owner's card files):** the request for 15710 now reaches fl_lvp and fl_sp draws FILM 1, FILM 2 after a
  switch. Build sd4 = sd3 + rj1 + this: E1479999.BIN 4add99d3…, GUIDES.BIN 92b67919… (13248 B); ext11 65392 of 65536.
  On the owner's card 2026-11-09 (DCOLYMP + OM3MOD/GUIDES.BIN, read back and checked by sha256). Camera: pending.
- **Camera (owner, 2026-11-09): sd4 "everything works!"** (flashed; FILM N shows with COLOR 1 changed; camera-tested).
- **Released as v0.26.2 (2026-11-09, owner: "Lets push out a .26 update"):** sd4 = `releases/v0.26.2`
  (`patch.py --release v0.26.2` rebuilds E1479999.BIN 4add99d3… byte for byte; GUIDES.BIN 92b67919…). Credit to
  fernandezk26 in the README, CHANGELOG and release notes. Not yet told to fernandezk26: their `tw_san` reads the
  strengths unsigned (ours sign-extends). Issue #12 reply: still waiting for the owner's "post it".

### Session wrap-up (2026-11-09, after the v0.26.2 release)
- Owner's camera and card are on v0.26.2 (sd4). Card cleaned by the owner (DCOLYMP empty, test files, the old backup
  folder and the test photos removed); OM3MOD holds the v0.26.2 card files and the owner's films / changes.
- Open, in the owner's hands: (1) the issue #12 reply (say the RAW+JPEG fix is in v0.26.2) waits for "post it";
  (2) a note to fernandezk26 that their `tw_san` reads strengths unsigned (not sent, not drafted).
- Open, technical: a changed film shows no '*' on the shooting screen (15710..15713 answered with the plain "FILM N");
  the one flash that did not start from sd1 (not seen again on sd2, sd3, sd4); firmware space: ext11 has 144 B left
  (halation needs ~1.8 KB: more proven space or a move into the GUIDES.BIN block first).
- Next on the list (owner): per-film WB mode / Kelvin with a Control Panel sidebar control; then halation, custom crops.
- Tool note: the Mac shell bridge could not reach the card after it was re-inserted mid-session (listing and copying
  still worked; deleting did not). A fresh session with the card already in restores it.

### Control Panel: colour chart "light box" (2026-11-09, branch feature/chart-lightbox; not published yet)
- Owner: a colour chart whose light can be changed (sun angle, brightness, shadow / cloudy, street lamp, fluorescent)
  and camera WB options "like in camera so we can see the film sims at different K values".
- Built: `webapp/src/lightbox.ts` (drawn 12 x 5 chart: greys, the 12 wheel hues at three strengths, skin tones,
  everyday colours; light = Kelvin + green/magenta tint + colour-showing factor; camera WB = Auto / Sunny 5300 /
  Shadow 7500 / Cloudy 6000 / Incandescent 3000 / Fluorescent 4000 / Flash 5500 / CWB 2000-14000 K; sun height sets
  the sun's Kelvin; Shadow puts part of the chart in blue skylight; lamps fall off from the centre). A thumbnail
  "Colour chart" after the sample photos, its controls under the thumbnails; settings kept in the browser.
- Status: a model (analysis / guess), not measured against the camera. The WB preset Kelvin values are from memory of
  the OM menu: **confirmed by the owner 2026-11-09** (Sunny 5300, Shadow 7500, Cloudy 6000, Incandescent 3000,
  Fluorescent 4000, WB Flash 5500). Custom Kelvin: a typed field (2000-14000) next to the slider (owner's ask).
- Sun: a time-of-day arc in place of the height slider (owner's ask: "an arc with times on it, noon at the very
  center"): 6 AM to 6 PM in 15-minute steps, height = 70° x sin, Kelvin from the height (2500 K at the horizon,
  5500 K at noon); the Shadow comes from the right until noon, from the left after. Tests: `webapp/tests/lightbox.test.ts`. Waiting for the owner's approval
  of the look before it goes into `looklab/`.
- **Published 2026-11-09** (owner: "I love this! Lets publish it but make it the default image"): the chart is the
  first picture and the first thumbnail; `looklab/` rebuilt on `main`.
- Same day, owner's asks after seeing it live: the sun arc gets its own fixed 300 px column (it shrank in a wide
  window); the chart is smaller with fewer colours (6 x 4 square patches: 6 greys, the 12 wheel hues, 3 skin, sky /
  leaves / brick) and, for the chart only, before and after are two pictures side by side (no dividing line; photos
  keep the line). Checked in Chromium at desktop and phone widths; not checked in Safari itself (no WebKit here).
- Then (owner, with a photo of a commercial 18-patch grey / colour card: "something like this but vertical"): the
  chart is an upright card, 3 columns x 6 rows: a wider column of six greys (white at the top), six strong wheel
  colours (red, yellow, green, cyan, blue, magenta), and three skin tones, sky, leaves, brick. Our own layout and
  colours; nothing taken from that card (no name, artwork or values). Published.
- Then (owner): the card's border and grid black (the darkest grey lifted to L* 16 so it still shows on it); on the
  chart, the light controls sit right under the chart and the other pictures' thumbnails below them. Published.
- Then (owner: "no shadow at noon ... then shadows vice versa"): the shadow follows the time of day (none at noon,
  growing to 60% of the chart at sunrise / sunset; on the right in the morning, the left in the afternoon, the sun
  being on the arc's side); the slider became an on / off tick. Published.
- Then (owner: "the camera wb should only affect the after"): the chart's Before picture is drawn with the light's
  own colour cancelled exactly (`renderChart(p, px, true)`), whatever the camera WB is set to; After = the camera's WB
  setting + the film. Before still follows the light source's other effects (shadow, brightness, lamp falloff, the
  street lamp's weak colours). Published.
- **Scrapped the same evening (owner: "I dont like this colorchart light tool yet. Lets scrap it ... make notes ... so
  we can recreate it ... return to just the photos with the frames being the default 1st image").** `main`: the
  Control Panel source and `looklab/` are back to the build before it (same asset files as v0.26.2's site,
  index-CsE7MpWk.js / index-CtM6tPCp.css; colour frames first). The full version stays on `feature/chart-lightbox`
  (0588953); the write-up to rebuild it is `docs/CHART_LIGHTBOX.md`; ROADMAP: Parked.

### Research: the film / colour profile in the photo's EXIF (2026-11-09; no code, analysis from photos + firmware tables)
- Owner: "how possible would it be to put the color profile info into the exif data?"
- **What the camera already writes (camera photos PB091585 / PB091587, maker notes decoded by hand; "OM SYSTEM" header,
  CameraSettings IFD 0x2020):** PictureMode 0x520 = 9 (Color Profile 1) or 2 (Natural); PictureModeContrast 0x523,
  PictureModeSharpness 0x524, NoiseFilter 0x527, the tone levels 0x52e (Sh / Mid / Hi), and at 0x539 fourteen values =
  {-5, 5, then the 12 colours' saturation}: so the film's Saturation wheel, Contrast, Sharp and the Sh / Mid / Hi curve
  are in every photo today. **Not there:** the film's number or name, Hue, Luminance, split toning, Blk / Wht, our
  grain (0x538 reads 0: our grain is not the camera's setting), Glow, Shading. WB shift: not checked.
- **Empty fields with room (same photos):** ImageDescription 0x010e = 32 bytes, blank; UserComment 0x9286 = 125 bytes,
  blank. (Artist 0x013b and Copyright 0x8298, 64 bytes each, hold the owner's Copyright Info settings.)
- **Firmware:** the EXIF writer is table-driven. Table of 12-byte entries {tag, type, count, offset into an EXIF data
  block} at 0x6062abc0.. (main block): 0x010e -> 32 B at block +0x5a8; 0x9286 -> 125 B at +0xf7c; 0x013b -> +0x568;
  0x8298 -> +0xf12; 0x02bc (XMP) 2301 B at +0x612; 0x927c maker note at +0xf78. Pointers to the entries at
  0x6062c66c.. / 0x6062cf18... Not found yet: where the block lives and which routine fills +0x5a8 / +0xf7c for a shot.
- **Text is at hand:** LOOKS.BIN carries 20 x 16-byte film names at 1312 (card/mkprofiles.py), the 64-byte record
  holds the settings (53 used bytes).
- **Idea:** at capture (xb_cap already runs there, in the GUIDES.BIN block, ~3 KB free; ext11 has 144 B) copy
  "FILM n name" into the block's ImageDescription (32 B) and a compact code of the whole look into UserComment (125 B:
  an 8-byte "ASCII\0\0\0" prefix + up to 117 characters; 53 bytes as base64 = 72 characters). The Control Panel could
  then read a photo and rebuild the film. Fixed-size fields only, so the file's layout does not change.
- **Open / risks:** find the fill routine and the block (the emulator cannot take a photo: camera tests); check the
  ORF gets the same fields; check what apps show (Description / caption, User Comment); the stock blank value (spaces or
  zeros) must be matched for a COLOR with no film. Status: analysis / guess, nothing built.
- **EXIF research, step 2 (2026-11-09, disassembly only; owner: JPEG only is enough, "important for sharing, and
  sorting of images"):** the two routines that fill the EXIF data block are found.
  - **Set-up, about 0x60455f30..0x60456040** (block pointer at `(4,sp)`): Make = `call 0x60458165` (a0 = block + 1480,
    d0 = 24, d1 = setting 11073: "copy a string setting"), Model = block + 1504 (17, setting 25329), Software = block
    + 1522 (32 B, from the constant "Version x.x" at 0x6062e194 through `0x6045812d`, digits patched in), then
    **UserComment: block + 3972 (= 0xf7c + 8) filled with 117 spaces** (the loop at 0x60455ff7..0x60456007), then
    the XMP packet (block + 1554, 2301 B zeroed, strings appended with 0x60024867).
  - **Per shot, about 0x60457500..0x60457578** (block pointer at `(8,sp)`): when setting 24305 (Copyright Info) is on,
    Artist = `0x60458165(block + 1384, 64, setting 24321)` and Copyright = `(block + 3858, 64, setting 24337)`. It
    reads settings with the stock getter 0x60063380, so the getter is usable in that task.
  - `0x603dafa1`: image handle (d0) -> its EXIF block (a0), used by 0x6055bc0e (copies Artist / Copyright from one
    image's block to another's).
  - ImageDescription (block + 0x5a8, 32 B): no writer found; it stays as the block is cleared (blank in the photos).
  - **Hook idea:** at 0x60457578 (right after the Artist / Copyright copy; `mov (8,sp),a0` + `movhu (37666,a0),d0`,
    2 + 6 bytes) jump to our code with the block in a0: film on COLOR k (as fl_lvp decides) -> "FILM n name" into
    block + 0x5a8 and the recipe text into block + 3972 (117 characters); no film -> leave both as stock.
  - **Next step (not built):** a camera probe that writes a fixed test text into both fields at that hook, to prove
    the hook runs for every JPEG and to see what the Mac / phone apps show. Then the real text. Space: ext11 144 B
    (enough for the probe's jump and a short copy; the real code goes in the GUIDES.BIN block).

### Control Panel: look format version and minimum firmware (2026-11-09; published)
- Owner (from a comment): add `"schema": "caduceus-om3-look/{n}"` to each look's JSON and a `"min_fw"` field.
- Built: `LOOK_SCHEMA` (pack.ts; parseLook accepts no schema or format <= 1, refuses higher with "reload the page",
  refuses unknown strings), `minFw` / `bankMinFw` / `exportLook` / `FW_NAME` (om3.ts). Rules: WB past ±5 0.26.1,
  split toning 0.26, NR High 0.24.1, Sharp below -2 0.22, Film Grain or lens correction off 0.21, else 0.20. Links
  (op1_ / ob1_) and the .om3.json file carry them; the bank object gets `min_fw` too. LOOKS.BIN unchanged.
- Checked: unit tests (format and rules), and in a browser: the site's link has schema / min_fw first; an old link
  without them opens ("needs Caduceus v0.26.1 or later" for WB +6); a format-2 link is refused with the reload message.

### Parity with Caduceus for the E-P7 (2026-11-09; read only, nothing changed in their repo)
- Owner: compare both repos and show what both have, what aligns and what doesn't; "if this is going to be a tool,
  we will need to keep it on parity". Read cakelesscoder/caduceus-ep7 at 78dbbc4 (v0.31b) as data, ours at edbb130.
- Result: `docs/PARITY.md` (49 features: 12 same, 18 both but different, 11 E-P7 only, 6 OM-3 only, 2 neither) and a
  page published for the owner (artifact "Caduceus Parity"). Source data + generator: `research/tools/parity/`.
- Key findings: their AGENTS.md asks ports to keep one look format, one set of share codes and one panel hosted in
  their repo; their panel copies our om3.ts / om3names.ts / split.ts / om3films.ts unchanged (synced to our v0.26.1)
  and opens our op1_ / ob1_ links; ours went OM-3 only and no longer opens their pk1_ / look codes. Today's
  schema / min_fw (pack.ts LOOK_SCHEMA, om3.ts exportLook) is not in theirs: their next sync of om3.ts will need
  LOOK_SCHEMA. Open question there: hue direction may be opposite on the two bodies.
- Any message to cakelesscoder (issue / PR) is the owner's call; nothing sent.

### Review of PR #26 "Assignable up key (▲)" by ryanbughuang (2026-11-10; not merged)
- What it is: research only (`research/BUTTONS.md`, `research/upkey/`), a script that lays an up-key patch onto the
  v0.26.2 release files; nothing in `firmware/` or `releases/`. No firmware, disassembly dumps, camera graphics or
  personal data in it (the ▼ picture is read from the emulator at build time). Contributor reports it camera-tested
  on their OM-3 on v0.26.2 (▲ row, picker, ▲ itself with ▶'s functions, films; FILM 17 picture bug found and fixed).
- Rebuilt here from the PR (branch pr-26 at 314346b) with our toolchain and v0.26.2 from `patch.py --release`:
  **E1479999.BIN be17717a…, GUIDES.BIN 5c06ddb1… = the contributor's final camera-tested package, byte for byte.**
  3577 main bytes differ from v0.26.2.
- Code read: `up_get` (hook 0x610833b3) restores the 5 stock bytes and calls the getter with the stock frame
  (`call 0x61085dbb,[d2,a2],24`, as at 0x610834b2), returns with the routine's own `ret [d2],8`; `up_ic` (hook
  0x610f5611, replaces our `jmp ic_get`) uses ic_get's convention (`retf [],0`) and picture id 0x7fe0, clear of ours
  (0x7f80..0x7fc3). Looks right.
- Emulator (om-emu, v0.26.2 card files): boots, our code block loads, `get:50` = 3341 (Exp comp), `get:158` = 1.
  om-emu's `up` key in P mode reads **sid 1280** (and `right` reads 1283), on stock v0.26.2 too: om-emu routes keys
  through the 128x set, so it cannot show the stills ▲ path (camera result stands). With the PR, 1280 now follows
  arrow-pad mode 1279 (stock: always Exp comp): in om-emu ▲ opened the AF-area screen instead of Exp comp.
- Before it could ship (owner's call): (1) the extra 4 KiB of section 6 (0x60f59800..0x60f5a800) is past our
  probe-proven space (CLAUDE.md rule): the code there ran on their camera, GX1 saw nothing write that RAM, but a
  longer run (photos, video, Wi-Fi) or a probe is needed; (2) sid 1957's borrowed entries (test only, as the PR
  says); (3) move it into `firmware/` (editor.s / build.py) and plan the space with our next features; (4) the sid
  1280 branch changes the up key wherever 1280 is read (the PR calls it movie, "not done yet"): camera-check movie
  mode's up key in each arrow-pad setting; (5) only one camera so far.

### Freeze report: Clarity + grain (Reddit Grand-Temperature763, GitHub #12 codefist) (2026-11-10)
- Reports: on v0.26.2 (JPEG only), Grain Low + Glow row −2 / −3 (= Clarity) -> photo taken, black screen, camera off;
  Glow +3 fine. After that first crash, **Grain alone (Glow 0) kept shutting the camera off on every film, even after a
  battery pull**; without grain fine; camera hot. Earlier in the same thread, after one re-flash, grain and glow did
  nothing at all (likely a firmware / GUIDES.BIN mismatch, fixed by the next flash: analysis). #12 (closed):
  codefist on v0.26.1, "negative glow 'clarity' and low grain", same symptom.
- **Owner's camera, v0.26.2, FILM 1, 2026-11-10 (camera-tested): no crash in any of the five.** Centre Y high-pass
  (no grain ~5): PB101596 Grain Low, Glow 0: 8.1; PB101597 Low, Glow +2: 7.1 (glow softens); PB101598 Low, **Glow −2
  (Clarity): 9.2**; PB101599 High, **Glow −5**: 29.8; PB101600 Low, Glow −2, **RAW+JPEG**: 9.3 (ORF saved). Grain and
  Clarity both applied. So Clarity + grain alone does not crash here: the reporters' setups differ somehow.
- Reporter's film: hue / colour changed, NR Off, Vignette Correction On, Sharpness 0, Shading 0. Asked for their
  `OM3MOD` files and whether holding OK (reset) clears the repeat crash. Owner's card files backed up in the session
  scratchpad (cardbak-1110) before the test.
- **Install path check (2026-11-10, owner's ask after the report):** GitHub's latest release is v0.26.2; its six
  downloads equal `releases/v0.26.2` (GUIDES 92b67919…, LABELS d6c1b4ab…, TONES a5cd04e9…, LOOKS 26998eeb…, patch.json,
  SHA256SUMS). Tag v0.26.2 = f958fdb holds releases up to v0.26.2, so its Source code zip makes v0.26.2 by default.
  A fresh clone of main + `patch.py` with no options: v0.26.2, E1479999.BIN 4add99d3…, GUIDES 92b67919… (= SHA256SUMS),
  LABELS / TONES copied with it, VERSION.txt written. Control Panel "Install firmware" points to releases/latest.
  Weak spot: a GUIDES.BIN from another release fails silently (no grain / glow), as the reporter saw once; README
  quick answers now cover freezes (battery out, same-release files, Film Grain off, report with OM3MOD files).
- **Reporter's OM3MOD (2026-11-10, via the owner; files kept out of the repo, copy in the session scratchpad
  `rep/files`):** GUIDES / LABELS / TONES = v0.26.2's (92b67919… / d6c1b4ab… / a5cd04e9…), so no file mismatch.
  LOOKS.BIN (f38ad600…) is their own 20 films, valid (CRC, ranges); EDITS.BIN valid, every check matching; BUNDLES.BIN
  valid, firmware fingerprint 5e8d376e (the same as the owner's). No Art Effect anywhere, no split toning.
  Films with grain: FILM 1 "Classic Chrome" edited to **Glow 5 (stored −5) + Grain High + NR Off + Sharp −2**, lens
  correction on; FILM 2 "Classic Neg" built with Glow 1 + Grain Low + NR Off; FILM 7 Glow 3 + Grain Med; FILM 14
  Glow 3 + Grain Low + NR Low. Stored values are all inside the ranges the firmware checks: nothing corrupt found.
  Next: run their three files on the owner's camera (owner's own files backed up in `cardbak-1110`); ask them for the
  camera settings that are not in these files (shutter / drive mode, image quality, ISO, IS, lens).
- **Reporter's files on the owner's camera (2026-11-10, v0.26.2, JPEG; camera-tested): no crash.** PB101606 FILM 1
  (their edit: Glow 5 + Grain High + NR Off + Sharp −2) Y hp 14.6; PB101607 FILM 2 (owner set Grain Low, Glow 1)
  8.0; PB101608 FILM 7 (Glow 3 + Med) 10.9; PB101609 FILM 14 (Glow 3 + Low, NR Low) 6.7; PB101610 FILM 1 with
  **Clarity 3 + Grain High** 25.9. Grain applied in every one. (FILM 2's own saved edit had Grain Off; the
  as-built film has Low.) Owner's files restored afterwards (checked by sha256 against `cardbak-1110`).
  => Their card files don't reproduce it on the owner's camera: the cause is in their camera's settings or unit.
- **Reporter: the crashes happen in sequential (burst) drive, mechanical shutter; Single is fine** (LSF JPEG, Auto
  ISO, 17mm f1.8 II). Burst + grain had never been tested (ft6 "not yet checked: … burst").
- **Owner's camera, bursts with grain (2026-11-10, v0.26.2; camera-tested): no crash, grain in every frame.**
  PB101635-637 (3 frames, 1/40 s), PB101638-664 (27 frames in ~2 s, 1/160 s), RAW+JPEG bursts PB101665-670,
  671-675 (Grain High, Y hp ~30 on first and last), 676-680, 681-703 (23 frames, Y hp 14.8 first / middle / last),
  704-729 (26 frames, 17.7 then 14.7). So the shared grain state does not break bursts here (my guess that it would
  was wrong for this camera). Not reproduced: remaining differences are their card (speed, fill, health), lens, or
  unit. Asked for the card.

### GX3 space probe, 256 KiB more of section 6 (2026-11-10; branch experiment/firmware-space-probe-256k)
- Why: the owner wants room for housekeeping features (Caduceus version next to OM's, a debug log from a menu), the
  up key (PR #26 needs 4 KiB), halation and quick film switching; v0.26.2 fills ext11 (112 B left).
- Build = v0.26.2 + GX2's probe, moved: section 6's loaded end 0x60f59800 -> **0x60f99800** (loader word
  0x60045e9c), `.gx` at 0x60f59800 ('GXT3' header, probe, 65400-word pattern to 0x60f99800). ext1 had no room for the
  longer call, so `pr_ed` now jumps to `gx_pr` (ext11: `call gx_go` -> probe if the header loaded -> `ed_trig`; then
  `jmp trig_resume`). GAPTEST.BIN magic 'GXR3'; gap list as GX2 with section 6's gap from 0x60f99800.
- Package E1479999.BIN 2791925c…, GUIDES.BIN c501…. Emulator (om-emu maps everything, so it only shows the code runs):
  10 half-presses -> 19 passes, bad 0 of 65400, no gap changed.
- Camera test: flash, use the camera normally (photos incl. a burst and RAW+JPEG, a video, Wi-Fi, playback, menus),
  half-press often, then read GAPTEST.BIN. Then flash v0.26.2 back with its GUIDES.BIN.
- **GX3 camera result (owner's OM-3, 2026-11-10; camera-tested): section 6 +256 KiB loads and stays intact.**
  GAPTEST.BIN 'GXR3': **72 passes, 0 bad pattern words of 65400 every pass**; the 8 gap sums (9 rounds) never
  changed. Use during the test: RAW+JPEG singles and bursts (PB101740-777, ~38 frames), a video (PB101778.MOV,
  112 MB), menus, half-presses. **So 0x60f59800..0x60f99800 is proven code space** (a build must raise the loader's
  end word 0x60045e9c to 0x60f99800). The unloaded rest of section 6's gap (to 0x6103f000) was not written by
  anything during the test either. Owner's camera put back to v0.26.2 (card checked: 4add99d3… / 92b67919…).

### Debug log dl3 (2026-11-10; branch feature/debug-log)
- Owner: a debug log to test features and check quality; chose "file on the card" (a menu command may come later).
- Build = v0.26.2 + section 6 loaded to 0x60f99800 (GX3's range, loader word 0x60045e9c) + `.ext12` at 0x60f59800
  (8720 B used of 256 KiB). `pr_ed` jumps to `lg_pr`: `lg_pre` (note DIRTY), `ed_trig`, `lg_write`, `jmp trig_resume`.
  `lg_write` uses the GX probes' card gate; the first gated event of a power-on opens `C:\OM3MOD\DEBUG.TXT` ("r") once:
  missing = off for this power-on (no further card access). On: an event {number, picture mode `sget(111)`, DIRTY before,
  STATUS after} into a 32-entry ring, then the whole report is rebuilt as text and written to `CADLOG.TXT` ("w").
  The build name comes from `firmware/VERSION` (build.py writes `lgver.inc`).
- Emulator only: with DEBUG.TXT the file is written at every event, correct counts, ring wraps (71 events -> #40..#71,
  2640 B); without it no file. pr_hook fires about twice per half-press (press and release), so the log says "shutter
  button events", not half-presses. **First try used `DEBUG.ON`: the firmware's fopen did not find it in the emulator**
  (a 2-letter extension?); `DEBUG.TXT` is found. Not checked on the camera.
- Harness note: sess7 `WATCH` on a PC where a0 holds an unmapped address (0x970000xx after fopen) stops the session with
  "CRASH GDB m970000b4": the trace's field reads, not the firmware.
- Not yet logged: shots (would need a call from xb_cap through the code block), errors inside the loaders, the time.
- Camera test: flash with its GUIDES.BIN, copy DEBUG.TXT to OM3MOD, half-press a few times, take photos, open an editor
  and change something, half-press again; read CADLOG.TXT. Then delete DEBUG.TXT and check no new log is written.
- **Camera (dl3, 2026-11-10): works.** 48 events in one power-on (13 RAW+JPEG photos incl. a burst, a film edit),
  no crash; every card file reported loaded except NAMES.BIN (optional, not on the owner's card); the edit showed as
  "edits waiting yes -> save result 1 (saved)" at #33. Picture mode read 54 throughout. **Bug: the camera's fopen "w"
  does not truncate**: a shorter report left the tail of an older, longer one after it. dl4 always writes exactly
  4096 B (text, spaces, CR LF). dl4: E1479999.BIN 71fc8fcd…, GUIDES.BIN cf6462b5…; emulator: 4096 B file, correct text.
  Same caution for any future file we rewrite with a variable length.
- Owner (dl3): the camera was on a film the whole time, yet the log said picture mode 54. Setting 111 holds the COLOR
  (54/55/56/64); the film is that COLOR's look number P+LIDX+k (as fl_get). dl5 logs COLOR k and FILM 5k + n
  (+10/+11 in each event). Emulator, LOOKS.BIN selection 3,2,0,0: "54 = COLOR 1, FILM 3". dl5: E1479999.BIN b1749259…,
  GUIDES.BIN a0c0da82…. Emulator only.
- Owner: the log should say whether the card files match the firmware, and name what does not. dl7 (VERSION "debug log
  4"): once per power-on (when the log turns on) `lg_chk` opens each of GUIDES, LABELS, TONES, LOOKS, EDITS, BUNDLES and
  reads its 16-byte header; each write `lg_vd` gives a verdict. GUIDES: pictures loaded (GPTR) = valid, code block
  (XPTR, x_load's build tag) = same build. LABELS / TONES: header CRC word vs this build's copy (build.py patches the two
  expected CRCs into `lg_ft`); a different TONES the camera refused = damaged. LOOKS: loaded (LPTR) = valid. EDITS /
  BUNDLES: written by the camera, missing = normal. Summary line "Card files: all match this firmware" or "MISMATCH",
  then one line per file; a different LABELS / TONES shows both checksums. TONES loads only after LOOKS, so its own CRC
  decides (first try called a good TONES "damaged" when LOOKS was the bad file). Report now 5120 B.
  Emulator only: matching card -> all match; old v0.26.2 GUIDES + v0.24.1 LABELS + damaged LOOKS -> exactly those three
  named. Not tried: a missing file. dl7: E1479999.BIN bece52e5…, GUIDES.BIN 11cd0b8e….
  Limits: LABELS damage after its header is not seen (the code block holds its copy); a file read once per power-on.
- **Camera (dl7 "debug log 4", 2026-11-10): works.** 24 events: FILM 4 (COLOR 1) -> FILM 6 -> FILM 9 (COLOR 2), each
  switch shown as "edits waiting yes -> saved" (a film choice is saved to LOOKS.BIN, as designed); "Card files: all match
  this firmware", all six lines right; file exactly 5120 B, no leftover text. Camera-tested: fixed length, COLOR / FILM,
  card-file check (matching case only; the mismatch cases are emulator only).
