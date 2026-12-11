---
date: 2026-11-21
status: record
areas: [film-rolls]
seq: 238
---

## Film Rolls v2: ON HOLD by the owner (2026-11-21)
Owner: "I'm putting this on hold. It isn't what I need to be focused on at the moment."
- **r2 froze the camera** when Playback was pressed with a roll in (battery pull; log in the private test-builds folder,
  r2's camera-results). Likely cause (analysis; om-emu's playback shows no photo, so not reproduced): rl_vs wrote the
  frames left into GUI var 34 +8 on every screen. **Fix, built but not camera-tested:** rl_vs and rl_upd only with the
  GUI state at 0x0801 (the shooting screen), commit 17e77aa here; test film-roll-number-only-on-the-shooting-screen
  (pass; caught on r2). **r2b** = r2 + that fix on branch `try/film-rolls-r2b` (worktree caduceus-rolls2b, dcac800,
  E1479999 ba03fa07…66f7, GUIDES 7e615a67…99b5): cad's staged start-up check passed; its full suite was stopped by the
  hold; no package made, nothing on the card.
- **r3** (the shutter stop at a roll's end, 5747b42) sits on this branch under the fix; its package
  (2026-11-21-film-rolls-v2-r3) was made before the freeze and has **not** got the fix: do not use it.
- Not checked: whether anything else of ours runs in playback with a roll in (rl_lk, row strings); the playback lock.
- On resume: package r2b (or rebuild r3 on the fix), run the full suite, send to cad.
