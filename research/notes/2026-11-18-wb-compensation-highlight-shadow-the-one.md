---
date: 2026-11-18
status: emulator
areas: [tone-colour, bugs]
seq: 145
---

## WB Compensation <-> Highlight & Shadow: the one-frame flash (2026-11-18, emulator trace + analysis; fix built on experiment/perf-040, emulator only)

- **Camera (owner):** moving between the WB Compensation row and the Highlight & Shadow row shows one frame where the
  table area is empty. Seen on the earlier main-based perf test build.
- **Cause (emulator trace, build of 866e7fd):** our holder swap draws the screen once too early.
  - A stock row move (Contrast <-> Sharpness) runs the screen update in the key event. Only then does it run the row
    refresh, the property 275 handler 0x611356e6 (its publish at 0x6113577d). The screen is drawn once after that
    (draw pass from 0x610d88f3).
  - From WB to H&S, gr_end's `sc_set` (holder 456) sends full-screen redraw requests (0x610c8e75 with 899 / 599)
    inside the key event. The GUI then draws a pass straight after the event returns (0x610f6016), before the row
    refresh. That pass has the new cursor in the left column, no grid and no curve. The curve's pictures (4145,
    4192, 4147) and the Sh / Mid / Hi labels come only in a second pass after 0x6113577d.
  - From H&S to WB, gr_upd's `sc_set` (holder 498) does the same. The first pass still has H&S's Sh / Mid / Hi
    labels, with no curve and no grid. The grid's pictures (10904, 10327 ..) come in the second pass.
  - Check: with gr_cont poked to 0 (no swap), WB -> H&S draws once, after the row refresh, as stock.
  - Status: emulator trace for the extra pass. Analysis: the camera shows that first pass as a frame. The row refresh
    and the second pass take about 0.9M instructions after it. This fits the camera report, and #66 showed the
    camera can show a pass drawn between an update and its refresh.
- **om-emu cannot show the frame.** Both passes run inside the key event's pump, before om-emu composes its next frame.
  Frames 2 ms apart after the key are all the final screen. SHOTAT composes a new frame from inside the trace and
  crashes ("a continue is paused"). Composing the last latched bank from the trace crashes too, and aborting the run
  from the trace hangs it. Past regressions row added in research/TESTING.md.
- **Why there is no fix here.** Any `sc_set` during the key event triggers the early pass. The hooks we have on this
  screen (0x611d04ec, 0x611d059c, 0x610f6016) all run in the key event. A clean fix makes the swap in the row refresh,
  so the one pass after it draws the new holder scene. That needs a new hook. Proposal, not built:
  - Hook the 275 handler's entry, 0x611356e6, stock bytes `cf b0 f8 fe f0 92`: `movm [d2,a2,a3],(sp)`,
    `add -16,sp`, `mov a0,a2`.
  - gr_upd / gr_end set a pending scene (456 or 498) instead of calling `sc_set`. The hook calls `sc_set` for it,
    then runs the stock bytes.
  - Start-up rule: the hook does nothing unless Picture Mode's update set the pending scene (analysis only).
  - Open: whether a swap inside that handler is safe for the scenes it walks, and whether the handler runs on every
    row move. It ran on all four moves traced.
  - A new hook fails `static:hook-list` until the owner's OK (hooks.json), so it is not done in this session.
- **Fix built (2026-11-18, `experiment/perf-040`, emulator only; not camera-tested).** The swap moved into the row
  refresh, as proposed.
  - New hook `hook_rr` at 0x611356e6, the entry of property 275's handler (section 7). Stock bytes checked in the
    decoded firmware: `cf b0 f8 fe f0 92` (`movm [d2,a2,a3],(sp)`, `add -16,sp`, `mov a0,a2`). It jumps to `rr_g`.
  - `rr_g` (section 1's tail, `.ext1`): a gate on section 6's ready bit (SEC_READY & 0x20). Not ready: the stock
    bytes (`rr_st`), then back to 0x611356ec. d0 is free there: the handler clears it before reading it.
  - `rr_go` (`.ext11`): `gr_due` 0 runs the stock bytes only. Else it keeps d1, a0, a1 and MDR, and `rr_set` clears
    `gr_due`, calls `sc_set` on the holder (`gr_cont`) and, for 498, `gr_ref`. Then the stock bytes.
  - `gr_upd` sets `gr_due` = 498 where it called `sc_set`, and 0 when the holder already shows the grid. `gr_end`
    sets it to 456 when the holder shows the grid, else 0. Leaving Picture Mode clears it. The leave path's own
    `sc_set` is unchanged.
  - **Start-up rule:** `gr_due` is 0 from the load and is set only by `gr_upd` / `gr_end`, which run only in Picture
    Mode's screen update. At power-on the hook runs the stock bytes and nothing else. Before section 6 is ready it
    does not read `gr_due` at all.
  - **Re-entrancy and stack (om-emu trace):** every handler hit, `rr_go`, `rr_set` and `sc_set` ran on task 168, the
    key event's. No handler entry between `rr_set` and its return: `sc_set` does not re-enter the handler, and
    `gr_due` is cleared before the call anyway. `sc_set` runs at sp 0x6245c450, 0x40..0x54 bytes shallower than from
    `gr_upd` / `gr_end` (0x6245c410 / 0x6245c3fc).
  - **Draw passes (om-emu, hits at 0x610d88f3 per key):** a stock row move 10. Before the fix, WB -> H&S 14 and
    each later switch 17: two passes. With the fix 7 and 10: one pass, after the refresh.
  - **Screens:** screenshots after WB -> H&S, back, and after fast `down up down up down` / `up` / `down` are byte
    for byte the same before and after the fix.
  - Not shown: om-emu runs the row refresh after every key, so a key that comes before the last key's refresh (a
    scene still due) is analysis only. `gr_upd` and `gr_end` reset `gr_due` from the holder's real scene, so the
    last key wins.
  - `.ext1` is now full, 1744 / 1744 B (+28 B for `rr_g`).
  - Test: `wb-to-highlight-shadow-sets-the-scene-in-the-row-refresh`. Status: emulator only. The owner's camera
    test decides.


### Perf branch on v0.40 alpha: first camera test (2026-11-18; camera-tested)
- Build aef99af on experiment/perf-040 (E1479999.BIN `d816d437…`, GUIDES.BIN `63cbc41e…`). Log:
  "Look at: nothing unusual", 3 photos, 18 shutter events.
- Start-up normal. Film scrolling a little faster than before. #72's reboot does not come back (v0.30.4's fix).
- Borders render right on photos. Crop modes work (shooting, review, playback).
- Not yet checked on this build: the color wheel pages and the live view after a click, the '*' marks, a WB shift
  look, a Hue / Lightness look, burst, self-timer, RAW+JPEG. The one-frame flash fix (ddec3cd) came after this build.
