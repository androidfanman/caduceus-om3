---
date: 2026-12-10
status: camera-tested
areas: [borders, debug-log]
branch: feature/border-127
issues: [127]
---

## Border band: flicker gone on the camera, gray line removed, grid lines scaled into the band
- **Camera, diagnostic build e2e7db8 (feature/border-127 at 2100ee5 plus counters):** the white and black bands are
  solid in every viewfinder style, also at a press past -5 or +5 on the COLOR / FILM page. The Style 3 flicker is
  gone. The fix is `CLR_MINW`: `bl_band` takes the 900-wide layer-0 clear on the Picture Mode screen as a whole-screen
  one and goes round the band (2026-12-10 diagnostic entry).
- **The counters, one session:** whole-screen clears 61, all 61 gone round by `bz_spl`. Narrower layer-0 clears 224,
  the last at 595,131, 230 x 62. Redraws after a clear 61, `bz_page` calls 533, band found gone 7, band draws 154,
  `bz_old` clears 33, OSD level sets 18. The log line is in `OM3MOD/CADLOG.TXT`, not `DEBUG.TXT`: `DEBUG.TXT` only
  turns the log on (`debug-log/README.md`).
- **Camera:** the black band's 2 px gray outer line flickered at times and looked see-through, with bright light
  through it or a 1 px gap at the picture's edge. `bz_ring` and the gray index `BLC_G` are removed. `bz_page` checks
  a black band's left edge for black now. Test `border-band-black-has-no-gray-outline` (emulator) replaces
  `border-band-black-outline`.
- **Camera, photo at viewfinder Style 1, Border +5, thirds grid:** the grid's horizontal lines ran into the white band
  on the left and right. The vertical lines stopped at the top. Stock draws the horizontal lines across the grid's
  whole rect. At Styles 1 / 2 `bz_evi` widens the band by 13 / 14 px past that rect, so the lines entered the band.
  The same happens on the rear screen at any Border: there the band sits inside the grid's rect.
- **Fix (emulator):** `bz_nol` scales every grid line it keeps (index 125) from the picture's rect into the band's
  inner rect as drawn (`BZMAP`: t0 + (v - g0) tw / gw, on x and y). So the lines divide the picture inside the band,
  at any aspect and for thirds, golden, Cross and Ticks, and end at the band. A 2 px line keeps its width. `bz_evi`
  stores the inner rect at its exit (`bz_cx0` / `bz_cx1` / `bz_cy0` / `bz_cy1`, `bz_cw` / `bz_ch`), widened at
  Styles 1 / 2, the grid's otherwise. Before the first band draw (`bz_cx1` = 0) the lines pass as stock.
- **om-emu, 4:3, Border 3, rear screen:** inside the band x 76..824, y 26..574. The thirds lines are at x 323..324
  and 574..575, y 206..207 and 390..391, ending at the band. Viewfinder Style 1, Border 5: inside x 99..923, y
  50..640, lines at x 370 / 652 and y 243 / 445. Stock's own lines sit about 2 px off the grid rect's exact thirds,
  and the scaling keeps that.
- **Tests:** `border-band-grid-lines-scaled-into-the-band` (rear screen, was `border-band-keeps-the-thirds-grid`)
  checks the lines at x 324 and y 207 (was 315 / 198) and the band where a line crossed it.
  `border-band-viewfinder-style-1-grid-lines-stop-at-the-band` checks the band at Style 1. Both fail on the build
  before and pass after.
- **Camera, d64ba0c:** grid lines showed gaps that came and went, on both screens, and stopped short of the band. A
  small gap showed under the black band at 4:3. The gray line is wanted back, over the black band, against leaks.
- **Causes (emulator):** moving each line at draw time (`bz_nol`) did not match the camera's piece-by-piece grid
  refresh. The hidden frame line was a clear strip along the band's inner edge, and it erased the grid lines where they
  crossed it. The band's bottom rect stopped one row short: the grid's y1 is the picture's last row.
- **Fixes (emulator):** `bl_bret` moves v's lines once, in the grid's own table (`BZMAP` from the grid's rect onto
  the band's inner rect, widened at Styles 1 / 2 when `bz_evw` says the last `bz_evi` widened). Lines across half the
  rect or more are set to end exactly at the band: a horizontal line draws its end pixel, a vertical one draws from
  y0 (the RECT trace at `bl_brep`). Only the left frame line is still added, as `bl_band`'s trigger, and `bz_nol`
  draws it as one clear pixel at the band's outer corner. `bb_h` and `bb_y1m` count the last row. The gray line is
  back, and a black band's rects stop 2 px inside its outer edge, so no pixel turns black then gray in one draw: that
  happened every cycle on the buffer being shown and is the likely cause of the gray line's flicker (analysis).
- **Review fixes:** `bz_page` takes B from bl_tail's height (`bb_h` - 1), or the page band could be 1 px off live
  view. Unused `GBUF`, `BANDREC`, `bp_d0` and `bl_line` removed.
- **om-emu, 4:3, Border 3 / -3, rear screen:** lines at x 323..324 and 574..575, y 207..208 and 390..391. Vertical
  lines run rows 26..573 and horizontal ones x 76..823, the band's inner edge. Black band: gray at x 50..51 and
  848..849, rows 0..1 and 598..599, black inside. No thin line.
- **Open:** after the eye moves, the lines keep the other display's inset until the grid's table is rebuilt (`bz_evw`
  is read at the rebuild). Camera check pending.
- **A hook without the trigger line? (om-emu, analysis):** the stack at each index-125 draw (WATCH 0x610f66d3,
  WSTACK) runs 0x610f6649 (the rect helper, reached only through a pointer: no direct call site) <- `calls (a2)` at
  0x610eee11 <- the rect item draw at 0x610f122f (`call 0x610eedc5`) <- 0x610ee937 <- 0x610eb1db <- 0x610f3db3 <-
  0x610e0db8. These are the GUI's generic item renderer and list walk: the grid's lines are separate items in it, with
  no grid routine that runs once per refresh. A hook there would run for every item on every screen, also while the
  camera starts, and would need a screen check each time. Kept: the left frame line as the trigger, drawn as one clear
  pixel. Without it the band would not draw with the grid Off, when no other index-125 rect is drawn.
- **A 2 px gap under the band at Styles 1 / 2 (camera 6fe8a0b, 2026-12-10: "a 1 px gap beneath the black border's
  outline"; om-emu):** at 4:3 the picture runs to row 691 (om-emu, no Border: the live picture's rows 1..691), but
  `EV_YMAX` 690 cut the band at row 689, so rows 690..691 showed the picture, under the white band too. `EV_YMAX` is
  692 now. `border-band-viewfinder-style-1-border-5` checks rows 690 and 691 (caught on 6fe8a0b).
- **Grid lines broken and offset after the eye moves (camera 1fec727, 2026-12-10, rear screen after the viewfinder:
  the vertical thirds lines' top parts offset; om-emu):** `bl_bret` took the viewfinder inset from `bz_evw`, which
  only the band's next draw (`bz_evi`) set. The grid table was rebuilt first at each eye move, so the lines' first draw
  used the other display's places (om-emu WATCH: the first `bl_bret` after `eye` read 0, after `tft` 1), and the
  camera's later redraws of parts of the lines used the right ones. Now `bz_evq` reads the display word and EVF Style
  (sget) when the table is built, for `bl_bret` and `bz_evi`; `bz_evw` is gone. `bl_bret` runs only with a Border on
  (`bl_v`), after the first half-press. Test `border-band-grid-lines-follow-the-eye-at-once` (caught on 1fec727).
- **Camera ca127ea (2026-12-10):** the grid lines stay whole after the eye moves, and everything else works as
  expected. Asked for: a darker line on the black band, so it stands out from the overlay's white text and less from
  the band. `BLC_G` 4 (1f828282) -> 32 (1f666666), the palette's opaque grays being 130, 115 (26), 102 (32), 80 (5)
  (om-emu dump of 0x62b784bd). The tests' gray range is 90..115 (caught on ca127ea).
- **Camera 44020c3 (2026-12-10):** the darker line is good. Three faults:
  1. The camera restarted once when switched on at the viewfinder. It happened on each power-on for a while, then not again. Cause not found.
  2. After a power-on at the viewfinder the black band was see-through until the eye moved away and back.
  3. Border 0 on the picture mode with thirds shown kept the old black band, offset to the left in the viewfinder, until the next power-on.
- **The old band at Border 0 (om-emu, fault 3):** `bl_tail` clears `bb_on` only when the line lookup misses. At Border 0 `bl_gv` leaves the grid's value stock, so with thirds (or golden) shown the lookup finds its record and the band kept drawing with its last rects. Grid Off misses, so `border-band-off-at-0` passed. `bl_gv` now clears `bb_on` when the value carries no `BL_V`. Test `border-band-off-at-0-with-a-grid` (caught on 44020c3).
- **See-through after a power-on at the viewfinder (om-emu, fault 2):** the camera has a second OSD level write, `0x6020dc80`. It writes OSD3, OSD2, and OSD1 through `0x60211d01` with level 128, or with the setter's stored level (`0x601f36aa`, 0xa32da67c) when its d1 is 0. om-emu WATCH: it runs at power-on and after playback with d1 0. At the viewfinder the stored level is 89, so OSD1 went to 89 past `bz_osd1`. om-emu keeps 128 at power-on, but shows the fault after a menu (the setter stores 89) and a playback round trip: OSD1 PLANC 0xb2. New hook `.hook_evm` at 0x6020dcaa (8 B, the routine's OSD1 call: `clr d1; mov a2,a0; mov d3,d0; call 0x60211d01`) -> `bz_osd2` in `.ext1`: OSD1 at 128, as `bz_osd1`. It runs at power-on, so it sits in section 1's tail. It changes only the level the camera already writes there. Test `border-band-solid-in-the-viewfinder-after-playback` (caught on the build without it).
- **No settings read in `bl_bret` tried and dropped (om-emu):** a variant read EVF Style only at the band's draw (`bz_evy`), in case the `sget` in `bl_bret` caused fault 1. The grid lines then stopped about 13 px short of the band after an EVF Style change, until the next rebuild. Fault 1 did not come back on 44020c3, so `bl_bret` keeps the `sget`.
- **Drawing sweep (om-emu, 2026-12-10):** 8 aspects x Border 0, +1, +5, -1, -3, -5, each on the rear screen and at EVF Styles 3, 2, and 1, with the flat scene and with `scene:on` (om-emu's stand-in live picture, new token in `session_ed1.mjs`). Findings:
  - **A 1 px hole in the band at Styles 1 / 2:** `bz_nol`'s stand-in pixel was the clear index at (bb_x0, bb_y0), on the band's own layer (draw log: layer 0, colour 127). At Styles 1 / 2 the band is widened past that point, so the pixel cut a hole into it (4:3 x 62 y 13). It is now band-coloured (`bb_c`) at the band's inner corner (bb_x0 + B - 1, bb_y0 + B - 1), inside the band on every display. Test `border-band-viewfinder-style-1-no-hole-at-the-corner` (caught on 84c7fe8).
  - **Rear screen edge lines:** the rear screen shows a 1 px translucent dark line (Y 26 on the flat scene) at the picture's edges, not in the GPI draw log. It sits on the thirds record's x0, x1, y0, and y1 (4:3: x 50 and 850). The band covered x0..x1 - 1 but y0..y1, so the line sat on the left outline and outside the right one, and x1 showed the live picture. The band now covers x1 too (`bb_w`, `bb_x1m`, and `bl_bret`'s inner rect). `EV_R` is 13 (was 14), so Styles 1 / 2 keep the same right edge. Test `border-band-covers-the-last-column` (caught on 84c7fe8).
  - **Not even after that:** the record's x0 / x1 differ from the edge lines by 1 px at some aspects (1:1 right, 3:4 and 5:4 left), so there a third gray pixel or the line beside the outline shows. The 2026-12-10 camera photo at 16:9 (left outline thinner) does not match om-emu, which shows 2 / 2 there. No per-aspect correction made.
  - **Style 3:** om-emu scales the OSD, so the 2 px outline shows 1..3 px per side (e.g. 4:3 L/R/T/B 2/3/3/1). x1's column scaled past the screen's right edge and cut the right outline to 1 px, so at Style 3 `bz_evi` keeps the old right edge (`bz_evq` now returns 2 there). The gap above the band at Style 3 (camera) does not show in om-emu.
- **Camera 8ad98f5 (2026-12-10):** the fixes work. After a power-on at the viewfinder with a Border set, the band sometimes stayed off until the eye moved away, seen at Styles 1 and 2. The thirds lines stopped short of the picture's edges then, so `bl_tail` had set the band up (`bb_on`) and only its draw was missing.
- **Band off after stock's full layer-0 clear (analysis, om-emu):** in live view the band is drawn only on the left frame line's full-height draw. At Styles 1 / 2 the info bar shares layer 0, and stock's full-width layer-0 clear (index 127, w >= 800) wipes the band too. om-emu draws the frame line again after each such clear, so the band came back there in 12 start-up orders and timings tried. On the camera the line need not follow. Now `bl_band` also takes that clear in live view (GUI state 0x0108 at *0x603713a4, om-emu: menu 0x0b02, playback 0x0505, Picture Mode 0x0418) with `bb_on` set: the rect helper returns through `bz_lvt`, which draws the band again after the queued clear, as `bz_tr` does on the Picture Mode screen. om-emu runs it 1..3 times per session. Test `border-band-back-after-a-live-view-clear` checks that it runs and the band is there. It cannot show the camera's fault.
