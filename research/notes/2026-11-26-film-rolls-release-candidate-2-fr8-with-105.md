---
date: 2026-11-26
status: emulator
areas: [film-rolls, crop, bugs, releases]
issues: [105]
seq: 251
---

## Film Rolls release candidate 2 (fr8) with #105's crop fix (2026-11-26; emulator only, camera test pending)
- **Owner (2026-11-26):** "implement the span fix in this as well": fix105-1 (`fix/105-xpan-early-half-press` c1ffb3f:
  crop.s and its tests; the section above) added to the Film Rolls work, uncommitted, on fr7. rt1 (the Remaining
  Movie Time row, `try/rt1-fix105`) is not in it.
- **Space:** Film Rolls (fr7: .ext12 262136 of 262144) and the fix (+24 B) together ran .ext12 16 B over. ftell and
  fclose (editor.s, self-contained, each ends in `ret`) moved to .ext13 (section 6, as .ext12): .ext12 262096,
  .ext13 81728 of 81920. `static:section-order` passes; no new changed run.
- **Build** `v0.41-fr8 (Film Rolls on the card, #105 crop, candidate)`: E1479999.BIN `08d0afb9…63f8`, GUIDES.BIN
  `91030c54…b94f`, FILMROLL.BIN `1653e467…2785` (new: tied to the firmware), SCREENS.BIN / WINDOW.BIN as fr7. Two clean
  builds match. Suite **195 of 197 pass**; the 2 FAILs as fr7's (`static:hook-list`: .hook_rel 0x60b0cdad and
  .hook_rv 0x610cd5c4, for the owner's review; `static:changed-bytes`: v0.41-beta's own 21 runs).
  `crop-kept-after-a-half-press-at-start-up` caught on fr7's build (`--without`).
