---
date: 2026-11-24
status: analysis
areas: [film-rolls]
seq: 241
---

## Film Rolls E1: the OM-3's graphics engine (C3D, OpenVG), as OMKit draws on the OM-5 II (2026-11-24; analysis only)
Owner: the roll pictures in Picture Mode cells looked bad (three drafts: 62 px cells, the left column's few pure
colours); "Yes, start it" for smooth, full-colour drawing as OMKit's (docs/platform/om5m2/ui.md section 4,
fw1100/imaging.md "Drawing (C3D, OpenVG)", src/platform/om5m2/fw1100/thunks.s drv_tramp_c3d).
- **The same engine is here:** OpenVG 1.1 and EGL (names 0x617dfef3.. / 0x617e0efc..), C3D (C3D_MAIN, C3D_CMD_START /
  UPDATE / END, C3D_CP_COLOR_INFO_ST g_stColorInfo). Name / address table {name, address} around 0x603a2480..0x603a26d0:
  vgDrawPath 0x617b4b80, vgSetColor 0x617b4c24, vgClear 0x617b491e, vgCreatePath 0x617b4958, vgAppendPathData
  0x617b4a29, vgCreatePaint 0x617b4bb6, vgSetPaint 0x617b4beb, eglSwapBuffers 0x617997b3. These are `calls` entries
  (movm + add); the firmware's own `call`s go past that prologue (vgDrawPath 0x617b4b85, vgCreatePath 0x617b495d,
  vgCreatePaint 0x617b4bbb, eglSwapBuffers 0x617997b8).
- **vgDrawPath has four callers, all at 0x61050xxx (the C3D renderers).** The one at 0x610507ba..0x61050a05 ends `ret
  [d2,d3,a2,a3],212`, as OMKit's Color Creator renderer (OM-5 II 0x60ccf4f7) and begins as it does: `mov a0,a2` (92),
  `mov 0x612e0a68,a1` (fc dd 68 0a 2e 61), 7 bytes, back at 0x610507c1; one caller, 0x6104fded (`call ..,[d2,d3,a2,a3],212`).
  A 5-byte jump at 0x610507ba stays in one 16-byte line (0x610507b0..bf): OMKit's method fits.
  eglSwapBuffers' one caller: 0x61050308 (`call ..,[d2,d3,a2,a3],80`).
- **om-emu does not run the camera side (CPU 1's renderer), as OMKit's emulator does not:** drawings are camera-only.
- **Next (not built):** a camera probe from the card file: hook 0x610507ba (fb_htab), and in the Color Creator
  (Creative Dial on CRT) draw one smooth roll with the firmware's OpenVG in place of the ring; then the GUI side:
  Picture Mode's Film Roll row ordering a Color Creator "background" (OMKit: the item's background block), which om-emu
  can show.
- **The E1 probe (card file only; fr6's firmware unchanged):** fb_htab's second record hooks 0x610507ba (stock 92 fc dd
  68 0a) -> fb_tcc. A roll loaded: counts the renderer's runs and notes the surface (cc_w / cc_h: 0x62f490cc / d0,
  as the renderer's own vgClear); with OM3MOD/FILMROLL/DRAW.TXT (read at the load) fb_draw: vgSeti(MATRIX_MODE,
  PATH_USER_TO_SURFACE), vgLoadIdentity, vgSetfv(CLEAR_COLOR, 4 zeros), vgClear(0, 0, w, h), then per colour group
  (firmware/mkrollpath.py -> frpaths.inc: the v12 mock-up's roll, polygons in a 256 x 256 box, VG_PATH_DATATYPE_F,
  scale 1, as the firmware's own vgCreatePath calls) vgCreatePath / vgAppendPathData / vgCreatePaint / vgSetColor /
  vgSetPaint(FILL) / vgDrawPath(FILL) / destroy both; then the renderers' swap (0x610502fc) and `ret [d2,d3,a2,a3],212`.
  Frames from the firmware's own call sites (a frame = the saved registers + the prologue's add; vgSetColor has no
  direct callers: [d2,d3],12 from its prologue). Results in the log's "drawing hook / renderer runs / draw on / drawings /
  surface" fields. om-emu: the hook goes in (0x610507ba = dc ..; stock without the card file); a direct call of fb_draw
  stops in the library's list walk at 0x617b7030 (CPU 1's state, which om-emu does not set up): camera-only.
- **The card file's buffers moved to the heap** (rl_str's 40 x 64 B, ROLLS.TXT's 3152 B: malloc at fb_init; a 64 B
  fallback for the strings, no log line without its buffer): FILMROLL.BIN 16,164 -> 10,612 B (the cap is 16,448).
- **Which renderer draws what (not settled; the camera will tell):** the dispatcher picks by its message's command code
  (0x6104fb05..: 3 -> 0x610506a6, 4 -> 0x610507ba, 12 -> 0x61050a08, 13 -> 0x61050b52 (choosing 0x61050bc3 / 0x61051129
  by its order's byte +13)). The kind names (0x6036e580): COLOR_CREATOR, COLOR_CREATOR2 (the OM-3's Picture Mode wheel,
  our 2026-11-22 notes), MONOCHROME_CREATOR, SHADING_CONTROL, ART_FILTER, .. PROFILE_SELECT. om-emu: no START / UPDATE
  logged (0x6104e6c4 / 0x6104e738 / 0x6104e8d5) on the wheel row: the interface side runs outside om-emu too. So the
  card file now hooks all four entries (each `mov a0,a2|a3; mov 0x612e0a..,a1`, 7 bytes, one 16-byte line): command 4
  counts and draws (stage 2), 3 / 12 / 13 count only and replay their 7 bytes (fb_tr3 / 12 / 13). The log's new line
  "Film Roll renderers (commands 3, 4, 12, 13): a b c d; hooks 1 1 1; ..." after opening the Picture Mode wheel, Color
  Creator, MONO and ART on the camera says which is which. om-emu: all four hooks in, counts 0.
- **Lettering (owner: "go ahead with the lettering and show me the results"):** firmware/mkrollpath.py reads the
  outlines of DejaVu Sans Condensed Bold itself (a small TrueType reader: cmap 4, hmtx, simple glyphs' quadratic
  contours flattened, 4 steps a curve; no new Python package) and lays out the name, the ISO (in the body's colour
  inside the dark badge) and "36 exp" as polygons; OpenVG's default even-odd fill keeps the letters' holes. Data now
  VG_PATH_DATATYPE_S_16 in quarter pixels (scale 0.25, as OMKit's): the lettered Portra 400 roll fits the card file
  (FILMROLL.BIN 14,764 B of 16,448). The preview sheet (private film-rolls-poll/drawn-roll-1) is drawn from the same
  path data, filled in the same order, as the renderer would. Per-film rolls on the camera need the glyphs in a file
  of their own (one roll's text is ~3.6 KB): next, after the probe's camera result.
- **Per-film rolls (owner: "Yes, per-film rolls"):** OM3MOD/FILMROLL/ROLLART.BIN (firmware/mkrollpath.py --art;
  269 KB): 72 records = 24 films (FILM 1..20 the default shelf's short names, box speeds and our colours; COLOR 1..4 grey
  with the profile's number) x 24 / 36 / 72; each record {u32 groups, groups {segments, their offset, the coordinates'
  offset, RGBA}, data} (the largest 5,576 B). The card file keeps only the shared parts (frpaths.inc: leader, holes,
  caps) and loads the roll's record at a shutter event (fb_art, rl_hp after rl_arms, the HLS_EVENT task): entry 3 x i +
  length - 1 for the roll's film (RL_CH once started, else the film noted at the half-press, rl_ach), only when it
  changes, into the heap buffer not being shown (two of RA_MAX 6144 B), then published (fb_artp; the renderer reads it
  per frame). fb_draw = the shared parts, then the record's groups (fb_one: a path and a paint each). The user's own
  names and colours: a LookLab roll designer could write this file (later). Test film-roll-drawing-of-the-loaded-film
  (entry 60 then 29, each read once; without the file nothing loaded). The drawing itself stays camera-only.
- **The roll's ISO (owner, 2026-11-24: "lets use box speed unless its lower than 200. if lower than 200, make the box
  speed 200", then "lets give color 1-4 400"):** rl_arms (the half-press with a roll loaded, nothing shot) sets ISO
  (setting 6, through the manager) to fb_box[film] = max(box speed, 200) for FILM 1..20 (frpaths.inc, generated from
  mkrollpath.py's FILMS: 200 = 1536, 400 = 1792, 800 = 2048, 1600 = 2304) and to 400 (1792) for COLOR 1..4, whatever
  was set (manual or Auto); the first photo locks it (rl_aiso -> RL_ISO) as before. The drawn roll still shows the
  film's own speed (Velvia's 50). Tests film-roll-iso-is-the-film-box-speed (FILM 2 -> 200), film-roll-iso-box-speed-800
  (FILM 3 -> 800), film-roll-iso-color-400; film-roll-length-free-until-the-first-photo now expects 200 (FILM 2).
