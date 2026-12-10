---
date: 2026-11-12
status: record
areas: [halation, looklab, releases]
seq: 58
---

## Control Panel after the v0.28 release: recipe codes in Share, Halation note (2026-11-12)
- Owner: "halation doesn't show up" on the live site. Live check: the row is there; the preview changes on Blue hour
  (R +2.5 mean) and Sunset (a little), **not on the default photo (frames) or Night street (paris)**: both are past the
  bright-frame cut-off (>= 24 % of cells with u >= 32), as in the exact model and so on the camera. The preview now
  says so under the row ("Not on this photo: ... try Blue hour") after each render (preview.ts `lastHalation`
  'off' / 'none' / 'done'); the firmware notes for Halation / Tone Balance update live (they only appeared on a
  re-render before), and Tone Balance says when the film has no split tone.
- Owner: the recipe code under Share. `photoCodeOf(look)` = its v0.28 LOOKS.BIN record with split toning in v0.26
  steps + byte 63 (as ex_cd1); `recipeText` = "Caduceus FILM n Name om3.1.<43>". Share (one film) and Share looks (all,
  one line each) show it with Copy. Check: the as-built CineStill 800T code equals the camera's own (photo PB122390,
  pc1); the owner's pc1 photo code pasted into Paste link gives Halation 3, Tone Balance -2, Custom WB 3200 K,
  B/W -2 / +6. vitest 50 pass (round trip test).
- **Halation on the sample night streets (2026-11-12):** the owner saw no glow on "Night street" at 5. Cause: that
  photo (and Brasserie) has 37 % lit cells, past the bright-frame cut-off (24 %), in the exact model too. A dark-frame
  rule was tried in the model and the firmware (frame mean B < 72, scaled by 16 % / the lit share; h7, not
  finished in om-emu: the direct hl_run call hung in this session's harness), then dropped: **owner: the camera's
  halation looks good on real night shots, change only the Control Panel.** The preview alone keeps the glow on dark
  photos (mean cell brightness < 72, full below 60), toned down by the lit share (16 % / lit share): Night street,
  Brasserie, Neon now glow; daylight samples stay off. The preview now differs from the camera on such photos.
