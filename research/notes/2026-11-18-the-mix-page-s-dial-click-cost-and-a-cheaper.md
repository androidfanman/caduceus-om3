---
date: 2026-11-18
status: emulator
areas: [tone-colour, menus, performance]
branch: experiment/rgb-cal-speed
seq: 146
---

## The Mix page's dial click: cost and a cheaper click (2026-11-18, emulator only, branch experiment/rgb-cal-speed)

- Owner (camera): the "R/G/B color calibration" editor feels sluggish when turning the dial. That is the Mix row
  (MX_IT 5377), the first row under the film in Picture Mode: hue and strength of red, green and blue (colour mix).
  Its page is the RGB page's code with cv_on = 2. A dial click runs cv_ev -> mx_ev (the value), then the camera's H&S
  panel (pm_ev), whose write of 976 / 978 + 3k cv_sv refuses and hands the manager with the camera's own value. The
  screen then redraws, and cv_ic -> cv_pic -> cv_draw draws our 300 x 300 picture once (mx_line row by row, then the
  run encoder).
- **How it was measured.** A scratch copy of session_ed1.mjs counted every instruction of one token (the click and
  1.2 s idle after it), with a call tree from the call instructions. An idle token (4,511,789) is taken off. Build
  b356d66, P, COLOR 1.
- **Before: Mix click 2,625,625 instructions** (sub dial 2,598,602), RGB page 2,706,708. The camera's own H&S row,
  same panel: 1,312,400. The split of a Mix click:

  | Part | Instructions | Whose |
  |---|---|---|
  | cv_draw (our picture: mx_line 140k, row clear 90k, run encoder ~770k) | 999k | ours |
  | The refresh write, 978 with its own value (37 more settings re-checked under 0x60400fc0) | 374k | stock, asked for by ours |
  | '*' checks: the film row's profile '*' (ed_pmod, 17 x ed_isd0) 264k, the other rows (13 x fl_isdef) 189k | 449k | stock through ours; page 1 of the list, not ours to cut |
  | The rest of the redraw and the event path | ~800k | stock |

- **Built (ext12, no new hook):**
  - cv_sv: on our pages the refresh write is 2191 (the H&S panel's mode, its own value), not the H&S id. om-emu:
    2191 and 2197 redraw the page the same, so the redraw does not need the H&S id. -355k a click.
  - cv_draw's encoder: a run of colour 0 is found word by word (aligned), then cut into the same 16-pixel tokens.
    Other colours as before. The row clear stores three words a turn. cv_draw 999k -> 530k (RGB 1,086k -> 598k).
- **After: Mix click 1,801,390 (-31 %)**, sub 1,775,882, a 4-click burst 1,785,211; RGB 1,863,795 (-31 %). H&S row
  unchanged.
- **Same screen (om-emu):** 33 screenshots over a sequence on Mix and RGB (both dials, both ends and past them, bursts
  of 3 / 9 / 20, INFO through the colours, OK held reset) are byte for byte the same on b356d66 and the new build. So
  are the drawn picture stream after each step, the curves / mix slots (cv_ram) after each step and after the
  half-press.
- Test `mix-and-rgb-dial-step-writes-the-panel-mode-only`: on Mix (both dials) and RGB, a click's manager write is
  2191 only, the frame changes, a click back gives the frame before it.
- **Not known (camera):** whether the click feels faster. Live view takes our values at the next half-press either
  way (2026-11-15, "RGB curves: live view refresh"). The held-OK reset now refreshes through 2191 as well (om-emu: same
  screens). Next candidates, not done: cv_tok's call per token (~6,000 tokens a picture, ~180k), mx_line (140k).
