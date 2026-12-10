---
date: 2026-11-12
status: record
areas: [films]
seq: 48
---

## Owner decisions on the next look features (2026-11-12)
- Gentler Shading (#22): yes. Per-film WB mode / exposure / ISO: yes. Split toning: finer steps and a balance
  slider; no midtones wheel (#23). Our own grain: on hold until the owner compares today's grain with Lightroom /
  DxO. Highlight roll-off and toe: not planned (Blacks / Whites + the Highlight & Shadow curve cover it). Cleaner
  JPEGs (#17): out of scope (the camera's JPEG compression stays). Film borders: not planned (added in editing).
- v0.28 scope: halation (row, Control Panel), our version in the camera's firmware menu, custom crop modes.
  (Later the same day the version screen moved to a later update: see the section on it below.)
- **h5 camera (owner, 2026-11-12):** "it looks good": FILM 1* on the super control panel, the halo and saves as h4.
  The owner has used the "Halo" row icon and the "FILM 1*" lettering from h3 / h5 without objection.

### Our version on the camera's Firmware Version screen: first look, parked (2026-11-12; emulator / disassembly only)
- **Picked up 2026-11-18:** built as fwver 1, see "Our version on the Firmware Version screen: fwver 1" at the end.
- Owner: wanted for v0.28; after hearing it is more work than expected: "we can just scrap it. it can be a future
  update." Parked; nothing built. What was found, so the next try starts here:
- **The screen:** MENU -> wrench tab page 6 "Reset/Clock/Language/Others" -> "Firmware Version" (row value "1.1" on
  the camera, "0.0" in om-emu) -> OK opens a page titled "Firmware Version" with one centred line "Body : 1.1" (a lens
  adds a "Lens" line). om-emu walk (research/emulator/nav.mjs): `menu left up up right right right right right right
  down down down down down ok`.
- **The text:** the labels are resource strings (UTF-16, the English table loaded at 0x65126fe0 "Body\0Lens\0Flash\0
  Acc", read by the GUI through the uncached alias 0xa5...). The page is drawn as glyph BITMAP commands into the OSD
  command list (the writer is 0x61046980, deep under the GUI's draw stack 0x61043680 / 0x61045ea6 / 0x610f6834 /
  0x610eb14f ...). The firmware's wide sprintf 0x610fc42c (frame 116) and wide copy 0x610fce25 are NOT used for this
  page (only for the live-view info).
- **Data-driven:** with an exec trace of the whole OK step, opening Firmware Version and opening Certification run
  exactly the same code addresses (99,200 PCs each, none different): the pages are built by generic code from layout
  data, so the hook is not a screen-specific function but the layout entry for this page (or the generic value
  formatter it names). Not found yet: the layout record, and where the "1.1" comes from (om-emu has no body version:
  0.0; `API_FIRMWARE_VERSION_BODY` is only a debug-command name list at 0x60b60a75).
- Next step, when picked up: find the page's layout record (by its title string id, "Firmware Version" in the resource
  table) and how its value item gets "1.1"; then either add a second line to the layout or swap the value text for
  "1.1 / Caduceus v0.xx". om-emu tracing notes: read watches only fire on the uncached alias (0xa5...); `call f,[...],N`
  leaves the return address in MDR and the caller's stack at sp + N at f's first instruction.

### Halation h6: the bar runs 0..+5 (2026-11-12; emulator only)
- Owner (after h5): the Halation bar "looks like it can go from -5 to +5, but we want it to just go from 0 to +5". It
  borrowed Glow / Clarity's -5..+5 bar (rw_bar ends -5 / +5, 0 in the middle).
- h6: rw_bar gives HL_IT its own ends a3 = 0, max 5 (the stock "-" greys out at 0, "+" at 5; st_chk already stops
  HLB at the ends). sl_dot: a 0..5 bar (min 0, max 5) places the dot at value x 124 - 310 px from the centre (0 at the
  left end, 5 at the right end, as the -5..+5 bars' ends). The readout takes its own tables rd6_a / rd6_b (0..5).
- The readout can not show a plain "0": the six callers of the sign lookup (e.g. 0x611d1233) draw sign 1 as "+-%d"
  (char 130), 2 "+%d", 3 "-%d" (wide formats at 0x61551060..70) and nothing at all for any other sign (tried: sign 0 hid
  the number). So 0 reads "+-0", as on every camera slider. The small dot above the bar's middle is part of the stock
  bar picture (the -5..+5 and -2..+2 bars both have it), not placed by the dot code: it stays. (2026-11-14: it is
  the bar block's child 15, and sl_dot now hides it on the 0..5 bar. See "Picture Mode display, stars and saving".)
- om-emu (out-h6b, Halation slot +30 poked to 0 / 3 / 5): dot at the left end / 60 % / the right end, "-" grey at 0,
  "+" grey at 5, readout +-0 / +3 / +5; left column "Halo +3*". Package: E1479999.BIN 6fc8dae8…, GUIDES.BIN 4ad05bf9…
  (LABELS / TONES as h5). firmware/VERSION "v0.28-dev (halation h6)".
- **h6 camera (owner, 2026-11-12): "that looks great!"** The Halation bar runs 0..+5 on the camera. Halation is done
  on the camera side; the Control Panel part remains. Owner: custom crop modes go last in v0.28; split toning next.

### Split toning t1: gentler steps, positive-only wheels, Tone Balance row (2026-11-12; emulator only)
- Owner: lessen the effect; wheels only positive ("we are always adding, not removing"); a balance ("make the shadow
  tone more, or the highlight more"). Chosen: 0..5 with half-size steps (+5 = v0.26's +2.5; films keep their numbers,
  so they come out at half strength); Balance as a Picture Mode row right under the HSL wheels row ("that is where
  you'll be adjusting it"). Custom crop modes moved to the end of v0.28.
- Engine (st_run): `>> 9` (was 8): 2.4 Cb/Cr units per step at the weight peak; strengths clamped 0..5 (negative =
  off, so an old -n reads as off). Balance b (slot +33): weights at u instead of t, hand-over point c = 2048 - 256 b
  (768..3328), u = t * f1 >> 16 below c, 2048 + ((t - c) * f2 >> 16) above, f1 = 2^27 / c, f2 = (2047 << 16) /
  (4095 - c) (two divs per pass; b = 0 gives u = t exactly). Frame 76 -> 92: (76) c, (80) f1, (84) f2, (88) t.
  research/splittone/model.py `bend28` = the camera's math.
- om-emu (out-t1, probe_test.py's stage + tone passes, slot bytes poked): Cyan 5 / Orange 5 at balance 0, +5, -5,
  +2, Shadows -3 (off) / Orange 2, Yellow 1 / Green 4 at -3: all **bit-exact** with the reference (all 320 entries x 3
  channels); model.bend28 equals the 256-entry part. Tints at balance 0 are half of v0.26's (input 16: Cr -8.4 vs
  -16.7). +5 pulls the highlight tint down (input 64: Cb -8.1 Cr +2.9 vs -6.9 / -1.0 at 0); -5 pushes the shadow
  tint up (input 128: Cr -3.8 vs +3.5).
- Wheels: tn_set refuses values below 0, TONEV shows 0..5. om-emu: on Shadows, rear dial down at 0 does nothing,
  up to 3 sets the colour, back down to 0 switches it off (slot colour and strength 0), further down stays 0.
- Row: TB_IT 5379 (key 5373), bars TBB 0x7ee0 + k (row 14), class 13 (slot +33, -5..+5, as Glow's bar and readout),
  title ST_TBL "Tone Balance", left icon IC_TB = IC_F1 ("Bal", mkicons PICTURES[13], Frame On's old place); it_tab 27,
  ic_list 11 (choice count 11), pm_list: Picture Mode, HSL, Tone Balance, Contrast, ...
- Storage: BUNDLES slot **+33** (the shared layout's first `sat` byte: -5..5 in every OM-3 firmware's range table,
  unused on COLOR slots: going back keeps BUNDLES valid); LOOKS / EDITS record **+58** (pf_lo -5; pf_bt 58,9; loops
  to pf_bt+34; fl_xr row 14 = (58, 33); fl_live 17 pairs, fl_fch bytes 0..58). Firmware before v0.28 rejects a
  LOOKS.BIN with +58 != 0 (Control Panel: gate as halation). docs/FORMATS.md now also lists the v0.26 split-toning
  bytes.
- om-emu UI: the row under HSL ("Bal +-0"; "Bal +5*" when set), bar -5..+5 with the dot at -3 / +5, readout -3 / +5.
- Not done yet: the Control Panel (preview at half strength + balance, 0..5 wheels, +58 export gated to v0.28); the
  photo code (EXIF, om3.1) still carries record bytes 0..56 only (no halation, no balance).
- Package t1: E1479999.BIN 2040a94e…, GUIDES.BIN bfe23233… (LABELS / TONES as h6). VERSION "v0.28-dev (split tone t1)".
  New picture "Bal" (left column) sent to the owner for approval.
- **t1 camera (owner, 2026-11-12):** (1) "I struggle to see the tone at all now": back to the first proposal, the top
  as strong as v0.26's +5 with twice the steps (0..10). (2) Bug: on a wheel colour the dial still counts below zero
  without showing it (the camera's wheel keeps its own value; tn_set refused it), so after scrolling down you need
  extra clicks up. (3) "the balance slider looks great!"

### Split toning t2: 0..10 on the dial, no hidden count (2026-11-12; emulator only)
- Strength s 0..10 in half the v0.26 step (st_run >> 9 as t1): **10 = v0.26's +5 exactly** (om-emu: the tables equal
  v0.26's formula at Cyan 5 / Orange 5). Stored as a code -5..5 so every firmware's range checks still pass (BUNDLES
  valid on v0.27.1, LOOKS +54 / +56 within pf_lo -5): v >= 0 -> s = 2v (v0.26 / film values keep their strength:
  a film's 2 is now 4 of 10, the same look), v < 0 -> s = -2v - 1 (1, 3, 5, 7, 9). Older firmware would read the odd
  steps as the opposite colour (going back only). research/splittone/model.py `strength()`.
- The bug of t1 (owner: the dial counts below zero unseen): the wheel keeps its own value per colour and t1's tn_set
  refused negatives. Now the wheel's own -5..+5 is the strength: TONEV shows s - 5 for the page's colour and -5 for
  the others; tn_set stores w + 5 (the wheel stops at both ends itself). om-emu: down at 0 x3 -> nothing; up 1..10
  (codes -1, 1, -2, 2 .. 5), stops at 10; 12 down -> 0 (off); one up -> 1 at once.
- Readout (wheel caller 0x611d1427, item 5397, on axis 5 / 6 only: TONEPG in rd_a / rd_b, a2 saved by movm):
  rd10_a / rd10_b give "+-0", "+1".."+9". The record's text has 3 characters (+2..+7, then its flags), so "+10"
  would overrun: for 10 rd_a gives sign 0 (the caller writes nothing) and rd_b, when MDR = 0x611d1433 (that caller),
  writes "10" itself. om-emu: "+9", "10", "+-0" on Highlights; the Saturation page still -5..+5 ("-2").
- Engine (out-t2b, the probe stage): codes 5 / 5, -3 / -1, 5 / 5 with balance +3, -5 / 1 with -2: bit-exact.
- Package t2: E1479999.BIN 8547ddaa…, GUIDES.BIN 40c1ffeb… (LABELS / TONES as h6). VERSION "v0.28-dev (split tone t2)".
- **t2 camera (owner, 2026-11-12): "It works!!"** Wheels 0..10 with no hidden count, the tone strength back, Tone
  Balance as in t1. The owner has used the "Bal" row picture without objection. Split toning is done on the camera
  side; the Control Panel part remains (half-step preview with model.py bend28 / strength(), 0..10 wheels, the
  balance slider, +58 export gated to v0.28).
