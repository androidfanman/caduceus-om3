---
date: 2026-11-19
status: emulator
areas: [grain]
branch: feature/grain-colour
seq: 172
---

## Grain colour g6: full-height colour grain, weaker red-green (2026-11-19; branch feature/grain-colour; emulator only)
- Owner: "Fix all three sizes" (after the colour preview against v0.40.1 and the cost estimate). On top of v0.40.1
  (main 69e3438) plus feature/better-grain-g4's notes (merge 710b5bd). Firmware 811d96d.
- **What changes:** only the colour planes of the grain tile. Brightness = v0.40.1 (g4) byte for byte. Cb / Cr made on
  every band row (g4: every other row, each chroma row serving two pixel rows), chroma row r from tg_seed(r, 1 / 2),
  768 samples, vertical taps on full rows: Fine / Medium 1-1 down, 1 across; Coarse 1-3-3-1 down, 1-6-1 across. Cb
  sigma 16, Cr sigma 9. tg_g4p rows 52 B: + GP_KR / GP_AR (Cr: Fine / Medium 5644 / 6982156, Coarse 290 / 6054976;
  Cb 10033 / 5862961 and 515 / 4218976) and GP_HC (1 or 6). tg_vt: a 2-tap path (one ring slot, no turn); tg_h6c
  replaces tg_h3c; Cb / Cr rings 3 + 3 rows (GW_RC 6 x 768), context 80 B: TG_WORK 15,832 B (pools end at 16,448).
  No new hook, nothing at start-up; ext12 262,000 / 262,144 B, ext13 75,584 B, loader end word unchanged
  (0x60fbf000). VERSION "v0.40.1-gc (grain colour test)" (the Firmware Version page takes 9 letters: "0.40.1-gc").
- **Model:** `tile_model.g6_tile` / `g6_full` (g4_tile takes the band maker); the grain-tile test compares with them.
- **om-emu:** tile = model byte for byte (Fine / Medium / Coarse fast, Medium across an edge). Steps a tile: Fine
  11.4 M, Medium 20.6 M, Coarse 27.6 M, across an edge 60.5 M (v0.40.1: 9.5 / 18.7 / 24.2 / 49.1 M), as estimated.
  At v0.40.1's camera rate (Coarse 322 ms for 24.2 M) about 152 / 274 / 367 ms (analysis). `--without` the v0.40.1
  build (0df560d2…, = the release): caught (all four cases differ).
- **Suite on the 811d96d build: 119 of 119 pass** (exit 0).
- Package `test-builds/2026-11-19-grain-colour/` (private): E1479999.BIN 6577b912…4c55, GUIDES.BIN 5e177bc9…a859;
  go-back v0.40.1 0df560d2…fd41 (patch.py --release v0.40.1) + GUIDES.BIN 5a66b5ca…8fd3; preview pictures.
- **Camera-only:** the time per tile, the look (colour speckle less red-green, no 2-row steps), Halation with grain,
  bursts.
- **Camera result (owner's OM-3, 2026-11-19; camera-tested): "the grain looks good"; but "on fast burst it rebooted
  after about 30 photos. The grain is slower to save."** Files in the private package folder (`camera-results/`:
  PB194040..050 JPG, CADLOG.TXT; never in the repo). On the card: chart test PB194040..049 (040..044 EXIF
  "Sequential; Anti-shock", 045..049 single) and PB194050 (single), RAW+JPEG (image quality [14]); **none of the
  burst's ~30 photos was saved** (nothing after PB194050). Log: build "v0.40.1-gc", written at event 54 with 11 photos
  (so before the burst, or the burst's write never finished), **"Grain tiles (grain colour g6): made 10, failed 0, last
  size 3, last time (ms) 348, fast 10"** (v0.40.1 322: +26 ms, +8 %; the estimate was +45), Halation photo 1052 ms in
  all (v0.40.1 974; pass C 703 against 623). The reboot itself is not in any log.
  - Not known: whether v0.40.1 reboots on the same burst. Its only camera burst was 18 shots (PB194022..039, drive [11]
    Sequential + anti-shock, ~6 per second, RAW+JPEG, Coarse 5): all saved. A ~30-shot fast burst was never tried on
    v0.40.1, so a reboot at the camera's buffer limit may be older than this change (guess). Next: the same burst on
    v0.40.1 (the package's go-back), and on this build with Film Grain Off.
- **Faster tile, same picture (2026-11-19; owner: "make the grain faster so bursts don't reboot"; emulator only).**
  Commit 21e0916; the tile = the model byte for byte (the grain-tile test, unchanged model). om-emu steps a tile: Fine
  8.5 M, Medium 16.5 M, Coarse 22.9 M, Medium across an edge 55.8 M (g6 11.4 / 20.6 / 27.6 / 60.5; v0.40.1 9.5 / 18.7
  / 24.2 / 49.1). Where it came from: the crossfaded strip rows (102 at Coarse, 68 at Medium) are made in the work
  buffer (n in W2 = V's room, free after the band; p in W) and blended once into the tile (no write-then-read-back
  of the tile), tg_bl 4 bytes a turn with K = mid 256 + 128 - mid (c + s) folded in (about 58 K -> 38 K a row);
  tg_cp / tg_rc copy 16 bytes a turn (tg_rc keeps shift 0 only, its one caller); TGH makes two outputs a turn; the
  clamps take one compare in range (TGCL). ext12 261,984 B, ext13 75,904 B (loader end word unchanged). VERSION
  "v0.40.1gc2 (grain colour, faster)". **Suite 119 of 119 pass** (pass recorded on 21e0916). Guess for the camera:
  Coarse about 0.29 s (g6 0.348 s), if time follows the step count.
- Package `test-builds/2026-11-19-grain-colour-faster/` (private): E1479999.BIN 218b018a…e22f, GUIDES.BIN
  9f458270…2b67, go-back v0.40.1; **on the owner's card (2026-11-19, the owner asked; checked by sha256)**. Camera
  question: the same ~30-shot fast burst (drive mode noted), and the log's tile time.
- **Owner (2026-11-19), after the burst test on the faster build: "Ok. That works really well. Let's push that as
  40.2".** The card was not in the reader, so its log and photos were not read for this note (time per tile on the
  camera not recorded). Released as **v0.40.2**: the faster build's sources (21e0916) with `firmware/VERSION`
  "v0.40.2"; E1479999.BIN da59432c…4d7b (`patch.py --release v0.40.2` byte for byte); the shorter name moves the code
  after `lg_ver` in ext13 by 24 bytes, nothing else. LookLab's grain preview: colour planes at full height with the g6
  taps, Cr sigma 9 (vitest 76 pass).
