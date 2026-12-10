---
date: 2026-11-25
status: emulator
areas: [screen-info, menus]
seq: 252
---

## Screen info rt1: Remaining Movie Time as its own row (2026-11-25; emulator only, camera test pending)
- Owner (2026-11-25): "in the options that allow customising the live view, can we seperate the shots left from the
  amount of video recording time available?" The stock camera has no per-item choice for either in stills (its stills
  Info Settings pages only have histogram, Highlight&Shadow, level gauge, silent); the one choice was our own screen
  info row Remaining Files (item 12), which cleared both fields of var 34: shots left +8 / +9 / +12 and the movie time
  left +16 (s3 left it whole: "no camera string for movie time left alone").
- The two are separate fields of the same buffer (om-emu, v0.41-beta: "803" and "[10:45]" in the top row), so they
  split cleanly. Branch `feature/screen-info-rec-time` (from `try/v0.41-beta` 27f1553): item 17 = **Remaining Movie
  Time** (+16 only), Remaining Files keeps +8 / +9 / +12. Its row comes right after Remaining Files on Camera Info
  Settings > Information 1 / 2 / 3 (SI_K 18, 22 rows a page). The camera's text table (4848 strings) has nothing for
  the movie time left alone ("Clip Recording Time" 2455 is a Clip setting; "Pict. Remaining" 949 and "Remaining Files"
  3382 are the photos), so the row name is our own string ST_RMT 0x7f65 "Remaining Movie Time" through st_get's chain
  (fwver.s fv_chk -> screeninfo.s si_str -> crop.s cr_str).
- Space: .ext12 had 40 B free, the rows need 84 B more; si_tab, si_str and the string moved to .ext4 (section 4's
  tail; read by si_upd in section 6 after the first half-press, and reached only from the string getter's hook in
  section 7: nothing new runs from an early section). Free after: .ext4 272 B, .ext11 240, .ext12 88.
- Old masks: bit 17 is 0 (shown) in every saved record, so a camera that had Remaining Files unticked shows the movie
  time again after this build until Remaining Movie Time is unticked too.
- Emulator (om-emu-new, P, rear Information 1): Remaining Movie Time unticked -> mask 0x00020000, "[10:45]" gone,
  "803" stays; Remaining Files unticked -> 0x00001000, "803" gone, "[10:45]" stays in its place; both kept over a
  power-off. Tests `screen-info-movie-time-row-keeps-shots-left` and `screen-info-remaining-files-keeps-movie-time`:
  pass, both `caught` on v0.41-beta (it unticks Touch screen on row 21; its Remaining Files hides the time too).
- Suite on e6e1691 (om-emu-new): 166 pass, 1 FAIL `static:changed-bytes`, the same 14 lines as v0.41-beta's own
  (its Picture Mode sites, hooks.json not updated yet); no new patch site. Two clean builds: `512d7197…9911`.
- Package `test-builds/2026-11-25-screen-info-rec-time-1` (private): E1479999.BIN `512d7197…9911`, GUIDES.BIN
  `0af2db2d…3d18`; go-backs the Film Rolls test (fr6 `94730fcb…`, GUIDES `85555fb7…`) and v0.41-beta.
- Not shown by om-emu: the viewfinder (screen info stays rear screen only), whether the camera ever draws the movie
  time in stills with other settings (card nearly full, a movie mode on the dial). Camera test pending.
