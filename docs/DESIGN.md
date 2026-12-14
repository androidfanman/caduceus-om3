# Design language for the camera pages

Rules for every page our firmware draws on the OM-3's screens (Picture Mode rows and pages, hints, left-column
cells, menu rows), so that ours look like the camera's own. They apply to our pages and to pages from contributors.
Owner, 2026-12-13: "design language rules for the firmware going forward"; then: "analyze the stock firmware and its
screens, menus, etc. Then base the design rules on that."

So this file has four parts:

- **A. How the camera draws its own pages**: measured from the stock firmware 1.1 (no patches) running in om-emu.
- **B. Rules for our pages**, each taken from part A.
- **C. Where our pages differ from the camera's today**: the owner's calls.
- **D. Matching the camera on the camera**: what om-emu draws differently, learned on the owner's camera.

**Status words** (as `AGENTS.md` asks): **stock** = measured on the stock firmware in om-emu. om-emu runs the camera's
own drawing code, so the positions and colours are the firmware's, but om-emu is not the camera (part D lists where it
differs). **camera-tested** = seen on the owner's OM-3. **emulator only**, **analysis**, **waiting** (built, the
camera result not in yet).

Coordinates are GUI pixels on the rear screen, 900 x 600, x to the right, y down, unless a line says viewfinder.
How the measurements were made: [How this was measured](#how-this-was-measured).

![Two stock pages, drawn from the measurements](design/row-page-layout.svg)

*Schematics of two stock pages (Contrast, a slider page; Gradation, a choice page), our own drawing from the numbers
below, not screenshots.*

---

## A. How the camera draws its own pages (stock firmware 1.1)

### A1. Two families of screens

| Family | Where | Looks |
|---|---|---|
| **Live-view pages** | Picture Mode and its rows, the super control panel, the shooting screen | Drawn over the live picture. All text white with a black outline. Grey bands and columns are see-through. |
| **Menus** | MENU: the tabs, lists of rows, pop-ups | Solid dark background. Text without an outline. A coloured bar marks the chosen row (the tab's colour: magenta on the wrench tab, gold on the gear tab). |

Our pages so far are live-view pages (Picture Mode); any menu rows of ours go in the menus.

### A2. Text: one font, one size

| Fact | Numbers | Status |
|---|---|---|
| The camera draws all its words with one routine (DrawText 0x610e7818) and **one font**, at **one size**. Every text box on every page is 61 rows high. On the English OM-3 only font 1 ("OlympusLanguage_enutft") exists. | 55 text draws logged across Picture Mode (COLOR, MONO, standard modes, ART, Color Creator), the panel and the menus: all 61 rows. | stock |
| A capital with its outline is about 34 rows tall (the "C" of "Contrast": y 460..493). | | stock |
| Live-view text: colour 13 (white) with edge 7 (a black outline). Menu text: colour 13, no edge. Menu page titles ("1.Card/Folder/File"): colour 19. A pop-up's title: colour 16 (orange). A row that cannot be chosen: colour 22 (grey). | | stock |
| **Anything smaller than that size is a picture**, not text: the left column's words ("COLOR / 1", "Color / Vivid"), "±0" values, the wheel's "Vivid ±0", the curve's "Sh ±0 / Mid ±0 / Hi ±0", the strip words ("COLOR 1..4", "Auto Norm High Low"). | Strip words 32 rows tall (two-line words 52 rows); left-column values "±0" 24 rows; curve labels 24 rows. | stock |
| The font has no "±"; "±0" is always a picture. | | stock (camera-titles-5) |

### A3. The title line of a Picture Mode page

| Fact | Numbers | Status |
|---|---|---|
| Every Picture Mode page with a title has it on **one line, y 446..507**, just above the band. | | stock |
| The title is **always centred on the middle of the screen** (x 449.5 rear). | Slider pages: box 245..654 (409 wide). Choice pages, the profile row and "Picture Mode": box 170..729 (559 wide). Both centred on x 449.5. | stock |
| **Slider pages show the value right of the title**, as a picture: "Contrast ±0". **Choice pages show no value** beside the title ("Gradation", "Film Grain Effect", "Monochrome Color"): the chosen choice in the band is the value. | Value "±0" x 666..698, y 462..491. | stock |
| At the right end of the title line, a **dial sign** says which dial changes the value. | x 844..885, y 469..486. | stock |
| **The pages with a picture have no title**: the colour wheel page and the Highlight & Shadow curve page show only their picture, its labels and an INFO hint. | | stock |
| The profile's own name is drawn at the top left of the super control panel ("Color Profile 1", left-aligned at x 10, y 45). | | stock |

### A4. The band

| Fact | Numbers | Status |
|---|---|---|
| Slider and choice pages sit on a **see-through grey band across the whole screen**, y 510..599 (90 rows). | Palette 62 entry 52 = 0x99282828 (60 % dark grey); over om-emu's black picture it shows as 29, 29, 29. | stock; camera-tested on the camera's Contrast page (owner's photos, 2026-12-13) |
| The curve and wheel pages have **no band**. | | stock |
| Above the band the live picture shows through, apart from the title text. | | stock |

### A5. Slider pages (Contrast, Sharpness, Saturation, Shading Effect)

| Fact | Numbers | Status |
|---|---|---|
| **One slider per page**, in the middle of the band. | | stock |
| The line: black, 4 rows, no step marks. | x 140..759 (620 px), y 553..556, colour 1, 1, 1. | stock |
| The knob: a lime disc with a 2 px black edge; it sits on the value. | Lime 212, 255, 0; 36 px across (40 with its edge), centre y 555.5; at 0 its centre is x 449.5. | stock |
| A small white dot over the line marks the default (the profile's own value). | White 6 x 6 at y 525..530, 2 px black edge; centred over the default. | stock |
| A white "−" at the left end and "+" at the right end. | − x 56..93 (38 x 4); + x 806..843, y 536..573 (38 x 38). | stock |
| Shading Effect puts small pictures at the ends (a dark and a light vignette) with a small − / + above them. | | stock |
| **Lower values on the left.** | | stock |

### A6. Choice pages (Gradation, Film Grain Effect, Monochrome Color, the profile row, Add Effects)

| Fact | Numbers | Status |
|---|---|---|
| **One row of choices per page**, across the band. | | stock |
| Each choice has a **cell 112 px wide**; the row of cells is **centred on the middle of the screen**. Up to 7 cells show; a white ">" at the right (x 862..883) says there are more. | 4 choices: cells from x 224; 5 choices: from x 168; 7: from x 56. | stock |
| **The chosen cell is filled olive, the whole height of the band** (90 rows), 116 px wide (it overlaps its neighbours by 2 px each side). | Olive 110, 133, 1 (palette entry 109 on our pages). | stock |
| When the page first opens, the chosen cell has a 2 px lime frame and a darker olive (88, 107, 0); after the first move it is plain olive. | | stock (seen on the profile row and the Natural strip; what the frame means: analysis) |
| A choice is a word (32 rows tall, centred in its cell), a two-line word ("COLOR / 1"), or a small picture with a word under it (Film Grain Effect: Off / Low / Med / High). | | stock |

### A7. Pictures with labels (colour wheel, Highlight & Shadow curve)

| Fact | Numbers | Status |
|---|---|---|
| The picture sits at the **right**; its labels sit next to it, each with its dial sign before it ("⌒ Color", "⌣ Vivid ±0"), or above it ("Sh ±0  Mid ±0  Hi ±0", dial signs over Sh and Hi). | H&S graph x 544..843, y 150..449 (300 x 300), grid lines grey; labels y 113..136. | stock |
| The chosen part's label is white; the others grey (Mid ±0 grey while Sh / Hi are chosen). | | stock |

### A8. INFO hints

| Fact | Numbers | Status |
|---|---|---|
| A hint is **a word, then a white INFO key**, inside a thin grey box. | Box x 360..539, y 528..577 (180 x 50), 2 px rule colour 114, filled with the band's grey. Key 60 x 36 (y 535..570); word 30 rows tall. | stock |
| The hint is **centred on the middle of the screen, at the bottom** ("Mid [INFO]", "Color All [INFO]"). | The group "Mid [INFO]" x 392..507; "Color All [INFO]" x 366..532: both centred on x 449.5. Layout rect 0x6146693c (viewfinder 310, rear 360; y 528; 180 x 50). | stock |

### A9. The left column

| Fact | Numbers | Status |
|---|---|---|
| A see-through column down the left, **110 px wide** (x 0..109), darker at the top and lighter at the bottom. | | stock |
| **Five cells per page**, 74 rows each, from y 78; a "∨" under the fifth (y 469..490) and a "∧" above the first on later pages. | Cells y 78, 152, 226, 300, 374. | stock |
| Three kinds of cell: **a value row** = a small picture and its value ("◐ ±0", "Ⓢ ±0", the vignette "±0"); **a choice row** = a short name over the value, two lines ("COLOR / 1", "Color / Vivid", "Color / Level"); **a page row** = a small picture of the page (the curve box). | Value row: icon about 34 px, value 24 rows tall to its right. | stock |
| The row with the cursor: a 2 px lime frame round a dark olive cell (88, 107, 0). On the profile row while its strip is open: plain olive (110, 133, 1). | | stock |

### A10. Viewfinder

| Fact | Numbers | Status |
|---|---|---|
| The viewfinder's GUI is **800 x 600**, shown at 1024 x 768 (1.28 x) at Style 3. | | stock |
| Everything centred is centred on the viewfinder's own middle (x 399.5): the title boxes move 50 px left (slider titles 195..604, choice titles 120..679). The left column stays at x 0. The band still crosses the whole screen. | Layout rects come in pairs: (viewfinder x, y, w, h, rear x, y, w, h). | stock |
| A 900 px wide picture is clipped to 800 in the viewfinder. | | emulator only |

### A11. Menus (MENU)

| Fact | Numbers | Status |
|---|---|---|
| Tab icons along the top (y 0..44); the page title under them, left ("1.Card/Folder/File", x 10, y 60). | | stock |
| Rows 64 px apart from y 141; the name left at x 34, the value right-aligned to x 875; a thin line between rows. | Chosen row: the tab's colour, 63 rows (magenta 152, 63, 91 on the wrench tab). | stock |
| Pop-ups: the title centred in orange at the top, the choices centred, "↺ MENU" at the bottom left and "OK" at the bottom right. | | stock |

---

## B. Rules for our pages

Each rule follows the camera (part A). Where a rule says "as the camera", match its numbers exactly.

### B1. Text

1. **Words at title size are the camera's text** (DrawText, font 1, colour 13, edge 7 over live view; no edge in
   menus). Never draw large words into our pictures. (A2; camera-tested in camera-titles-1 to -4.)
2. **Smaller words are pictures**, as the camera's own small words: white, a 2 px dark edge, the camera's heights
   (32 rows for strip words, 24 for "±0" values and labels). (A2.)
3. **Short words, the camera's words.** One or two words for a title, as "Contrast", "Film Grain Effect",
   "WB Compensation" (the camera's own term). A note says three words at most ("not shown live").

### B2. Titles

4. **On the title line, centred on the screen's middle**, in the camera's box: 245..654 for a slider page,
   170..729 for a choice page. (A3.)
5. **A slider page shows its value right of the title** (x 666..698, a picture); **a choice page shows none.** (A3.)
6. **The dial sign goes at the right end of the title line** (x 844..885). (A3.)
7. **A page that is a picture (a curve, a wheel) needs no title**, as the camera's own wheel and curve pages. (A3.)
   See C1.

### B3. Bands, sliders and choices

8. **Slider and choice pages get the full-width see-through band**, y 510..599, palette 62 entry 52. (A4.)
9. **Sliders as the camera's**: black 4-row line x 140..759, lime knob 36 px with a 2 px black edge, the default
   marked by the white dot, − and + at the ends, lower values on the left. (A5.)
10. **Choices as the camera's**: 112 px cells centred on the screen's middle, the chosen cell olive the band's full
    height. (A6.)
11. **One slider or one row of choices per page**, as every stock page. (A5, A6.) See C2.
12. **Dials:** the rear dial changes the page's value, as on the camera's pages; a second value, where the owner
    has chosen to have one (C2), takes the front dial.

### B4. Pictures and hints

13. **A picture page as the camera's curve page**: the picture at the right, its labels beside or above it with
    their dial signs, the chosen label white and the others grey. (A7.)
14. **INFO hints as the camera's**: the word and the white INFO key in the 180 x 50 grey box, centred at the
    bottom (x 360..539, y 528..577). (A8.) See C1.
15. One hint style for all our pages (camera-tested in v0.41-a5 / -a6: "the text and icon need to all be the same").

### B5. The left column

16. **Use the camera's three cell kinds**: value row (icon + "±0"), choice row (short name over value), page row
    (a small picture of the page). (A9.)
17. Our cell pictures keep the camera's sizes: 46 x 46 for a value row's icon, 100 x 76 for a choice cell, 82 x 62
    for a wide cell (`firmware/mkicons.py`).
18. **The '*' marks a change**: a row gets it only when it differs from its profile's or film's default, a change on
    one row never stars another, and the profile's name gets one when any row does (camera-tested 2026-11-14,
    [stars](../research/notes/2026-11-14-picture-mode-display-stars-and-saving.md)). A row with two values is
    starred when either differs (emulator only, PR #152).

### B6. Viewfinder

19. **Every layout rect has its viewfinder copy**; centre on x 399.5 there (50 px left of the rear's 449.5). Keep
    what matters inside 800 px. (A10.)

### B7. Menus

20. **Our menu rows look like the camera's rows**: name left at x 34, value right to x 875, the camera's row
    height; use the camera's own menu tables where we can, so the camera draws the rows itself. (A11.)

### B8. Space

21. A page picture's stream must fit `HB_BUF`, 16,384 B (`firmware/build.py` asserts it). Code space is nearly full
    (`.ext11` 65,280 of 65,536 B, `.ext13` full, the GUIDES.BIN block 16,448 B). So: large words as camera text (no
    picture bytes), small words as small pictures, one stored picture tinted at run time rather than copies (PR #152:
    the curve graph, about 36 KB saved), only the moving parts (knob, spokes, dots) drawn live.

---

## C. Where our pages differ from the camera's today (the owner's calls)

Our pages as of PR #152 and the #159 fixes on `feature/row-pages-band` (camera-titles-6 / -7). Each difference was
either asked for by the owner or came with PR #152. The rules in part B follow the camera; which way each of these
goes is the owner's choice.

| # | What | The camera | Ours now | Asked for by |
|---|---|---|---|---|
| C1 | Curves and Color Mix: title and INFO key | No title on a picture page. The INFO hint centred at the bottom, in a 180 x 50 box. | A title ("Curves", "Color Mix") at the left, and the INFO key moved left under it (camera-titles-6); the title centred over the key (camera-titles-7, waiting). Moving the key's layout box also moves the camera's own Highlight & Shadow hint. | The owner (camera-titles-5 / -6) |
| C2 | Two values on one page | One slider or one row of choices per page. | Halation (Strength, Radius), Film Grain (Strength, Size), Corrections (Vignette, Noise Filter): two rows of 45 in one band, the rear dial the top row, the front dial the second. | PR #152 (owner merged it) |
| C3 | Choice words on Corrections | 112 px cells centred on the screen; the chosen cell the band's full height. | The words spread from the − place to the + place; the chosen word's box one row high (43 rows). | The owner (camera-titles-3: "closer to the edge ... as the other sliders") |
| C4 | Dial signs | One, at the right end of the title line. | One per row, at the left of the row, with the row's name and value. | PR #152 |
| C5 | Values on two-row pages | The value right of the title, a picture. | Each row's name and value as camera text at the left of its row. | PR #152 |
| C6 | Notes | The camera has no notes on its pages. | "not shown live", small, right of the title on Halation, Film Grain, Glow / Clarity. | PR #152, then the owner (camera-titles-3 / -4) |
| C7 | H/S/L and Split Tone bars | (Our own pages: the camera's wheel page is a disc, not bars.) | "H/S/L [INFO]", "Split Tone [INFO]" at the left over the bars. | PR #152 |

Not differences: Glow / Clarity is now a single Contrast-style slider with its value right of the title
(camera-titles-5, as A5), and the titles on our slider pages are centred, as the camera's.

---

## D. Matching the camera on the camera

What it takes to make our pages look like part A on a real OM-3. Learned on the owner's camera, 2026-12-13 (PR #152
SD tests 1-6, row-band-1, camera-titles-1 to -7; notes `2026-12-13-row-pages-band-and-camera-text.md` and
`2026-12-13-row-page-titles-in-camera-font.md` on `feature/row-pages-band`).

| Do this | Why | Status |
|---|---|---|
| **Paint the band yourself.** | The camera draws the band (its frame picture 10957) under its own pages but not under ours, on the wheel screen we reuse. om-emu draws it under ours too, which hides the problem. | camera-tested (row-band-1: "the band works") |
| **Set the font around DrawText**: GcSetFontById 0x610f459d with id 1, draw mode 2 (0x610f4647), then put the old font back (0x610f50d1), as the camera's own text object does. | Without it the camera draws with whatever font is current: titles came out bolder and bigger. om-emu always has font 1 current. | camera-tested (camera-titles-3 → -4) |
| **Lift the clip for text above the page object**, then put it back. | The camera clips DrawText at the page object's box (the title tops were cut); om-emu does not clip there. | camera-tested (camera-titles-2 → -3) |
| **Small-word pictures get stems 1 px heavier** than DejaVu Sans Condensed gives. | Next to the camera's letters ours looked thin. | camera-tested (row-band-1) |
| **Keep rows apart by their real height.** Two 45-row rows; text centred on its row; a row with a descender (the g in "Vignette") on top. | Rows 36 rows apart overlapped on the camera though they looked clear in om-emu. | camera-tested problem (camera-titles-5, -6); the fix waiting (camera-titles-7) |
| **Never move a camera layout rect without checking every screen that uses it.** | WB Compensation's title rect (0x61398932) is also Channel Swap's and the film list's: moving it moved all three. Moving the curve hint's rect moves the camera's own Highlight & Shadow hint. | camera-tested (camera-titles-6) |
| **Test the first view after opening Picture Mode**, not only after going back to a page. | The camera copies a page's objects from their template each time Picture Mode opens; a change made at a later draw shows only from the second view. | camera-tested (PR #152 SD tests 4-6) |
| **Do not rely on picture-lookup hooks seen only in om-emu.** | Our hook at the guide frame's lookup ran in om-emu and never on the camera ("guide frame lookups 0"). | camera-tested (PR #152 SD test 2) |
| Check the viewfinder too. | Layout rects have two copies; 900 px pictures are clipped to 800. | analysis |

### The emulator draws these differently

| om-emu | The camera |
|---|---|
| Draws the band under our row pages | Does not |
| Draws text outside the clip box | Clips it |
| Always has font 1 current | May have another font current |
| Our picture letters look fine | They look thin beside the camera's |
| Calls our hook at the guide frame's lookup | Never calls it there |
| Does not draw the camera's colour wheel | Draws it |
| Rows 36 px apart look clear | They overlap |

---

## Checklist for a new page

1. Which stock page is it like (slider, choice, picture, menu row)? Copy that page's layout from part A.
2. Title: camera text, centred in the camera's box on the title line; value right of it on a slider page; dial sign
   at the right end. A picture page: no title.
3. The full-width band (painted by the page) for sliders and choices; sliders and choice cells as the camera's.
4. One value per page unless the owner has chosen otherwise (part C).
5. Small words as pictures in the camera's heights; short words, the camera's terms.
6. INFO hint in the camera's box, centred at the bottom.
7. Left-column cell in one of the camera's three kinds; the '*' only for the row's own change.
8. Both copies of every layout rect; nothing important past 800 px in the viewfinder.
9. No camera layout rect moved without checking every screen that uses it.
10. The page stream under 16,384 B.
11. Anything that differs from the camera's pages: ask the owner, and add it to part C.
12. **Check on the camera, not only in om-emu**: the band, clipping, the font, letter weight, spacing, the first view
    after opening Picture Mode, the viewfinder (part D).
13. A test in `tools/test/emu_test.py` for each place the page draws (ink / no ink in a box), as the #159 tests do.

---

## How this was measured

- Stock firmware 1.1 (the decoded main section of `OLY_E_147_1100_0000_0000.BIN`, no patches) in om-emu, with
  `research/showcase/shoot.sh` and `tools/emulator/session_ed1.mjs` on a blank card. Pages: Picture Mode on COLOR 1
  (every row), the creative dial's MONO, standard (Natural), ART and Color Creator positions (`cdial:0/2/3/4`, om-emu
  cafd92d), the super control panel, MENU pages and a pop-up, and the COLOR 1 rows in the viewfinder (`DEVICE=evf`).
- Text: om-emu's draw log (`draw:400` after each page), which records each DrawText call with its string, colour,
  edge, alignment and box.
- Everything else: pixels of the screenshots (colours, runs, bounding boxes of white, lime and olive areas).
- The screenshots themselves stay out of the repo (they show the camera's graphics); the numbers and the schematic
  are ours.
