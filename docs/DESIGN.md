# Design language for the camera pages

Rules for every page our firmware draws on the OM-3's screens (Picture Mode rows, row pages, curve and colour pages,
hints, left-column cells), so that ours look like the camera's own menus. They apply to our pages and to pages from
contributors. Owner, 2026-12-13: "design language rules for the firmware going forward".

The rules come from the camera test of PR #152 (crombach's new Picture Mode pages) on 2026-12-13 and the fixes that
followed on `feature/row-pages-band` (issue #159; test builds row-band-1 and camera-titles-1 to -7), plus older notes.
Each rule says how it is known, as `AGENTS.md` asks: **camera-tested** (seen on the owner's OM-3), **emulator only**,
**analysis**, or **waiting** (built, the camera test not in yet).

**The lesson behind most of these rules: om-emu does not draw the wheel screen, text or clipping the way the camera
does.** Six things that looked right in the emulator were wrong on the camera: the missing grey band, the cut title
tops, letters too thin, a note in the wrong font, overlapping rows, the INFO key on the wrong side. Check every page
on the camera. The table in [The emulator lies here](#the-emulator-lies-here) lists what om-emu gets wrong.

Coordinates are GUI pixels on the rear screen (900 x 600) unless a rule says viewfinder. x grows to the right, y
down. Sources: `card/mkrowpage.py`, `firmware/src/rowtitle.s` (on `feature/row-pages-band`), `firmware/mkicons.py`,
`firmware/rgbpics.py`, `firmware/build.py` (`DATA`, the layout rects), and the notes named in each section.

![A row page's layout on the rear screen](design/row-page-layout.svg)

*A schematic of a row page (our own drawing from the numbers below, not a screenshot).*

## 1. Titles

| Rule | Numbers | Status |
|---|---|---|
| **The camera draws the title text** with its own text routine (DrawText) and its one font. Do not draw titles into our pictures. | `rowtitle.s` calls DrawText 0x610e7818 with the camera's slider-title style: colour 13, edge 7, centred both ways. | camera-tested (camera-titles-1, "the titles work") |
| **Set the font before you draw.** Around DrawText, set font id 1 (GcSetFontById 0x610f459d), draw mode 2 (0x610f4647), and put the old font and mode back after (0x610f50d1), as the camera's text object does. Without it the camera draws with whatever font is current: bolder and bigger. | The camera has one font on the English OM-3: id 1, "OlympusLanguage_enutft". | camera-tested (camera-titles-3 showed the bold title; -4 fixed it) |
| **Height:** the title sits in the camera's own title box: rows 446..507, baseline at about y 492, 18 rows above the band's top (y 510). Ours is the same box as the camera's "Contrast" or "Sharpness". | Slider titles: box (245, 446) 409 x 61. Choice-row titles ("Channel Swap", film list): box (170, 446) 559 x 61. | camera-tested (camera-titles-3) |
| **Clipping:** the camera clips text at its graphics context's clip box, which is our page object (top y 464 or 509). A title above the object is cut off. Lift the clip's top (and its left edge for left-aligned text) for the draw, then put it back. | `rowtitle.s` `rt_lift`: clip +24..+30 in the gc (0x62bb6cd8); top lifted 24 rows, x1 to 0. | camera-tested (camera-titles-2 cut the tops; -3 whole) |
| **Centred, as the camera's.** Slider and choice titles are centred in the title box, around screen x 450. Do not move a centred camera title to the left. | | camera-tested (camera-titles-6: "why is channel swap to the left side now? it should still be centered") |
| **Pages with a guide at the left** (Curves, Color Mix, the H/S/L and Split Tone bars): the title goes at the left, over the guide's INFO key, where "H/S/L" starts (rear x 163, viewfinder 113). | Curves / Color Mix: the H&S guide object at rear x 163, y 458, 180 x 120. | camera-tested at the left (camera-titles-5, "good"); **waiting**: the title centred over its INFO key (camera-titles-7; owner: "should be centered with the info below") |
| **Letter weight:** large text is the camera's, so it matches. Any letters we still draw as pictures get stems 1 px heavier than DejaVu Sans Condensed gives; the camera's letters are heavier than our first attempt. | `mkrowpage.put_text`, `rgbpics.guide5` | camera-tested (row-band-1) |
| **No "±" in DrawText.** The camera's font has no "±". A value drawn as text shows "0" for zero; a value drawn as a picture can show "±0". | | emulator only |
| **Titles use the camera's words** where it has them: "WB Compensation", "Film Grain Effect", "Shading Effect", "Noise Filter", "Vignette". | The camera's string table (section 01). | analysis |

## 2. Notes and values beside a title

| Rule | Numbers | Status |
|---|---|---|
| **A value on the title line** sits at the right of the title, as the camera's "±0" beside "Contrast". | Contrast's "±0" at x 666..698; ours (Glow / Clarity) at x 642..722. | waiting (camera-titles-5 built it; the owner's notes on -5 / -6 did not mention it) |
| **A note** (for example "not shown live") is **small and right-aligned**: its right edge at rear x 841 (the page's right edge), baseline at about y 490, on the title line. | Picture 30 rows high, letter cap 21. | camera-tested size (camera-titles-4 said "too big" at title size; -5 small) |
| **Small text is a picture.** The camera has one font at one size, so anything smaller than a title (notes, legends under a slider, the left column's words) is ours, drawn as a picture in DejaVu Sans Condensed with a white fill and a 2 px dark edge. The camera's own small labels ("Sat ±0", the left column's "±0") are pictures too. | Note cap 21, slider legend cap 17, left-cell value cap 23. | camera-tested (camera-titles-5) |
| **Short wording.** Three words or fewer, the same words on every page. "not shown live" on Halation, Film Grain and Glow / Clarity; "* not live" was rejected. | | camera-tested (camera-titles-3, owner) |

## 3. Slider and row pages

| Rule | Numbers | Status |
|---|---|---|
| **Paint the grey band yourself.** The camera draws a see-through grey band behind its own sliders, but not behind our pages (it never draws the wheel screen's frame picture 10957 there). om-emu does draw it, which hides the mistake. Our page paints it. | Palette 62 entry 52 = 0x99282828 (60 % dark grey). Rows y 510..599. | camera-tested (row-band-1, "the band works", "the grey shading looks good") |
| **Band and rows edge to edge**, as the camera's own colour-profile pages: the band across the whole 900 px, the sliders from the - at the left to the + at the right. | Page object rear x 55, y 509, 790 x 91 (viewfinder x 5); the band's sides outside it painted by `rt_band`. Sliders rear x 161..833. | camera-tested (camera-titles-2, "band and rows edge to edge good") |
| **Above the band stays clear**: the title rows show the live view through them. | | camera-tested (row-band-1) |
| **Sliders look like the camera's Contrast:** a black line, no step dots, a lime knob in a 2 px black edge, a white dot in a black edge over the value as built (the film's own value), a white - and + at the ends. | Line black (palette 62 entry 7). Knob lime 0xffd4ec00 (entry 108, written at each draw). One slider (Glow / Clarity, Contrast's size): - x 56..93, line x 138..761 y 553..556 (4 rows), knob 36 px across, + x 806..843. Two sliders: line 3 rows, knob radius 11, - and + 24 px wide. | waiting (camera-titles-4 / -5; the owner's notes on -5 / -6 did not mention the sliders) |
| **Choice rows** (Off / On, Off / Low / Std / High) spread their words from the - sign's place to the + sign's place; the chosen word sits in an olive box the height of its row less 2 px. | Box 0xff6e8501 (entry 109), rows 1..43 of the 45-row bar, 2 px in from each side of its cell. | waiting |
| **Two rows never touch.** Each row is 45 px high (y 510..554 and 555..599). Its text is centred on its row. A row with a letter that hangs below the line (the g in "Vignette") goes on top, so the screen's bottom edge cannot cut it. | | camera-tested problem: 36 rows apart overlapped (camera-titles-5), centred rows too high when moved up (-6); **waiting**: centred again with Vignette on top (camera-titles-7) |
| **Names and values are camera text** (DrawText, as the titles), white; our pictures keep only the dial signs, sliders and chosen-word boxes. | Name box right edge at page x 249, value box page x 250..299. | camera-tested (camera-titles-4) |
| **Which dial steps which value:** the rear dial the top row, the front dial the second. Each row shows its dial's sign at the left. Lower values on the left. | | camera-tested (PR #152) |
| **One page, related values:** put two values that belong together on one page (Halation Strength and Radius, Film Grain Strength and Size, Vignette and Noise Filter). | | camera-tested (PR #152) |

## 4. Hints and keys

| Rule | Numbers | Status |
|---|---|---|
| **One style for every INFO key:** the word, then a white "INFO" key, as the camera's "Mid [INFO]" on its tone curve page. | Camera's "Mid [INFO]": 124 x 50, key 60 x 36 at rows 7..42, "INFO" 26 rows, word 30 px with 3 px stems, 8 px from the key. Ours (`rgbpics.guide5`): 145 x 50. | camera-tested (v0.41-a5 / -a6: "the text and icon need to all be the same") |
| **The INFO key and its box go at the left, under the title**, as "H/S/L [INFO]". | The H&S guide object moved to rear x 163 / viewfinder 113 (`build.py` 0x6146693c, its frame 0x6146692c). | waiting (camera-titles-6 / -7) |

## 5. Graphs and wheels (Curves, Color Mix)

| Rule | Numbers | Status |
|---|---|---|
| **Store one picture, tint it live.** The four curve pages (Tone, Red, Green, Blue) share one graph picture, tinted per page at run time. The Color Mix wheel is a stored picture; only the spokes and dots are drawn live. | Saved about 36 KB (PR #152). | camera-tested (PR #152) |
| **Thin lines in the camera's style:** thin grey grid lines or rings, white curves and spokes. Colours from palette entries the pages already use; new colours go in palette 62's spare entries 108..120, written at each draw. | | camera-tested (PR #152) |
| **The first view after opening Picture Mode starts from the camera's template.** The camera copies the page's objects from their template each time Picture Mode opens, so a change made to an object at a later draw shows only from the second view. Make a change where the template is read, and test the first view, not only after going back. | `build.py` note on 0x61451e40. | camera-tested (PR #152 SD tests 4-6: "cut off at first", then whole from the first view) |

## 6. The left icon column

| Rule | Numbers | Status |
|---|---|---|
| **Follow the camera's three cell kinds:** number rows = a picture and the number beside it (as ◐ ±0); choice rows = a small name over the value (as "COLOR / 1"); page rows = a small picture of the page (as the H&S curve box). | Number-row picture 46 x 46; choice cell 100 x 76; wide cells 82 x 62. | camera-tested (v0.23 onwards) |
| **A cell with a value is laid out as the camera's "(icon) ±0":** a 34 px icon, its value to the right at the camera's 23 px digit height. | Channel Swap's cell (`mkicons.swap_cell`). | waiting (camera-titles-4) |
| **Pictures, not letters,** for row icons where a picture reads ("B/W" read as monochrome). | | analysis (colour-menu design, 2026-11-15) |

## 7. The '*' changed marker

| Rule | Status |
|---|---|
| A row gets a '*' only when it differs from its profile's or film's default. A change on one row never stars another row. The profile name ("COLOR 1*", "FILM 3*") gets one when any row does. | camera-tested (2026-11-14, [stars](../research/notes/2026-11-14-picture-mode-display-stars-and-saving.md)) |
| A row with two values (Corrections) is starred when either differs. | emulator only (PR #152, test `corrections-page-vignette-and-noise-filter`) |

## 8. Viewfinder and rear screen

| Rule | Numbers | Status |
|---|---|---|
| **Every layout rect has two copies:** the camera's rect pair is (viewfinder x, y, w, h, rear x, y, w, h). Change both. The viewfinder's is usually 50 px left of the rear's. | Row page 5 / 55; the curve key 113 / 163. | emulator only |
| **The viewfinder's GUI is 800 px wide** (scaled 1.28 to 1024 x 768 at Style 3): a 900 px picture is clipped to 800. Keep what matters inside the 800 px. | | emulator only |
| **Check every page in the viewfinder too.** | | analysis (each #159 test build asks for it; no viewfinder problem reported so far) |
| The viewfinder shows the GUI layers see-through (level 89, 70 %); a solid element in live view needs its layer at full level (as the Border band). | | camera-tested (2026-12-09, [band](../research/notes/2026-12-09-border-band-see-through-in-the-viewfinder.md)) |

## 9. Do not move the camera's own layout boxes

| Rule | Status |
|---|---|
| **A camera layout rect is often shared by several screens.** WB Compensation's title rect (0x61398932) is also Channel Swap's and the film list's; moving it moved all three. Moving the curve guide area moved the camera's own Highlight & Shadow guide (a COLOR with no film) too. Before changing a camera rect, find every screen that uses it; prefer drawing our own text over moving the camera's box. | camera-tested (camera-titles-6) |

## 10. Space limits that shape the design

| Limit | Numbers | Status |
|---|---|---|
| A page picture's stream must fit the page buffer. A 900 px wide page with padded bars does not fit, hence the 790 px page and the band's sides painted separately. | `HB_BUF` 16,384 B (`build.py` asserts); worst pages today 14-16 KB. | analysis (build checks) |
| Code space is nearly full: `.ext11` 65,280 of 65,536 B, `.ext13` full, the GUIDES.BIN block 16,448 B. | See `firmware/editor.ld` and the firmware space audit. | analysis |
| So: large text as camera text (no picture bytes), small text as small pictures, shared pictures tinted at run time, only moving parts (knob, spokes, dots) drawn live. | | camera-tested (PR #152, #159) |

## The emulator lies here

| What om-emu does | What the camera does | Found |
|---|---|---|
| Draws the grey band (picture 10957) under our row pages | Draws no band there | row-band-1 |
| Draws text past the clip box | Clips text at the page object: title tops cut | camera-titles-2 |
| Always has font 1 current | May have another font current: titles bold and big | camera-titles-3 |
| Shows our picture letters looking fine | The letters look thin beside the camera's | row-band-1 |
| Calls our hook at the guide frame's picture lookup | Never calls it there (log: "guide frame lookups 0") | PR #152 SD test 2 |
| Does not draw the camera's colour wheel | Draws it | PR #152 |
| Rows 36 px apart looked clear | They overlapped | camera-titles-5 |

## Checklist for a new page

1. Title: camera text (DrawText, font id 1 set and put back), in the camera's title box, clip lifted for the draw;
   centred, or at the left only when a guide sits at the left.
2. Small text (notes, legends, cell values) as pictures: white, 2 px dark edge, stems 1 px heavier; short words, the
   camera's terms.
3. Sliders as Contrast's; the band painted by the page, edge to edge; rows 45 px, text centred, never touching.
4. Rear dial = top value, front dial = second; lower values on the left.
5. INFO key in the one style, at the left under the title.
6. The '*' only for that row's own change.
7. Both copies of every layout rect; nothing important past 800 px for the viewfinder.
8. No camera layout rect moved without checking every screen that shares it.
9. The page stream under 16,384 B; share pictures and tint them rather than store copies.
10. **Check on the camera, not only the emulator:** the band, clipping, the font, letter weight, spacing, the first
    view after opening Picture Mode, the viewfinder. Send the owner a test build with a TEST-STEPS list of exactly
    these.
11. A test in `tools/test/emu_test.py` for each place you draw (ink / no ink in a box), as the #159 tests do.
