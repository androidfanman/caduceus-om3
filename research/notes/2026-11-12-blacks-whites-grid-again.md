---
date: 2026-11-12
status: record
areas: [tone-colour]
seq: 52
---

## Blacks / Whites grid again (2026-11-12; owner)
- Owner: "with the color profiles getting long", combine Blacks and Whites into one grid row like the WB (A-B / G-M)
  grid again (bw1, 2026-11-08, was turned down: "that don't look too good"; code in commit 2fa6a5c). This time the
  grid is black on the Blacks axis and white on the Whites axis. Mock-ups (private project folder, mockups/): plain
  black edges vanish on the dark screen; owner chose **D**: black -/+ boxes left / right (Blacks), white -/+ boxes
  top / bottom (Whites), and the grid's edges black (outlined) and white to match.
- Port plan (bw1 = commit 2fa6a5c, on v0.25 code; branch `feature/v0.28-bw-grid` from feature/v0.28-halation):
  - Row: BK_IT becomes the one-option grid row (it_tab {BK_IT, bk_title, bw_l0 "Blacks / Whites", bw_l1 / bw_l2
    IC_BW}); WH_IT leaves pm_list. Bars **BWB = 0x7ef0 + k (row 15; 0x7ed0 is now HLB)**, **class 14** (bw1 used 12,
    now Halation; 13 is Tone Balance), so every bw1 "class >= 11 = grid" test becomes "class 11 or 14": SL_VAL
    (wb_draw mode), sl_cnt (1), LOWCNT (0, 1), sl_set0 (nothing stored). sl_slot / sl_gb: BWB and BK_IT -> 14.
    CHC bw_a..bw_f, lc_bw; build.py: BK_IT 'bw' in the OWN switch loop (as AB_IT 'wg'), BK / WH out of the slider
    loop. gr_lc BK_IT -> bw_tab. The BKB / WHB bar ids and classes 5 / 6 stay (gr_id maps the grid's ids to them).
  - Grid screen (gr_mode 1, gr_lmode; gr_upd by row; gr_id + BKB - ABB; gr_pub's dot from +47 / +48): ic_get swaps
    while gr_flag and gr_mode = 1: box letters G 10324 / A 10327 / B 10325 / M 10328 -> look D boxes (A '+' and B
    '-' black, G '+' and M '-' white, 32 x 32), header letters -> '+' / '-', "WBAuto" 11240 -> "Blk/Wht", and the
    grid's coloured edges -> black (left / right) and white (top / bottom): find which of 10904..10907 carries them.
  - Pictures (ours, LABELS.BIN 'WBG1' section, mkicons): bw_top "Blk/Wht" 82 x 30, the four boxes, the header '+',
    the edge picture; glyphs '+', '-', '/' for the left cell "Blk/Wht" over "+2/-1" (xb_wbc mode 1, two stream
    buffers). Sizes then: GUIDES.BIN block, LABELS.BIN, ext11 / ext12.
- **g1 (branch feature/v0.28-bw-grid; VERSION "v0.28-dev (Blacks / Whites grid g1)"; emulator only):** the port as
  planned: BK_IT the one-option grid row (BWB 0x7ef0 + k, class 14; bw_l0 "Blacks / Whites", left cell IC_BK =
  mkicons PICTURES[0] now a 100 x 76 "Blk" / "Wht" cell, without values), WH_IT out of pm_list; gr_mode / gr_lmode
  (gr_upd reloads scene 498 between the two grid rows), gr_id + BKB - ABB, gr_pub from +47 / +48. ic_get, while
  gr_flag and gr_mode = 1: the WB mode title 11218..11248 (each mode with and without '*': 11223 "WBAuto", 11240
  "WBAuto*", tables 0x6139a694 / 0x614778fc) and bwg_swap {10904 square, 10327 A, 10325 B, 10324 G, 10328 M, header
  letters 10813 / 10814 / 10817 / 10818 '+', 10815 / 10816 / 10820 '-'} -> our IC_BWG 0x7f70.. (mkicons
  bwg_pictures, build.py bwg.inc in ext12: square 206 x 206 drawn to the camera's layout (fill 52, cross and 15 ticks
  in 81, 6 px bands; black bands outlined in 81), boxes 32 x 32, header signs 16 x 30, title 86 x 44).
  om-emu: the row with our square and boxes; OK -> fine-tune, header "Blk/Wht 0 . 0" (also with Sunny WB), dial ->
  "0 . +1" / "+1 . +2" with the dot; MENU back; the WB row's coloured G / B / A / M grid unchanged. ext11 53264,
  ext12 214176 B. Package E1479999.BIN 33171059…, GUIDES.BIN 511b434b… (LABELS / TONES as before).
- **g1 camera (owner, 2026-11-12, photo of the screen): "This is looking good."** The row's grid shows the black / white
  boxes and edges as look D (camera-tested). Owner asks: (1) 7 steps each way to match the WB grid; (2) the values in
  the left cell, as the WB row's "WB± B1.M1".
- **g2 (owner: 7 steps as the WB grid; the values in the left cell):** Blacks / Whites -7..+7 with the same step
  (owner: "Two more steps"): tone clamps 15 / 7 (was 11 / 5), sl_cnt 15 and LOWCNT -7 for classes 5 / 6, sl_set0
  range, pf_lo +39 / +40 -7, build.py RANGES blacks / whites (-7, 7) (an older firmware's sd_check refuses a BUNDLES.BIN
  with +47 / +48 beyond 5: going back needs them within 5). Left cell: bw1's xb_wbc mode 1 (two stream buffers, top
  "Blk/Wht" from LABELS.BIN 'WBG1' pictures), bw1's mklabels / mkicons (WBC_CHARS + '+', '-', '/'; WBC_N in the block's
  inc), wb_draw with the mode (wb_desc / bw_desc, +24 drawn-for), wb_v + 36, IC_BW 0x7f7f -> bw_desc (our static
  "Blk / Wht" until drawn), SL_VAL class 14 -> wb_draw mode 1. om-emu: cell "Blk/Wht +3/+7"; fine-tune header
  "+3 . +7", the dot at the grid's top edge at +7 (the screen stops at the facade's 15); the WB row unchanged.
  LABELS.BIN 88f4c049… (= bw1's), GUIDES.BIN c3449baf…, E1479999.BIN d4941147….
- **g2 camera (owner, 2026-11-12): "that works and looks good"** (camera-tested: -7..+7, the values in the left cell).
  Owner: an icon for the cell like the WB row's WB± icon (instead of the word "Blk/Wht").
- **g3 (2026-11-12, emulator only): the cell's icon.** The owner chose icon A from two drawn previews: a plate like
  the WB row's WB± icon reading "B/W" with a ± square (82×30, drawn from scratch in `mkicons.bw_top()`; dark text on
  a white plate, the square's upper-left half dark with a white '+', a dark '−' lower right). It replaces the word
  picture "Blk/Wht" in WBG1 (LABELS.BIN); firmware and GUIDES differ from g2 in 12 / 17 bytes (the version string). om-emu: the cell
  shows the icon alone at 0 / 0 and the icon over "+2/+3" when set, the WB row unchanged. LABELS.BIN eac8eb47…,
  GUIDES.BIN 98640306…, E1479999.BIN d931c334….
- **g4 (2026-11-12, emulator only): at 0 / 0 the icon alone, bigger and centred** (owner, after g3: "when the b/w grid
  and the wb grid are at zero, the icon should be centered and bigger", for both rows). `mkicons.plate_icon(text, k)`
  is g3's plate made scalable (k = 1 gives bw_top's plate exactly, checked); `zero_cell()` puts it at k = 1.4 (92 x 42)
  in the middle of the 100 x 76 cell, for "WB" and "B/W" (the WB one is our drawing too, in the style of the camera's
  WB± picture, which the cell keeps over its values). build.py: zc_tab / zc_p0..1 in bwg.inc (ext12); wb_draw points
  the descriptor there when both values are 0 (no xb_wbc call). om-emu: both rows big at 0 / 0, "B/W" small over
  "+2/+3" when set, big again back at 0 / 0. LABELS.BIN unchanged from g3 (eac8eb47…).
- **g4 camera (owner, 2026-11-12): the big icons' left and right edges are clipped.** The Picture Mode list shows only
  an 82 px strip of the 100 x 76 cell, cell x 9..90 (WBC_IX, the WB± picture's slot): om-emu shows it too (the
  92 px plate's dark edges missing; I missed it in the g4 shots). Lesson: measure the drawn edges in the emulator
  shot, not only look at it.
- **g5 (2026-11-12, emulator only):** ZC_K 1.2 (plate 79 x 36), centred in the shown strip (`mkicons.ZC_WIN`, an
  assert keeps it inside). om-emu: both plates' dark edges visible on both sides (screen x 15..93 in the strip
  14..95). E1479999.BIN 93f434d3…, GUIDES.BIN efd62b87…, LABELS.BIN unchanged (eac8eb47…).
- **g5 camera (owner, 2026-11-12): "that looks great! and works well too"** (camera-tested: the 0 / 0 icons whole,
  the B/W icon, -7..+7, the values). The Blacks / Whites grid is done on the camera; the Control Panel part (one
  Blacks / Whites grid or two -7..+7 sliders, export gated to v0.28) comes with its v0.28 work.
