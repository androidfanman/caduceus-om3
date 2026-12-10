---
date: 2026-11-25
status: emulator
areas: [film-rolls, looklab]
seq: 247
---

## Film Rolls: the roll's ISO in the super control panel (2026-11-25; om-emu, camera test pending)
Owner (test 8): "it does lock the iso at 400 but in the super control panel it displays auto 1792"; "Fix ISO display".
- **om-emu:** with a roll the panel's ISO cell was empty (before: "ISO Auto 200"). The panel's own ISO screen (OK on the
  ISO cell, main dial) makes no manager call for 6: each step is facade SetValue(1701, mode 1) -> 0x60bb5473 ->
  0x60aea03c -> the settings core's 0x603f038b(1701, ..). Memory dumps (a scratch copy of the driver with an `mdump:`
  token): picked ISO 500 = 1877 in two neighbouring u16 (0x636fda4e / 0x636fda50, mirrored at 0x6373da4e / ..50 and
  0x63730d38 / 0x63770d38); a roll's manager write of 6 fills only the first. sget: picked ISO 400 -> 6 = 1792 and
  1701 = 1792; a roll -> 6 = 1792, 1701 = 0. So **1701 is the ISO as picked (0 = Auto)**, the panel's source.
- **Fix (fr27, card file only):** rl_i17 writes 1701 through the manager when it differs (rl_arms after its write of 6,
  rl_iset after its check); the log's "ISO put back N (1701: M)". om-emu: the panel shows "ISO 400" with a roll. New test
  film-roll-iso-shown-as-set-in-the-panel (pass on fr27, caught on fr26). 21 Film Rolls tests pass. FILMROLL.BIN
  16,120 B. Camera test 14 pending. Note: after the roll the ISO stays the roll's (as before), now in both.
- **Camera (test 14, fr27): PASS.** Owner: "iso shows 400 now" (the super control panel, a 24 roll in). The log:
  "ISO put back 1 (1701: 1)", "Now: A, .. ISO 400". Card file only.
