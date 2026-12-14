---
date: 2026-12-13
status: camera-tested
areas: [menus]
branch: feature/row-pages-band
issues: [159]
---

## Row page titles drawn by the camera in its own font (#159, camera-titles-1: camera-tested; -2 emulator only)
- **Why not a text object:** the wheel screen's objects are built by its class's constructor 0x61176e92 (vtable
  0x61452398) in a fixed loop, k = 1..11 (`cmp 12`), each from the pointer list at 0x60377954 + 4k into the screen's
  array at screen + 792 + 4k (12 slots). No slot is free, and every one of the 11 picture objects (labels at y 112 /
  458, the frame, the guide) draws on the colour wheel and Split toning pages too, so none can be turned into a text
  object.
- **The camera's text routines (E147 run-time addresses = om-emu's E143 address ported, - 0x50000000 + 0x60021020):**
  DrawText 0x610e7818 (a0 gc, d0 a 24-byte style {u32 colour, u32, u32, u8 h-align, u8 v-align, 4 x u16 margins, u8
  edge, 0}, d1 UTF-16 string, a1 box {x1, y1, x2, y2}), entered `call ..,[d2,d3,a2,a3],16`; DrawTextById 0x610eaf25
  (d0 a string id: the string getter 0x610f56a6, then DrawText); the GUI's bitmap draw 0x610f784f. The slider titles:
  gc 0x62bb6cd8 (the same gc draws the wheel screen's pictures), colour 13, 15, 15, centred both ways, edge 7, box 409 x
  61 at (245, 446). No font set call on the way (the gc keeps the menu font).
- **The picture object's draw** (0x610da9xx..0x610dac..): (28,sp) the gc, its origin the object's corner; the
  picture lookup 0x610f5611 at 0x610daa18; the draw 0x610eb153 at 0x610daba8 (d0 the picture id, d1 / a1 x / y, (4,sp)
  / (8,sp) w / h); (64..70,sp) the drawn rectangle in the object's coordinates (x1, y1, x2, y2); every draw path joins at
  0x610dabe4 (mov (36,sp),a0; mov a3,a1; call 0x610e59ef,[],4; then 0x610dabee). Nothing jumps into 0x610dabe5..e8;
  neither 0x610e59ef nor the code after reads d0 / d1. The site is in section 6 (flag 1, loaded after section 4).
- **rowtitle.s (.hook_rt at 0x610dabe4 -> rt_draw, .ext16):** on our row page (pg_key set, GDESC + 16 = hb_cur, the
  rectangle 679 x 119) DrawText with the slider titles' style and the page's title (card/mkrowpage.py PAGES, emitted as
  pg_tptr / pg_tt*) in TITLE_BOX (88, -12, 497, 49) of the page object: the camera's title box 6 rows lower, so the
  letters stay inside the object and go with its redraws. 1 KB below sp zeroed first (DrawText's iterator skip count,
  om-emu H-STACK). The page picture drops its own title (CAMERA_TITLE); the note stays (worst stream 13,396 B).
- om-emu: titles in the camera's font on all four pages, centred as "Contrast"; kept through dial turns; none left on
  the Color wheel / Split toning pages after a row page; the viewfinder the same. Test
  `row-page-title-drawn-by-the-camera` (caught on the band build 9bad1e5). Not known (camera): the look, any flicker,
  the stack question behind H-STACK.
- **Camera (owner, 2026-12-13, camera-titles-1, package fc063288):** "the titles work". Full suite 368 pass, 0 FAIL.
- **camera-titles-2 (81a9f3b; emulator only):** owner: "update all the custom titles" (Curves, Color Mix, the H/S/L
  and Split Tone hints) and the sliders "screen edge to screen edge like all the other color profile adjustments".
  - The gc (0x62bb6cd8) at the hook, as shorts: +12 / +14 the origin (the object's x / y negated), +24..+30 the clip
    (x1, y1, x2, y2 inclusive, screen). Every page redraw begins with a rect (0, 0, 900, 600, colour 255) over the
    whole layer (draw log), so drawing outside the object does not linger. The camera's picture draw by descriptor:
    0x610eaf3d (a0 gc, d0 / d1 x / y in object coordinates, a1 -> -> descriptor {14, w, h, 8, 0, 0, len, stream},
    (4,sp) / (8,sp) w / h, (12,sp) 0), `call ..,[d2,d3,a2,a3],40`; by id 0x610eb153 (d0 id, the lookup 0x610f5611).
  - The picture id at the hook: (12, (32,sp)->table + 16 (20,sp)->state) (0x610dab74). Our curve guides: 16247 / 16248
    with cv_on 1..3; their object 180 x 120.
  - The wheel screen's guide object 790 x 120 at x 55 rear / 5 viewfinder (0x61451e50; mkhbar PW 790, BARX 102 clear
    before every bar row in hbar.s / stwheel.s so the bars stay at rear x 157). Worst streams HB 14252, ST 14484, PG
    14812 (HB_BUF 16384; a 900-wide page with the bars padded would not fit: hence 790 and the band's sides drawn).
  - rt_band: tile 160 x 16 of GROUND, over (0..x-1, 510..599), (x+790..899 / 799, 510..599), (x..x+789, 584..599).
  - Tests `row-pages-band-edge-to-edge`, `bar-hints-drawn-by-the-camera` (both caught on 20c6325).
- **Camera (owner, camera-titles-2 photo):** band and rows edge to edge good; "the top of the titles get slightly cut
  off" (the camera clips DrawText at the gc clip, the object's top y 464; om-emu does not clip text there), and the
  note should "match camera theme more". **camera-titles-3 (b2ed292, emulator only):** rt_text lifts the clip's top 24
  rows for the draw and puts it back, so the titles use the camera's own title box (y 446..507, rows -18..43 of the
  page; Curves -12..49 of its object at 458); the note drawn the same way, right-aligned at the page's x 785 (pictures
  leave it clear, mkrowpage CAMERA_NOTE); Glow / Clarity's note "* not live" (the long one ran into the title at the
  camera's size). Test `row-page-title-and-note-at-the-camera-place` (caught on 81a9f3b).
