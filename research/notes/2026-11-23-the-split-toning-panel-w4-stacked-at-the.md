---
date: 2026-11-23
status: emulator
areas: [split-tone]
seq: 220
---

## The Split toning panel, w4: stacked (at the right), the point moves; the widget moved at run time (2026-11-23; emulator only)
- **w3 camera result (owner, 2026-11-23, photo in test-builds/2026-11-23-split-tone-panel-3/camera-results):** the
  camera's wheel is gone on the Split toning row (camera-tested: the +268 word of setting 275's block), the panel,
  points, cursor ring and dial work. Owner: "When I adjust the value on the wheel the dot from the wheel should move
  with the value, not still stay in that center position"; "still hard to read and see based on how small it is ...
  the wheels being on the left side of the screen and stacked. So highlight wheel on top. Shadow wheel below it. Balance
  below that (the balance bar horizontal instead of vertical."
- **The point moves:** per colour an eraser sprite (the 7 x 7 patch of the wheel without points at that colour's point);
  with a tint (strength > 0) it is laid over the tint colour's point before the dot is drawn.
- **Size limits (static):** malloc 0x60024068 has pools <= 192 / 2112 / 16448 B, larger -> 0, so one picture's stream
  is at most 16448 B; type 11 runs are at most 16 px, so a picture costs at least width / 16 tokens a row. Sharing one
  static 400-wide place with the bar made a tall place impossible (the bar would need ~20 KB of clear rows).
- **The widgets (om-emu dumps):** the guide's two widgets are heap objects (method table 0x6135993c, id word
  0x03c68003 frame / 0x03c78003 picture at +4, the rectangle in use at +8, their copies of the layout's rectangles at
  +0x140 viewfinder / +0x148 rear screen), children 6 and 7 of the screen's widget parent (list at parent + 0x328).
  The static word 0x608546f8 points at the open screen's layout object, whose +0xdc is that parent. Widget records
  0x6145213c (frame: rect 0x61451e40, pictures 0x27bc / 0x27bd) and 0x61452194 (picture: rect 0x61451e50, pictures
  0x3f75 / 0x3f76 = GDESC / SDESC in the descriptor pointer table near 0xa46a3b60).
- **w4:** st_place (stwheel.s) walks 0x608546f8 -> +0xdc -> child, checks every step (0x62...... word-aligned pointers,
  method table, id word, the rectangles' copies = one of our two places) and writes the place: the picture widget to
  the panel's (rear (116, 97, 188, 481), viewfinder x 75), the frame to 4 x 4 under the Shadows wheel (it showed as an
  empty box where the bar was). st_rd calls it after a good join and draws only if it answered; hb_gsel (every gd_set)
  puts the bar's place back. om-emu: the panel draws whole at the new place on the same update, the bar back at its
  place on the wheel row, nothing left behind. Static rectangles: both the bar's 400 x 64 again; mkhbar.PAD 0.
- **The panel:** 188 x 481, wheels radius 84 at x 94 (Highlights y 92, Shadows y 298), names under them, the Balance bar
  and "Balance" + value at the bottom; largest stream of 1,500 random states 15,884 B (HB_BUF 16448).
- **Not known (camera only):** the same heap layout and pointer on the camera; that the camera redraws from the
  object's rectangle as om-emu does; the viewfinder's place; INFO order on this layout (kept: Shadows -> Balance ->
  Highlights).
- **Next, if w4 works (not built):** each wheel its own picture (the frame widget's picture list repointed to a
  descriptor of ours), for wheels of about 230 px.
- **Right, not left (owner, the same day):** "I meant the right side not left side"; after a first try at x 412 (left
  of the camera's column): "that looks center to me. I want it right, kind of like the position where the other things
  go (wheels, grids, etc.)". The camera's wheel sat at x 545..849 between "Color" (y 112) and the page label (y 458),
  306 px; the stacked panel is 481 tall, so the camera's column there has to move. All of it is children of the same
  widget parent (slots 0x31c..0x33c: 0x179 / 0x3c0 dial marks, 0x3c1 "Color", 0x3c2 swatch, 0x3c3 the page label,
  0x3c4 its value (a text widget: method table 0x6135946c, id word 0x03c48013, rectangle copies at +0xc0 / +0xc8),
  0x3c5, 0x3be / 0x3bf Reset; the viewfinder's copies are 80 px left of the rear screen's). st_place (table st_wt, 11
  widgets, each checked by its method table, id word and rectangles) puts the panel at rear (706, 97, 188, 481) /
  viewfinder x 626 and the column 196 px left while the panel shows; hb_gsel puts all of it back. om-emu: the panel at
  the right edge, "Color", "Tint" + value and Reset beside it, everything back on the colour wheel row and the other rows.
- **Package:** `test-builds/2026-11-23-split-tone-panel-4` (commit 5a02877; E1479999.BIN 6b06ef27…b437, GUIDES.BIN
  34d39c97…60cf). On s2 + w3, not p3.
- **Suite (w4, 5a02877, built twice the same):** 141 pass, 0 known, 1 FAIL static:changed-bytes: 26 runs, the same list
  as w1 (the picture widget's static rectangle is the bar's again). On the owner's card 2026-11-23 (owner, in the
  session: "put w4 on the card when the suite passes"); checksums verified.
