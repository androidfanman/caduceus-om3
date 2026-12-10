---
date: 2026-11-17
status: emulator
areas: [tone-colour, menus, performance]
branch: experiment/wheel-speed
seq: 129
---

## The color wheel's dial click: cost and a cheaper refresh (2026-11-17, emulator only and analysis, branch experiment/wheel-speed)
- Owner (camera): the color wheel feels a little sluggish when turning the dial, though it catches every click.
  Asked (cad): make each click's redraw cheaper, with the same screen.
- **How it was measured.** A scratch copy of session_ed1.mjs traced every instruction of one token (the click and the
  driver's 1.2 s idle after it), per PC and per call (entry, return address and sp). An idle token's count (4,507,771)
  is taken off. Build v0.30.3 + experiment/perf-looks (b80e1d5), P, COLOR 1, the Hue page, red.
- **Rear dial click on Hue: 1,093,353 instructions.** Saturation (the camera's own setting) costs about the same,
  1,102,556. The split:

  | Part | Instructions | Whose |
  |---|---|---|
  | The refresh write in ed_set (manager, writer tail 0x60aea1de) | ~375k | stock, asked for by ours |
  | ... of which 37 more settings re-checked under the sector id (0x60400fc0, 37 x ~9k) | ~355k | stock |
  | The screen's 23 pictures (0x610eafe0 -> 0x610f6834), 1.3k to 18.5k each | ~181k | stock (8 of them ours: icons, labels) |
  | '*' checks (fl_isdef x 3, ed_isd0, each into stock_isdef) | ~57k | ours around stock |
  | The wheel's drawing 0x60b1ced8, once a click (12 tn_poly reads) | ~10k | stock |
  | Our own code (GetValue chain sl_get .. ed_get x 44, sl_slot, vl_s 78) | ~17k | ours |
  | The rest: text, layout, the event path | ~450k | stock |

  Front dial click (cursor move): 790k. Its writes are the cursor 2197 + k, ~17k each, no settings re-checked.
- **Ranking.** (1) The refresh write's id: ed_set and tn_set hand the manager the sector id (928 + 12k + c) with its
  unchanged Saturation value. That id re-checks 37 settings (8, 7, 0x3b, 0x82, 0x83, 0x132, 0x69, 0x70e, 0x17e,
  0x17f, 0x189..0x18c, 0x1a7, 0x1a8, 0x24f, 0x250, 0x298, 0x299, 0x2b2, 0x363, 916..927, 0x3e6, 0x3f3, 0x3f8), a third
  of the click. The cursor 2197 + k with its own value (k_cur's poke after a page change, camera-proven to redraw
  the wheel) does the same redraw. (2) The '*' checks: the same stock check runs twice with the same id in one click.
  A cache would save ~14k (1 %) and could go stale. Not done. (3) Our GetValue chain: ~1.5 %. Not done. (4) The
  pictures are the camera's own redraw of the whole screen, as on Saturation. Not ours to cut. (5) The double step
  of EDLR (below): ~51k once per turn past all colors. Not done.
- **Built: `s_cur` (ext1).** ed_set's Hue / Lum path and tn_set (Shadows / Highlights) turn the sector id into
  2197 + k before s_dirty. Saturation, sliders, Extras and the RGB row are unchanged. No new hook. ext1 1644 of 1744 B.
- **Counts after:** Hue click 1,093,353 -> 738,009 (-32 %), Hue -1 1,073,883 -> 718,539, Lum 1,076,025 -> 720,463,
  Shadows 1,063,754 -> 708,192, Highlights +2 (two redraws) 2,133,564 -> 1,422,440. Saturation 1,102,556 both.
- **Same screen (om-emu):** 23 screenshots over Hue up to +5 and past it (+1, +3), down to -5 and past it (-1, -5, -4,
  -2, -9), another color, Lum, Shadows and Highlights, and Saturation are byte for byte the same on both builds. The
  driver's per-step state (values, pages, labels, guides, '*') is the same in all 67 steps. The wheel is drawn once a
  click on both. om-emu does not draw the wheel diagram itself, so its picture is a camera check.
- Test `color-wheel-dial-step-writes-the-cursor-only` (driver tokens `mids:` / `expect:mids:`, `fhash:` /
  `expect:fsame:` / `expect:fdiff:`): on Hue and on Shadows, a click's manager write is 2197 only, the frame changes,
  and a click back gives the frame before it. `caught` on b80e1d5 (`expect:mids: 928, not 2197`).
- **Not known (camera):** whether the click feels faster, and whether anything on the camera listened to the sector
  id's re-check. The live view took our values at the next half-press before (2026-11-15, "RGB curves: live view
  refresh"). If it followed a Hue click live on the camera, this change could stop that. Check it on the camera.
- **The vanished wheel and the green box (analysis only, not fixed here).** One camera sighting, after fast
  counterclockwise turns on red Hue. EDLR (ed_l / ed_r) calls the camera's step handler twice when a step off
  Saturation lands on all colors (255): 1 -> 255 -> 12 counterclockwise. In om-emu both calls run inside one event,
  each writes the cursor (255, then 12), and the screen is drawn once, ~0.8M instructions later. A redraw that ran
  between the two calls on the camera would draw the all-colors state on the Hue page. That fits an empty wheel and
  the camera's all-colors guide in the bottom bar (the #66 empty holder). om-emu cannot show it. On the value side,
  every path clamps to -5..5 (ed_set refuses, ed_get / ed_poly clamp), and the cursor indexes nothing in our code,
  so no table read goes out of range at the hue limit.
- **EDLR in one write: tried, not kept (2026-11-17, emulator only).** ed_l / ed_r wrote the cursor straight to 12 / 1
  (one SetValue 2197 + k, no stock step) when a step off Saturation would land on all colors. om-emu: that step writes
  the cursor once (`mids` 2197, was 2197,2197), but the next plain step from there writes it twice (12 -> 255 -> 11
  path): the stock step handler keeps its own position, which the SetValue does not move. So the cursor setting alone
  cannot stand in for a stock step. A fix needs the handler's own position (not found) or a way to keep the first
  step's 255 write from drawing. Not done.
