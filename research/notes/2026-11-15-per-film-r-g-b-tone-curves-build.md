---
date: 2026-11-15
status: emulator
areas: [films, tone-colour]
seq: 78
---

## Per-film R / G / B tone curves: build (2026-11-15; feature/rgb-curves, emulator only)
Owner: build mockup B (curves edited on the camera); no LookLab, no LOOKS.BIN / photo-code change until the camera build
is finished. Branch `feature/rgb-curves` from v0.29.5. Code `firmware/src/rgbcurves.inc` (comments are the spec),
pictures `firmware/rgbpics.py`, exact model `research/rgbcurves/model.py`.
- **Engine (emulator, bit-exact):** 3 x 6 points (input 0 / 10 / 25 / 50 / 75 / 100 % of the tables' 12-bit output),
  offsets -7..+7 of 48 (1.2 %); D(t) monotone-preserving cubic (Hermite, harmonic-mean tangents), added in `st_run`'s
  pass with split toning's delta, then its clamp and running max; per channel only when it has a point set. om-emu
  ncall of st_run on a fake COLOR job: curves only, curves + split toning (red Shadows / cyan Highlights / Balance +2)
  match the model on all 960 entries; split toning alone is byte-identical to v0.29.5; registers, MDR and sp kept.
  Live view: same gates as split toning (key 11 / 12, `ST_STILL 0`). ~50k instructions a pass per two curved channels.
- **Storage (emulator):** record 'OM3R' at M + 0x3B100 (docs/FORMATS.md), RAM image `cv_ram` (26-byte slots: 18 curve
  values, then 8 bytes kept for a future per-film colour matrix, owner via the research lab 2026-11-15; in M packed two
  values to a byte, 17-byte slots, 3,348 B, version 2, so it fits before +0x3C000: unpacked it would be 5,112 B). The curves follow the
  slot: `cv_rec` at `pf_put1` / `ss_slot` (an EDITS record -> its saved curves, anything else -> flat), `cv_cap` after
  fl_sw's `pf_capto`, `cv_sput` / `cv_sget` / `cv_sed` in ss_put / ss_get / ss_ed, `cv_zk` in e_rst. Written with the
  films block (`ub_wr`, its new generation) and with the sets (`ss_wr`), in their locked sections. Read at the first
  half-press (`ub_pfl`; nothing at start-up), only with the block it was written with. om-emu: film switch keeps each
  film's curves; power-off / on keeps them (flat until the first half-press); after v0.29.5 saved the block they read
  flat; a custom mode change carries them as it carries the slot's other rows.
- **Page (emulator):** row RG_IT 5378 under H&S = the H&S row in the column's switches, except: update case `cv_case`
  (marks the page on; `cv_hs` for H&S, `cv_pu` / `cv_gx` off), left cell `lc_rg` ("RGB"), the row's "changed?" `cv_star`
  (its '*' and the Reset guide from the curves). While on: the page's own reads of 976 + 3k (Hi) / 977 (Mid) / 978 (Sh)
  are ours by return address (`cv_get` / `cv_dflt`: Sh = the selected point's offset, Hi = the point 1..6, Mid 0;
  2191 reads 886), writes of them and of 2191 keep the camera's values (`cv_sv`: the manager gets them back, which
  redraws the page). Events (`cv_ev`): front dial 0x9031 = point, rear 0x9032 = offset, INFO 0x9014 = next colour, then
  passed on as they came; the camera only gives INFO and the held-OK reset to the row's panel for items 5397 / 5398
  (0x611c29c2 / 0x611c296f), so two hooks add RG_IT (`cv_inf`, `cv_rsi`); the reset's first write makes the curves flat
  (`cv_rst`). Dead ends: passing a fake dial event (the camera reads the dial driver, ignored until a real turn) and
  consuming the event (page stale, then Picture Mode closed). Pictures (`cv_ic`): halves 4147..4176 clear, middle
  curves 4177..4206 our 300 x 300 type-11 picture drawn at run time (`cv_draw`, into a 36 KB work area after the
  built-in files: loader end word 0x60fa3000 -> 0x60fac000, GX4-proven space, checked FF in the image), labels
  4208 -> R / G / B, 4207 -> "Pt", 4331 clear, guides 16247 / 16248 -> "Color [INFO]". The film's '*' counts curves
  (`fl_live`, `fl_fch`).
- **Palettes (om-emu):** the curve layer (palette 0x614a5fe0, read when Picture Mode opens) is a 32-entry OSD plane
  (indices >= 32 not drawn) with orange / green / white / greys only; entries 27..31 fill whole screens (a test
  build with them magenta turned almost every screen magenta), so no palette change: red = orange 4 / 6, blue = white
  14 / grey 15. The header labels use another palette (red 122, green 40, blue 105), the left column a third (105 shows
  yellow-green there; 125 is blue).
- **Regression (om-emu, pixel-identical to v0.29.5):** the H&S row (dials, INFO, held-OK reset), the HSL wheel (INFO
  pages, an edit, held-OK reset), the Blacks / Whites and WB grid rows and the WB fine-tune screen.
- **Test build 1 (1b):** VERSION "v0.30-dev (RGB curves, test 1b)", E1479999.BIN 819ce467…64a6 (rebuilds byte for
  byte; replaces 00edb50f…, never flashed, which had 18-byte slots and a version-1 record). ext11 54,224 / 65,536,
  ext12 260,112 / 262,144. Package (private) `test-builds/2026-11-15-rgb-curves-1`. om-emu on 1b: engine bit-exact,
  storage (film switch, power cycle, the packed record read back), the page and the v0.29.5 pixel comparison as above.
  Open for the owner: dial directions, step size, the page's colours.
- **Test 1b camera (owner, 2026-11-15): "This is looking good"**; no freeze, debug log normal (cad). Notes: (1) "the B
  in RGB isn't blue and the line isn't blue either"; (2) "it is cumbersome to use in a way ... there isn't clear guide
  to using those dials".
- **Test 2 (emulator only):** (1) om-emu stripe tests: in the row's cell, entries 105 and 125 do not show blue (125 is a
  dark grey there, as the owner saw); 53 shows blue in the cell and the header -> the "B" is 53. The curve layer: each
  of its fillers 27..31 made magenta alone in v0.29.5 over 29 screens: 31 is the whole-screen fill, 27..30 changed
  nothing -> build.py makes 29 / 30 (and 157 / 158) blue in the palette at 0x614a5fe0 only, for the blue curve (bright /
  dim). (2) A legend in the curve picture, top left: "Front dial: point" / "Rear dial: up / down" (rgbpics.legend, 2 bits
  a pixel, 176 x 40, in the image at the work area's +0x8000, loaded with section 6; cv_draw draws it after the
  points). om-emu: 17 screens (shooting screen info views, quick panel, menus, playback) and the camera's own rows
  pixel-identical to v0.29.5; engine bit-exact; storage as 1b.
- **Test 2 camera (owner, 2026-11-15): "This is lookign good again"**; no problems, debug log normal (cad). Notes: (1) "I
  don't think we need the text on the grid"; (2) "the curves are kinda shallow. and they be a little more dynamic?"
- **Test 3 (emulator only):** the legend removed (bitmap, its blit and its build step); step 48 -> 96 (2.3 % of full
  scale a step, +7 = 672 / 4095 = 16 %, about 42 of 255 levels; model.py STEP 96, om-emu ncall bit-exact incl. the
  -7 / +7 zig-zag); cv_draw keeps each drawn curve rising as st_run does (a lift at black now shows flat until the
  curve rises again, as in the photo; the points stay where they are set). Blue (palette 29 / 30, "B" 53) as test 2.
  om-emu: the 17 screens and the camera's own rows pixel-identical to v0.29.5; storage as before.
- **Test 3 camera (owner, 2026-11-15): froze and rebooted.** "The changes made the camera freeze and reboot. so lets go
  back to the other version. it worked well and I think the changes would be too much anyways." Test 2 (34ba622e) is
  back on the camera and is the line; test 3's package renamed `WITHDRAWN-2026-11-15-rgb-curves-3`. Which step the
  owner was on is not known; the card's CADLOG.TXT only has the power-on after the reboot (3 events; the rest of the
  file is an older log's text, the camera's fopen does not truncate).
- **Why (code + om-emu only; not proven on the camera):** test 3's own changes give no path to a freeze:
  - step 48 -> 96: the maths stays in range (largest products ~3.6e8 in cv_prm, no divide by zero: a + b is never 0
    for same-sign non-zero slopes), and om-emu ncall is bit-exact with the model at -7 / +7 zig-zags; the tables stay
    0..4095 and rising. The shapes it makes (black raised to 672, white lowered to 3423, flat stretches) are inside
    what the camera's own curves already have: of the 70 curve objects in the row table 0x606d3d3c, art-filter curves
    start at up to 1347, end at down to 2866, with up to 233 flat steps.
  - the running max in cv_draw and the legend's removal: our page picture only, bounded loops.
  - CW_END 0x8000 -> 0x9000: the picture never gets there (om-emu, all three curves zig-zag -7 / +7: 10,660 B in test
    3, 13,140 B in test 2, of 28 KB).
  - **A risk shared by 1b, 2 and 3:** `cv_put` packs and checksums the curves record inside ub_wr's / ss_wr's locked
    section, and LOCK (0x60075f73 with d0 = 0) sets the PSW interrupt mask to 0: om-emu counts **212,851 instructions
    with interrupts off** at each films-block save (a change, then a half-press or leaving Picture Mode) and each
    custom-mode record save, against 5,870 for one ub_cpy of the 3,912-B block there in v0.29.5 (two of them, and the
    11,896-B OM3S copies, ~18k each). A time-critical interrupt missed in that window could freeze the camera; it would
    be rare and timing-dependent, which fits test 2 passing twice and test 3 failing once. Test 2 can reach it the same
    way (it does not depend on +-7 or on the doubled values).
  - Fix, if the owner wants one: pack and checksum into a buffer before LOCK and copy only inside it (~1.7k
    instructions), as ub_wr does with ub_stg. Not built (owner: test 2 is the line).
- **Test 2b (owner: "Build the fix"; emulator only):** test 2's code (restored, e2b5961: rebuilds 34ba622e) plus the save
  fix only. `cv_hdr` (before LOCK, interrupts on) packs the record, its header and CRC into a buffer of its own in the
  work area (CW_SU 0x6000 for ub_wr, CW_SS 0x7000 for ss_wr, as ub_stg / ss_ram are the blocks' own; the page's
  picture keeps 0x1000..0x6000, 20 KB, the largest seen ~13 KB); `cv_put` (inside LOCK) only copies it to M's two
  aliases. om-emu: with interrupts off 10,062 instructions (test 2: 213,131; v0.29.5's own two block copies there:
  11,740); cv_hdr 208,100 with interrupts on. The record after the same edits is byte-identical to test 2's; it reloads
  after a power cycle; ss_wr's path (ncall) writes a valid record (CRC, both aliases). 14 screens incl. the RGB page
  (edits in R / G / B, a reset) pixel-identical to test 2. No loader-word change; ext12 260,176 / 262,144.
- **Test 2b camera (owner, 2026-11-15): "Looking good!"** No freeze or reboot (debug log: 37 shutter events, saves
  fine). Camera-tested: the RGB page as test 2, with the curves record packed before the locked save.
- **Test 4 (cad for the owner, 2026-11-15; emulator only), built on 2b (its save and step 48 kept).** Owner: "we dont
  need the text on the grid anymore"; 5 even points 0 / 25 / 50 / 75 / 100 % (front dial 1..5).
  - The dials' legend removed (its bitmap at 0x60fab000, the blit, build.py's step), as test 3 did.
  - Engine: 4 even segments (cv_h 4 x 1024, cv_inv 4 x 16384; cv_d i = t >> 10, at most 3); cv_prm takes a curve's
    values 0, 2, 3, 4, 5 as the 5 points (same block offsets). The record and slots keep their layout (6 values a
    curve, OM3R v2, 3,348 B): value 1, tests 1..2b's 10 % point, is unused; cv_load clears it in every slot after
    reading the record, so curves set with 2b keep points 1, 3, 4, 5, 6 as the new 1..5 and lose the 10 % one.
    model.py updated (X, PTS); om-emu ncall bit-exact with it on 4 cases (incl. a value 1 alone: no change) and with
    split toning; split toning alone still identical to v0.29.5.
  - Page: front dial clamps to points 0..4; rear dial, Sh value and drawing map point -> value (0, 2, 3, 4, 5); points
    drawn at columns 0 / 75 / 150 / 224 / 299 (ncall of cv_ev: every step lands on the right value, never value 1).
  - Storage (om-emu): a 2b record with value 1 set in R / G / B -> test 4 at the first half-press has the other values,
    value 1 zero, nothing before; test 4 saves and reloads after a power cycle; 2b reads test 4's record.
  - Interrupts off per save 10,062 instructions (as 2b). 14 screens vs 2b: identical except the RGB page's curve
    picture (no legend, 5 points).
- **Test 4 camera (owner, 2026-11-15): "This looks good!"** No freeze (debug log: 51 shutter events, the films block
  written 8 times, saves fine). Camera-tested: no text on the grid, 5 even points. Owner's note for the next round:
  "it doesnt update the live view dynamially. I have to make adjustments, half press and then those adjustments show
  up" (the live view takes the curves only at the next set-up of the picture; test 5 looks at that).

### RGB curves: live view refresh while turning the dial (2026-11-15; analysis + om-emu, nothing built)
- Owner (test 4): the live view takes a curve change only after a half-press. Asked (cad): how do our other rows get
  the live view to refresh, and is there a camera-tested way to reuse.
- **Our rows all use one path, and it has no refresh step:** sliders (ed_set / s_dirty), split toning (tn_set ->
  s_dirty) and the RGB row (cv_sv) store our value, then hand the camera's setting manager (0x60bb528f) the camera's
  own, unchanged value (sget), so the page redraws. Nothing else is sent after a change.
- om-emu (WATCH on the manager, its writer tail 0x60aea1de and the change notifier 0x60063519, which the setting
  writer reaches only on a real change): the camera's own tone-curve row, rear dial -> value changes -> 0x60063519 and
  a tone-specific chain (0x603f03f0, 0x603f1a7c, 0x603f32a8, 0x60404f35, 0x60405752, 0x60b86e44, 0x60bb4a28) run. Our
  RGB row, same dial -> the manager runs with the unchanged value, none of those. The editor's "poke" (k_cur +
  SetValue 2197 + k with its own value, after a wheel page change / reset; sd2's sdl_poke did the same after the load)
  -> manager and 0x60aea1de run, 0x60063519 does not (only the writes that really change 2199 reach it). The manager
  sends the "picture mode" message (0x6041b019 with 111) for ids 111, 897..901 and 988 whatever the value; nothing of
  ours sends it.
- om-emu cannot show live view itself (no live view jobs: no hits at the builder 0x60518615 or st_run while idle,
  nor at the half-press). sd2 (camera-tested 2026-11-09: live view followed the film after the automatic load) is the
  only camera result for the poke; with the emulator showing no change notice from it, why it worked is not known.
- So: no camera-tested way to refresh live view on a change of ours exists; split toning and the sliders most likely
  show in live view only after the next half-press too (not checked on the camera). Every way to do it per dial step is
  new (a real change of a camera setting and back, re-writing the picture mode / film setting so the manager sends its
  picture-mode message, or calling the camera's set-up ourselves, as video-sharp v1 did). Waiting for the owner (cad).
- **Owner's decision (2026-11-15, via cad): "Keep the half-press".** No test 5 and no live-refresh experiment. Test 4
  (E1479999.BIN eab68387…, a5df321) is the line: the live view shows curve changes at the next half-press, as with our
  other rows.

### Colour mix per film: engine and probe m1 (2026-11-15; emulator only)
- Owner (via cad): "lets work on the color mix now"; camera firmware only, on test 4. Research Lab's first look:
  branch experiment/screen-info d21cff8, "Colour matrix per film ("colour mixing"): first look".
- **om-emu, stock (ncall of 0x605147a2 on a synthetic request, base matrix rows summing to 256):** COLOR (key 11)
  takes the default branch: with R+1587 and R+1923 0 no matrix is multiplied (the output is the base, rows scaled to
  128); R+1923 1..3 multiplies the identity (same output); R+1587 1 / 2 multiplies 0x606ad348 (the mild change). Key
  2000 and 12 as 11. The real values of R+1587 / R+1923 in a camera job are not known (om-emu runs no jobs); the hook
  does not depend on them. **0x60514290(a0 out, a1 A, d0 B) = A x B** (a row swap in A swaps B's rows), so A acts
  after B on a colour: our matrix goes in as A, the camera's so far as B.
- **Two callers** of 0x605147a2: 0x605196f6 in the development function 0x605196b4 (the one whose stage list holds the
  tone hook / st_run: photos and live view, camera-tested for split toning) and 0x6051a6fb (another job type, its own
  record layout: key from (a0)+8.., filter +918, base +896; not identified). Ours acts only for the first.
- **Hook `.hook_mx`** at 0x6051485a (stock `cd95fcf014` = call 0x605144ef,[d2,d3,a2,a3],20, the row scaling; build.py
  checks it) -> `jmp mx_go` (ext12, 0x60f99014). mx_go, in the matrix function's frame: films read (cv_ok), return
  address 0x605196fb, key 11 or 12 with R+1731 0 (as split toning), the effective COLOR k (getter 63153, as st_run),
  COLOR k's six values (slot + 18; the m1 probe uses mx_pr for COLOR 3) not all 0 -> our 3 x 3 (diagonal = 256 - the
  row's two values x 4) x the matrix so far by 0x60514290 into the function's free work matrix (F + 8, or F + 28
  when the matrix so far is at F + 8); then the stock row scaling and back to 0x6051485f with d2 / d3 as they came.
  ~540 instructions more per COLOR job.
- **Probe m1 (MX_PROBE 1, MX_PK 2):** COLOR 3 gets R' = 1.6 R - 0.6 G, G' = 1.6 G - 0.6 B, B' = 1.6 B - 0.6 R (values
  -38, 0, 0, -38, -38, 0; rows 1.0 so greys stay grey; noise gain ~1.7, the strongest kind of mix): very strong
  colours, yellows toward lime, cyans toward blue, magentas toward red. Nothing stored; the other COLORs as test 4.
- om-emu (the real call site 0x605196f6 run natively after the first half-press, session COLOR 3): key 11 and key 12
  with no filter -> exactly the camera's own multiply then row scaling of probe x base (also with R+1587 1); key
  2000, key 12 with a filter, the other caller, and everything before the first half-press -> identical to test 4.
  A build with MX_PROBE 0: values poked into COLOR 3's slot -> the same as the probe; into COLOR 1's (not in use) or
  none -> stock. 14 screens identical to test 4; save interrupts-off 10,062 (as 2b). ext12 260,448 / 262,144.
- Not known (camera): live view (expected, as split toning in the same function), the look at ISO 6400 (colour noise),
  video (the hook covers what split toning covers).
- **m1 camera (owner, 2026-11-15): works.** Live view: "yes, color 3s live view shows the strong colors" (so live
  view jobs go through the hooked caller, as for split toning). Photos at ISO 6400 under warm light, COLOR 1 vs COLOR 3
  (owner's PB152712 / PB152713, not kept): the mix shows clearly (wood toward yellow-lime, a screen deep blue); the
  warm room cast was pushed too (a silver laptop a bit yellow-green: the mix acts after white balance, so a cast left
  in the picture is mixed like any colour). Dark crop: COLOR 3's chroma spread ~1.7x COLOR 1's (R/B ~8.7 -> ~15),
  blotchy orange / green patches, as predicted for this strongest kind of mix. No freeze (39 events, saves fine).
  Video not tested (owner): list it again next time. Camera-tested: the hook, its gates, live view.

### Colour mix: the Mix row, mix test 1 (2026-11-15; emulator only)
- Owner's page choice (after mockups A / B "very confusing", D by name, an explainer of C): **C, the circle**: hue and
  strength of red, green and blue, as the camera's Color Creator (front dial hue, rear dial strength; INFO the colour).
  Owner's question on HSL (answered, analysis from the code): the mix runs before the gamma stage, HSL (the COLOR
  stage) after it, so HSL acts on the mixed colours; its values do not change.
- **Engine (mx_go):** the six stored values are now h, s per colour (slot + 18: h R, s R, h G, s G, h B, s B; m1's
  off-diagonal reading and the probe are gone). Column j: M[next][j] = 8 (h - s), M[prev][j] = 8 (-h - s), diagonals
  256 - the row's others (research/sl-steps/color_mix.py). Hue + = toward the next colour (red -> yellow, green -> cyan,
  blue -> purple), strength + = stronger. om-emu: the real call site with four settings = exactly the camera's
  multiply + row scaling of model.py's matrix; no mix / before the first half-press / key 2000 / a filter / the other
  caller = stock.
- **Page:** row MX_IT 5377 under RGB (pm_list; it_tab 29; the 9 column switches as RG_IT: mx_case, lc_mx, mx_star,
  else the H&S cases). The RGB page's code with cv_on = 2: cv_val -> mx_val (Hi = hue, Sh = strength), cv_ev -> mx_ev
  (front + hue, rear - strength, -7..+7, as the RGB page's offset), cv_ic labels "Sat" / "Hue" in the chosen colour,
  cv_dflt's Reset guide from the mix, resets through cv_zx (the Mix page clears only the mix, the RGB page only the
  curves; the wheel's whole-profile reset e_rst both), cv_kset / cv_jset count the mix as a change of the film ('*').
  The picture (cv_draw -> mx_pre / mx_line): a ring (r 90), its centre, marks where the colours start, spokes, the
  dots at angle start + 5 deg x hue, radius 90 + 4 x strength; the chosen one r 13 in its bright colour on a white
  r 16, the others r 8 dim. INFO's colour is shared with the RGB page.
- Found in om-emu before packaging: the page's row routine was first named mx_row, the camera's row scaling's name
  in editor.ld, and the label won silently, so mx_go called the drawing code (output zeros). Renamed mx_line; build.py
  now asserts the four camera addresses mx_go uses.
- om-emu: the page (labels, dots, '*', Reset guide), dials (ncall of cv_ev: hue / strength step, stop at +-7, INFO
  cycles), hold OK on Mix (mix off, curves kept), on RGB (curves off, mix kept), on the wheel (both off); save + power
  cycle keeps the mix, read at the first half-press. 14 screens vs test 4: the same except the new row in the list
  (and the steps after it). Save interrupts-off 10,062. Pictures moved to ext11 (ext12 was nearly full): ext11
  64,992 / 65,536, ext12 256,160 / 262,144. The camera's grid cross stays behind the circle (its own picture).
- **Mix test 1 camera (owner, 2026-11-15): "ok it works well, but a some tweaks".** No freeze (48 events, 6 films-block
  writes fine). Tweaks: (1) "the words sat and hue get cut off"; (2) "the dial symbols don't line up with what is
  changing". One ISO 6400 photo with a mix and one video clip were taken (owner's PB152714 / PB152715.MOV, not kept);
  no comment on them yet. Camera-tested: the Mix row, its page, the mix in photos and live view.
- **Mix test 2 work (om-emu; not packaged yet):**
  - "Cut off": the camera shows a header label in a 38 px box: test 1's "Sat" / "Hue" were squeezed into 38 px with
    their dark edge cut at both sides; a 58 px picture is cut to the same 38 px box (om-emu screenshot). Now drawn
    smaller (rgbpics.small_label: cap 17, ink inside columns 2..35), whole. The Mix page's pictures moved to ext12 with
    its code (rgbpics2.inc).
  - Dials (om-emu, WATCH on cv_ev and the manager): the emulator's "main" dial posts 0x9032 (EVT_ST_CHANGE_MAIN_DIAL),
    "sub" 0x9031 (SUB); which physical dial each is, om-emu does not know. On the camera's own Highlight & Shadow page
    main changes Sh (the left value, writes 978 + 3k) and sub Hi (the right one, 976 + 3k), "+" on sub lowering Hi.
    Test 1's Mix page already paired them the same way (main -> strength on the left, sub -> hue on the right, same
    directions), so the slots are unchanged; a swap (tried) would break that. The RGB page pairs the same way too
    (sub -> point, right; main -> offset, left). What "doesn't line up" for the owner is asked (cad).
  - **Video (owner, mix test 1's clip: "the video clip carried over the mix changes"; owner's choice "Photos only"):**
    so video jobs go through the development function 0x605196b4 / the caller 0x605196f6 (camera result), which is
    also where split toning and the RGB curves run (its stage list). mx_photo (ss_photo's test without its write:
    the mode code 1..5 / 53..57, else the switch byte 0xa32d9d0d = 2) now gates mx_go and st_run's curves (cv_set ->
    no curved channel); split toning is left as released (it very likely reaches video as well, since v0.26: not
    checked on the camera; owner's call). om-emu (pset:1909:2 = photo, the default is movie): photo -> mix and curves
    as model.py; movie -> mix stock, curves none, split toning alone identical to v0.29.5, split + curves = split only.
  - **Dial highlight (owner: "the dial symbols wernt being highlighted when the values were being adjusted"):** om-emu,
    the camera's own H&S page: the active values are white with their dial symbols above (Sh / Hi; the dial pictures
    10915 bottom arc, 10914 top arc, 36 x 24), the inactive one grey without a symbol (Mid); INFO swaps to Mid (white,
    the full dial picture above it), Sh / Hi grey. Nothing else lights up after a dial step (screens 5 ms .. 1.2 s
    after: only the value and the row cell, which turns to its "editing" look, change). Our pages keep the Sh / Hi
    mode (2191 read 886), so both symbols stay above Sat / Hue, white, and the row cell changes as the camera's. The
    camera's lists hold the dial pictures with palette 7 and 0x4c (a second colour), so a lit state may exist, but
    om-emu shows none on the camera's own page: not reproducible here. Not changed; a photo of the camera's own page
    and of ours while turning a dial is asked (cad).
- **Mix test 2 (package, emulator only):** Sat / Hue whole (smaller), the mix and RGB curves in photos only; dial
  pairing and everything else as test 1. 14 screens vs test 1: the same except the smaller labels. Save 10,062.
  ext11 60,528 / 65,536, ext12 260,480 / 262,144.
- **Mix test 2 camera (owner, 2026-11-15):** "The words look good but this is what I'm talking about. The middle
  number has a dial over it but that middle number never gets adjusted" (owner's photo, not kept: green chosen, so
  INFO was pressed once; the header showed the full dial over the middle "±0", none over Sat / Hue, all values white).
- **Why (om-emu, WATCH on cv_sv):** the camera's H&S panel keeps its own Sh / Hi <-> Mid mode and flips it at every
  INFO, whatever happens to its 2191 write (our refused writes ask 887, 886, 887, ... in turn); it starts in Sh / Hi
  when the row opens. om-emu always draws our header in the Sh / Hi mode (5 ms .. 1.2 s after INFO, from the H&S
  row's Mid mode, entering from below), so the camera's Mid drawing after an odd number of INFO presses was not
  reproducible here; the panel's flip is the difference that matches the photo.
- **Mix test 3:** on our pages (RGB and Mix) cv_ev hands INFO to the panel twice (calls pm_ev, then the usual jmp):
  it flips there and back, ends in the Sh / Hi mode with the dials over our two values; our colour steps once (as
  two quick presses for the camera). om-emu: each INFO on Mix / RGB -> 2191 asks 887 then 886; the page redraws in
  the new colour; the camera's own H&S row still flips once (Mid mode as stock); 14 screens identical to test 2.
- **The middle "±0" stays** (grey, no dial, as the camera's own unused middle value in the Sh / Hi mode): it is the
  camera's slot, drawn with the same "±" / digit pictures as Sat / Hue (picture 1131 "±" etc.; om-emu), so it cannot
  be blanked by picture without blanking ours; its value must stay in -7..+7 (our picture rides on its object).
- **Mix test 2 camera, the rest (owner, 2026-11-15):** words in full: good ("The words look good"). Video: "yes the
  video looked normal": **photos only works on the camera** (no mix and no curves in video; mx_photo camera-tested).
  The dial over the unused middle number: fixed in mix test 3 (above), not camera-tested yet.
- **Mix test 3 camera (owner, 2026-11-15):** the header still showed the dial only over the middle value ("Sat" /
  "Hue" red: likely no INFO pressed): "Ok now the dial icon is only over the middle value. It needs to be over the
  left and right values (sat and hue) and the middle number and icon should be hidden." So on the camera our page
  is drawn in the panel's Mid look even without INFO, which om-emu never shows; the double INFO did not help.
  Mix test 4: our own header (cad's plan): the camera's header pictures blanked on our pages, ours drawn.
- **Mix test 4 (emulator only): our own header on both pages.**
  - Hidden while our page is on (cv_ic -> clear): the camera's header labels (4207 / 4208 / 4331), its numbers
    (glyphs 1111..1119 and 1121..1129 digits, 1120 "-", 1131 "+-", 1132 "+", 10772 "0"; om-emu: the left column's
    numbers are other pictures and stay) and its dial symbols 10912..10919. The double INFO of test 3 is out.
  - Ours, in the top HD_BAND = 64 rows of our 300 x 300 picture (hd_pre / hd_row, ext11): over each of our values
    the symbol of the dial that changes it (left: the main dial's, right: the sub dial's; our own drawings, rgbpics
    hd_icon), under it the name in the chosen colour and the value (RGB "R +3" / "Pt 1"; Mix "Sat -2" / "Hue +5");
    nothing in the middle. Glyphs (rgbpics.hd_glyphs, 2 bits a pixel, 3,180 B) written by build.py into the image at
    the work area + 0x8000 (free since test 4 of the curves), sizes / offsets in hd_tab (hdtab.inc).
  - Our picture is now opaque (the camera's box colour 19), so the camera's grid no longer shows through: the RGB
    graph is drawn in rows 64..299 with our own quarter grid and diagonal (colour 20; HD_K 3761), the Mix ring smaller
    (radius 70 + 3 x strength, centre 150, 182).
  - om-emu: both pages show our header, values follow the dials (main +1 -> left +1, sub +1 -> right -1, as the
    camera's own page), INFO changes the colour; screens outside our pages identical to test 3. ext11 61,552 / 65,536,
    ext12 260,416 / 262,144.
- **Mix test 4 camera (owner, 2026-11-15):** "that looks so much worse, and it affected how the RGB grid looks. Can you
  not just have the old grid and turn the center dial and number black?" Our own header is dropped. Mix test 5: test
  2's code again (the camera's header, the old grid and circle; no double INFO), with only the middle dial symbol and
  the middle number hidden.
- **Mix test 5 (emulator only):** test 2's code (`git checkout 86b567b -- firmware/`: the camera's header, the old RGB
  grid and Mix circle, no double INFO) plus only this: on our pages the H&S header's middle (its dial symbol in the Mid
  look, "Mid", the number) is cleared. The middle number shares its pictures with ours, but the header's draw passes
  the spot's layout record: cv_ic, when its return is HS_HDRAW 0x610daa1f and a0 lies in HS_MID0 0x6146656c ..
  0x61466680 (om-emu: the middle's records in both of the panel's looks, e.g. the Mid look's dial 10912 at
  0x6146656c, "Mid" 0x61466580, its sign 0x61466594, its "0" 0x614665cc; the left value's records lie below, the
  right's from 0x61466680), returns a clear 50 x 34 picture (a 2 x 2 one left parts of the old number, om-emu). The
  other lookups (return 0x610eb160) are left alone. om-emu: the middle gone on the RGB and Mix pages, our values and
  their dials kept; the camera's own H&S row unchanged; 14 screens vs test 2 differ only at that spot.
- **Mix test 5 camera (owner, 2026-11-15; a 5 s video, not kept):** "Do you see how the dial changes but isn't
  actually needed for the circle? Likewise the text by sat and hue are greyed out." On the camera the header still
  flips with INFO between the panel's outer look (dials over Sat / Hue, values white, middle empty: what the owner
  wants) and its middle look (one dial in the middle, still drawn: test 5's clearing misses it there; Sat / Hue
  greyed). Wanted (test 6): always the outer look on our pages; INFO only changes our colour.
- **Mix test 6 (emulator only): the panel kept in its outer look.** om-emu, the H&S panel (= (4, the column) in the
  INFO path; 0x6247a800 in om-emu): its look is a two-entry selector at (124, panel) (count u16 at +92 = 2, current
  entry u16 at +94: 0 outer = 886, 1 middle = 887). Its INFO handler (0x61226702) sends the selector "up" (0x9004) and
  OK (0x900c), then writes the selector's value to (122, panel) (output only: never read; setting it did nothing) and
  2191. So cv_inf, on our rows only and just before INF_GO, puts the selector on entry 1 (when its count is 2): INFO's
  "up" always lands on entry 0, the outer look. om-emu: INFO on Mix / RGB asks 886 every time (before: 887 / 886 in
  turn), the page redraws in the new colour; the camera's own H&S row still flips (887 / 886, its Mid look). Test 5's
  middle clearing stays, plus the Mid look's full dial pictures 10912 / 10913 / 10919 cleared by id on our pages as a
  backstop. 14 screens identical to test 5.
- **Mix test 6 camera (owner, 2026-11-15): "thats perfect!!!!"** The header stays in the outer look on INFO (dials
  over Sat / Hue, values white, middle empty). Camera-tested: the selector set in cv_inf, the middle clearing. **Test 6
  (E1479999.BIN f85e7f86…, f4a053b) is the line for the RGB curves + colour mix.**

### Colour menu: order, cell pictures, titles, headers (test 7, 2026-11-15; camera-tested)
- Owner: "build the mockup that color menu design has done"; spec (owner-approved, private):
  color-menu-design/SPEC.md. Built on test 6 (e1ede86). Its section 4 (new RGB / Mix headers) was skipped at first,
  then built (owner: "i want the rewrite that I have approved in the menu redesign"): see "headers" below.
- **Order (pm_list):** 111, MX_IT, RG_IT, 5397, TB_IT, AB_IT, 5398, BK_IT, 8, 7, NR_IT, VF_IT, 5399, GL_IT, HL_IT,
  5400 (pages of five: the film and its colour in the camera's order, white balance and tone, detail / lens / light,
  Film Grain Effect alone). The camera allocates the row list to its count, so no size limit.
- **The left column's palette (om-emu, a 16 x 16 probe in a cell; the list shows the cell's x 9..90):** 0 clear, 7
  black, 10 / 13 white, 11 (170) / 12 (85) greys, more greys 43..46, 49..51, 56..60, 93, 97..100, 121, 124; orange 16 /
  34 (253,104,0), 17 / 35, 18 / 36, 55, 102; red 122; yellow 123; yellow-green 38 / 39; green 40 / 41 / 42 / 54; blue
  53; many entries a lime filler (the selection border's colour). No cyan, magenta or purple.
- **Cells (mkicons CUSTOM drawings, rgbpics):** Color wheel (82 x 62, "HSL"'s place) a 12-colour pie, yellow at 12
  o'clock clockwise, the missing hues two palette colours alternated (yellow-orange 123 / 34, magenta 122 / 53, purple
  and blue-cyan 2:1 of blue with red / green, cyan 53 / 40, green-cyan 41 / 53), white rim, dark edge; Split Tone
  Balance a dark-to-light bar (greys) in a white outline with a white triangle under it; Glow a white dot in a grey
  glow; Halation a white dot in an orange ring (34 / 55 / 17 / 18); B/W the plate's letters -> a black and an outlined
  white square (bw_top and the 0 / 0 cell); Mix a grey ring (97) with spokes to an orange (34, larger), a green and a
  blue dot; RGB the curve box (white) with an orange curve bowed up, a green straight one, a blue one bowed down.
  ic_pay +256 B (16,640; the pie's alternating pixels cost tokens).
- **Titles:** "Split Tone Balance", "WB Compensation", "Glow Effect", "Halation Effect". Film Grain Effect unchanged.
- om-emu: the 16 rows in the new order on 4 pages, each row's cell and page title as specified, every page opens
  (Mix / RGB / wheel / grids / sliders / choices); the screens outside Picture Mode identical to test 6. (The WB
  fine-tune screen's INFO gives om-emu an "event storm" in test 6 too: not new.) ext11 60,720 / 65,536, ext12 260,288 /
  262,144.
- **Headers (spec section 4, 2026-11-15; emulator only).** Mix: left "Sat ±0" (rear dial), middle the colour's name in
  its colour ("Red" / "Green" / "Blue"), right "Hue ±0" (front dial). RGB: left "Level ±0", middle the colour's name,
  right "Pt 2" (no sign). Test 6's behaviour kept: INFO stays in the outer look (cv_inf), the dial symbols over the two
  outer values, nothing greyed.
  - "Saturation" does not fit: the left label box is 38 px (pictures wider are cut, test 2); "Saturation" is 102 px at
    the labels' size, 67 px at the smallest readable one. "Sat" (34 px) is the closest that fits.
  - Pictures (rgbpics): 7 "Sat", 8 "Hue", 9 "Level" (cap 14, squeezed to 30 px), white; 10..12 the names, 50 px wide
    (the middle "Mid" label's box), cap 16 squeezed to 42 px; 15 a clear 14 x 30. The R / G / B letter labels (1..3)
    are no longer used by the header.
  - cv_ic: 4208 -> "Level" / "Sat", 4207 -> "Pt" / "Hue"; the middle's "Mid" record (0x61466580) and any other 4331
    lookup -> the name; the middle's other records stay clear.
  - **Two lookups per header picture (om-emu trace):** the header first looks a picture up with MDR HS_HDRAW
    (0x610daa1f, a0 = the record), then at once again for the same id with MDR 0x610eb160 (a0 = a draw object, the
    same for every record), and that second picture is the one drawn; the first one's size is the box it is drawn
    in. So for RGB's right sign ("±" record 0x614666a8, "+" 0x614666b8; glyphs 1131 / 1132, both 13 x 30 from the
    camera's table at (0x60379740) + 4 x id) the first lookup returns the clear 14 x 30 and sets cv_sgn, and the
    second lookup (cv_sgn set, RGB on) returns it too and clears cv_sgn. A 2 x 2 blank in the first lookup alone left a
    bit of the glyph; a red test picture showed the box lands exactly between "Pt" and the digit.
  - om-emu: Mix and RGB headers as above through value changes and INFO (Red -> Green -> Blue); the 16-row sheet and
    the screens outside Picture Mode identical to test 7's first build. ext11 60,752 / 65,536, ext12 260,736 / 262,144.
- **Camera (2026-11-15), test 7 with the headers (E1479999.BIN `cfd4992752c2…df85d`, commit 3ba1355):** owner: "that looks
  so good. like properly good." Camera-tested; the current line for RGB curves + colour mix + the colour menu.
