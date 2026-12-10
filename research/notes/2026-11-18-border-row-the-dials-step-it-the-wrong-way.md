---
date: 2026-11-18
status: emulator
areas: [borders, buttons-dials, menus]
branch: experiment/border-dial-direction
seq: 147
---

## Border row: the dials step it the wrong way (2026-11-18; emulator + analysis, camera test pending; branch experiment/border-dial-direction)
- Owner (camera, v0.40 alpha): on the Border row the rear dial clockwise moves the dot right. Owner expects the other
  way, as on the camera's own sliders. Owner also believes the front dial does nothing on that row.
- om-emu, one click from the same value. `main` is the rear dial (0x9032), `sub` the front one (0x9031). om-emu does
  not know which way is clockwise, so the rows are compared with each other:

  | Row | Whose | main+1 (rear) | sub+1 (front) |
  |---|---|---|---|
  | Contrast | stock | value +1, dot right | value -1, dot left |
  | Shading | stock | value +1, dot right | not run |
  | Sharpness (our values, stock row) | ours | goes up (clamped at +2) | not run |
  | Glow | ours | value -1, dot left | not run |
  | Halation | ours | value -1 (clamped at 0) | not run |
  | Film Grain | ours | value -1, dot left | not run |
  | Border | ours | value -1, dot left | value +1, dot right |

- So Border runs opposite to Contrast on both dials. Glow, Halation and Film Grain do the same (not changed here: the
  owner's call). In om-emu the front dial does step Border, one value per click. Camera: not known whether it does.
- Upstream a2551d0 (try/v0.40-alpha) behaves the same: main+1 2 -> 1, sub+1 x2 1 -> 3. Not caused by perf-040.
- Cause (trace + disassembly): both rows end in the same SetValue call (0x611b4572: value = list[index]). The dial
  step is 0x611b41f8. With the control's +152 = 1 it steps one fixed way. With +152 = 0 it takes a list's way, which
  setting 307 = 16 flips. 0x611b77b2 sets +152 = 1 for the camera's own sliders after the list build (0x611b20ea).
  Our bar rows get their list from the same builder but never get +152 = 1.
- Fix: rv_chk (.ext11, already hooked from 0x611b21e8 inside the builder) writes 1 to the Border bar's control +152.
  No new hook, no .ext1 bytes (.ext11 65072 -> 65088). After the fix, om-emu: main+1 2 -> 3 dot right, sub+1 x2
  3 -> 1, left / right as before (2 -> 3, 1 -> 0 -> 1). Values and screens otherwise the same.
- Not known: what else +152 changes for our bar (touch, other methods at 0x611b9243..). Nothing seen in om-emu.
- Test: `border-dial-steps-as-contrast` (Contrast first, then Border, the same clicks). Caught on the b356d66 build.
- **All our controls (2026-11-18, experiment/perf-040; emulator only, camera test pending):** owner asked that every dial
  click steps as on Contrast. om-emu, one click of each dial on each row and page, compared with Contrast (rear +1 =
  value up, dot right; front +1 = value down, dot left) or, for pages that are not bars, with the closest stock page:

  | Control | Compared with | Before | After |
  |---|---|---|---|
  | Glow (screen +2) | Contrast | rear +1 -> +1, front +1 -> +3 | rear -> +3, front -> +1 |
  | Halation 2 | Contrast | rear -> 1, front -> 3 | rear -> 3, front -> 1 |
  | Split Tone Balance 2 | Contrast | rear -> 1, front -> 3 | rear -> 3, front -> 1 |
  | Film Grain 2 | Contrast | rear -> 1, front -> 3 | rear -> 3, front -> 1 |
  | Noise Filter, Vignette, Grain Size, the film row | Contrast | rear right, front left (both wrap at the ends) | same |
  | Mix page (Sat / Hue) | stock Highlight & Shadow page | rear Sat +1, front Hue -1 | same |
  | RGB page (Level / Pt) | stock Highlight & Shadow page | rear Level +1, front Pt -1 | same |
  | Wheel: Hue, Lum, Shadows, Highlights, Extras | stock Saturation page | rear value +1, front the same next colour | same |
  | Blacks / Whites grid | stock WB compensation grid | front +1 left (Blacks -1), rear +1 up (Whites +1) | same |
  | WB grid row | is the camera's own WB screen | front +1 to B, rear +1 to G | same |

- So only the bar rows ran opposite. Same cause as Border. Fix: rv_chk writes +152 = 1 for the Glow, Halation, Tone
  Balance and Film Grain bars too (all its bar ids except Blacks / Whites, whose bars Picture Mode no longer shows:
  their row is the grid). No new hook, no .ext1 bytes, .ext11 65088 (unchanged). Stored values the same per value;
  left / right as before.
- Film Grain: only the direction. Its byte +53 is the level (strength 1, 2, 3 -> level 1, 1, 2), so the test also
  reads the strength from the debug log.
- Tests: `glow-`, `halation-`, `tone-balance-`, `grain-dial-steps-as-contrast`, each caught on the f319a02 build.

### Perf branch on v0.40 alpha: second camera test (2026-11-18; camera-tested, build d180028)
- E1479999.BIN d1bfcf8a…, GUIDES.BIN 6f679bd4….
- **Dials:** Border, Glow, Halation, Tone Balance and Film Grain step the right way.
- **WB <-> Highlight & Shadow:** the one-frame flash is gone.
- **Mix (R/G/B calibration):** feels faster. Values look right. The held-OK reset works.
- **Color wheel:** feels a bit faster. Live view follows a click on Hue and Light.
- **Shadows / Highlights tint:** the live view shows it only after the next autofocus. The owner sees this on AF,
  which the half-press drives by default. Most likely not a regression: the tint is our st_run stage, which runs only
  when the camera builds a live-view development job. Hue and Light go through the camera's own colour tables.
  The 2026-11-15 notes ("RGB curves: live view refresh") found no refresh path for st_run under the old sector-id
  write either, and the owner chose to keep the half-press for curves. Owner: not new, no fix now.
