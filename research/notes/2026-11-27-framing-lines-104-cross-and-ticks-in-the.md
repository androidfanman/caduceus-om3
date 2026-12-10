---
date: 2026-11-27
status: emulator
areas: [borders, menus, bugs]
branch: feature/framing-lines-104
issues: [104]
seq: 259
---

## Framing lines (#104): Cross and Ticks in the Displayed Grid list (2026-11-27; branch feature/framing-lines-104 on fix/114-grain-art-bkt-b3; emulator only, camera test pending)
- Issue #104 (jirimachovec): a centre line or centre cross in XPan, to keep the horizon level. Owner, after mockups
  (private): "lets add just B and E" (B centre cross, E centre ticks), "why cant they just be added to grid list?" ->
  two new entries in the camera's own Displayed Grid list.
- **Setting:** Displayed Grid is 155 (and 2047, the same list without the 16:9 frame; the movie grid 446 has its own
  record and is left alone). Values 0 Off, 5, 6, 7, 8, 1 thirds, 9 16:9 frame; 7 / 8 are the picture grids
  (MODE_COMPOSITION_GOLDEN_SECTION / _DIAGONAL). New: **10 Cross, 11 Ticks.**
- **Lists (firmware/gridlines.py):** validator records 0x6061b904 (155, list 0x60616713 [0,5,6,1,7,8,9], 7) and
  0x60621188 (2047, list 0x60618b62 [0,5,6,1,7,8], 6) -> fg_v155 / fg_v2047 in .ext1 (section 1, as crop's lists for
  section-2 records) + 10, 11. The menu list 0x6158bf08 (7 x 12 B {u32 value, u16 4, u16 string, cond 0x6158aeb4};
  the strings 1460 "Off", 841, 840, 955, 831, 3042, 1570 draw as the camera's icons) -> fg_ml (.ext15) + our strings
  ST_FG0 0x7f75 "Cross" / 0x7f76 "Ticks" (text, not icons: si_str -> fg_str -> cr_str). The list is named by 36-B
  records {u32 id, u16 type, u16 title, cond, list, count, 0, cond, list, count}: 155 at 0x6158e544, 2047 at
  0x6158e6ac (both list / count pairs repointed), 446 at 0x6158e5f8 (stock).
- **Lines:** the builders' lookup (0x611c78c7) misses 10 / 11 as it misses a Border's value; bl_tail now also takes a
  plain 10 / 11, finds the picture's place (the thirds record), cr_gm marks 10 / 11 BL_C in a crop so cr_gx gives the
  strip, and bl_cgb jumps to fg_ln (.ext14), which writes the lines into bl_r's first slots: Cross {cx, y0..y1},
  {x0..x1, cy}; Ticks a centre cross of arm C = s/16 + s/32 (s the shorter half side) and edge marks T = 2C long
  (4:3 rear: C 27, T 54; XPan: C 15, T 30). With a Border (L > 0) Ticks keeps only its centre cross, so the frame's 4
  lines fit the 8 slots. The camera draws them in the grid colour (no dark edge, unlike the mockups).
- **Video:** the camera shows the stills grid in video too (stock: thirds set -> thirds in a video boot, om-emu), so
  Cross / Ticks show there as well, like thirds. Before the first half-press after a power-off they draw at once (no
  load, a few memory reads); a Border's frame still waits for the half-press as before.
- Space: .ext1 +16, .ext12 +16, .ext13 +64, .ext14 +240, .ext15 +112 (about 450 B). Left: .ext1 104, .ext12 48,
  .ext13 64, .ext14 24, .ext15 40.
- om-emu (pinned 0819080): the list shows "Cross" and "Ticks" after the seven icons; picked, the row's value reads
  Cross / Ticks; 4:3 Cross x 449..450 full height, y 298..299 over x 50..850; XPan: inside the strip (y 134..465),
  centre x 448..449; Ticks: marks and centre cross, kept after a power-off; Ticks + Border 3: frame + centre cross.
  Tests `grid-cross-centre-lines`, `grid-ticks-short-marks` (`--without` beta3 + #114: both caught).
- Not checked: every other reader of 155 / 2047 (about 150 code sites load the ids); om-emu showed no trouble in
  live view, menus, a power-off with Ticks saved, XPan and video. Viewfinder and the camera itself: camera test.
- **Camera, framing-lines-1 (owner, 2026-11-27):** "I can view them, however the crosses are slightly off center to
  the left". Cause: cx = x0 + (x1 - x0) / 2 rounds down; the camera's own thirds sit at 300 / 600 on a 0..899 picture
  (3:2, 16:9 and the crops' 16:9 base, the viewfinder's 14..1009 at 344 / 680), so the middle is 450 (512), not 449
  (511); likewise y (0..599: thirds 199 / 400, middle 300, not 299). 4:3 (50..850) was right. **framing-lines-2:**
  (x1 - x0 + 1) / 2 and (y1 - y0 + 1) / 2, the lines halfway between the thirds everywhere; om-emu XPan x 449..450,
  4:3 y 299..300. `grid-cross-centre-lines` now checks x 450 at XPan (`--without` framing-lines-1: caught).

- **Camera, framing-lines-2 (owner, 2026-11-27):** "this looks good". Then: "can we now create a little icon like the
  other grid selection options". Findings (analysis + om-emu, nothing built for the camera):
  - The camera's grid entries are type-4 strings that are icon glyphs of its font: 841 "@A007@", 840 "@A006@", 955
    "@A01D@", 831 "@A004@", 3042 "@A02D@", 1570 "@A021@" (1460 "Off"); the text drawer 0x610f9456 parses "@Axxx@" as a
    character 0xAxxx (valid up to 0xA08F, else log 1069) and draws its font glyph (tables in RAM, 0x62b8fa8c..). New
    glyphs would need a hook in all text drawing: not tried.
  - A **type-3 picture entry works** in this list and in the row's value (om-emu: the list shows CR_IC0 + 4, "XPan").
    So our own pictures through the picture chain (cr_ic -> fg_ic) would do. Icons drawn as the camera's: 44 x 34, 2 px
    outline, clipped corners, 2 px lines (`framing-lines-104/icons-mockup.png`, private).
  - **No room yet:** as type-11 streams they are 356 + 324 B (+ 2 descriptors), about 740 B. The section tails have about
    280 B left, none over 233 in one piece. GUIDES.BIN's code block is 1,656 B under its malloc cap, but GUIDES.BIN is
    also stored in the firmware (0x60f99800.., with LABELS.BIN and TONES.BIN) and that region has 176 B left before
    CV_WRK (0x60fa3000): the build stops (vf_end 0x60fa4000). The work (fg_ic, xblock xb_fgs / fgpics.inc, entries
    type 3, the words dropped) is kept as a patch in the private folder (`framing-lines-104/icons-wip-on-7d324fe.patch`).
    Room would come from the GX5 probe (section 4 +296,960 B, firmware-space session, camera test pending).
- **framing-lines-3 (2026-11-27, after GX5's camera result; owner had said "Wait for GX5 space"):** the icons in
  section 4's gap: `.ext16` at 0x60a8f800 (fg_ent, 2 descriptors <6H3I> as crop.py's with the stream's uncached address,
  the two type-11 streams; 744 B), section 4's end word 0x60045e94 raised 0x60a8f800 -> 0x60a90000 (gridlines.place_s4,
  stock word and all-FF gap checked first, as the GX5 build; GX5 proved up to 0x60ad8000, one camera session). The list
  entries are type 3, pictures IC_FG0 0x7fcd / 0x7fce (crop.s cr_ic -> fg_ic -> ic_get); the words "Cross" / "Ticks"
  and fg_str are gone. om-emu: the icons in the list at x 662..705 (as the camera's own) and as the row's value, from
  switch-on; patch-audit pass. Test `grid-list-shows-cross-and-ticks-icons` (`--without` framing-lines-2: caught).
  The icons stay white when their row is highlighted (the camera's own may change colour: camera test).
