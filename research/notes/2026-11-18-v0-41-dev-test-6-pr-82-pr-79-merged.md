---
date: 2026-11-18
status: emulator
areas: [bugs, releases]
issues: [79, 82]
seq: 149
---

## v0.41-dev test 6: PR #82 + PR #79 merged (2026-11-18; emulator only)
- Owner (2026-11-18, after a look at the open PRs): "Yes, both" (#82 and #79 into a v0.41 test build). Merged as their
  authors wrote them: #82 (crombach, 6a18e0a, based on v0.40-alpha) at 073770d, #79 (Bensonson, 42a5beb, based on main
  e32363a) at 18cca79. Text conflicts only (emu_test.py lists and constants, NOTES, hooks.json, VERSION).
- At #82's merge (cad): its new bl_gv pre-check ("some COLOR slot with a Border 1..5?", `add -1; cmp 5; bcs`) read only
  1..5, so black borders (-1..-5) would have lost the live view frame line: now -5..5 but 0 (extb, +5, < 11, != 5).
  The comment first written for it swallowed the `mov 4,d1` after it; static:comment-swallow caught it before the
  build.
- Build `f032d80e…c02c` (a second build matches); static checks all pass (hook_rr from #82 in the list, #79's patch
  site 0x6090199e:2); suite **88 of 88**. Package `test-builds/2026-11-18-v0.41-dev-test6`. Camera test pending.
- **Test 6 camera-tested 2026-11-18** (owner: "this looks good, except turn the shading back to standard so it is as
  quick as normal (the +2, -2)"); log clean; s1 at -5 took 2737 ms. **Test 7** (eaf07c7): XB_SH 0, the camera's own
  Shading at every level (as p1 / p3 ran on the camera); build `94fbd976…2fab` (a second build matches), suite 88 of
  88; package `test-builds/2026-11-18-v0.41-dev-test7`.
- **Test 7 camera-tested 2026-11-18** (owner: "whatever I just flashed on my card is perfect"): log clean (5 photos,
  the Shading pass never ran). On the way the owner asked for the Shading row "back to ... -2 to +2"; om-emu showed the
  row runs -5..+5 on v0.40-alpha as released (rebuilt byte for byte, `fbef591d…`) and on test 7 alike, the camera's own
  range, never changed by Caduceus; the owner then: "sorry I was wrong". Test 7 stays as it is.
