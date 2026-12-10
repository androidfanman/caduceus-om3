---
date: 2026-11-19
status: emulator
areas: [grain, bugs, releases]
branch: try/fix88-grain4
issues: [88]
seq: 170
---

## Combined test: fix #88 + grain g4 (2026-11-19; branch try/fix88-grain4; emulator, on the owner's card)
- Owner: "if possible lets test 88 with the better grain build". `fix/88-film-wb` (1182a7b) and
  `feature/better-grain-g4` (42e7626) merged on main b4b3161; conflicts only VERSION ("v0.40-dev fix88 + grain g4
  (test 1)") and these notes (both sections kept); editor.s merged cleanly.
- cad's check: fix88 cleared earlier (no new hooks, nothing at start-up, stills only; rebuild = its package). Grain g4:
  no new hook or patch site; the tile is made during the still's development as g3; work malloc 14,280 B (cap
  16,448); locks ~85..100 K instructions (estimate, under HL_LOCKN 120 K); loader end word 0x60fbf000, inside the
  GX4-proven reserve (to 0x6103f000, camera-tested 2026-11-12).
- Build: ext11 65,376 / 65,536, ext12 261,904 / 262,144, ext13 75,584 / 81,920. E1479999.BIN `4f7393a5…3ecd`,
  GUIDES.BIN `3b7819e5…70e6`. Suite: **119 of 119 pass** (exit 0, recorded on 58227b4).
- Package `test-builds/2026-11-19-fix88-grain4` (private folder); copied to the owner's card by cad and checked by
  sha256 (2026-11-19). Camera test pending.
- **Camera result, grain (owner's OM-3, 2026-11-19; camera-tested).** Files in the private package folder
  (`camera-results/`: PB194011..4039, CADLOG.TXT; never in the repo). Log: build "v0.40-dev fix88 + grain g4 (test
  1)", "Look at: nothing unusual", **"Grain tiles (better grain g4): made 10, failed 0, last size 3, last time (ms)
  322, fast 10"** (v0.40 about 270 ms), Halation photo 974 ms in all. Chart test PB194011..020 (Off, Fine / Medium /
  Coarse 1, 3, 5, ISO 1000) against the morning's v0.40 set (PB193999..4008), light grey patch 384 x 384:
  - strength and colour noise the same at every setting (Y high-pass std v0.40 / g4: Fine 5 25.2 / 25.2, Medium 5
    24.5 / 24.4, Coarse 5 23.9 / 23.8; chroma 8.4..9.3 both);
  - **square clumps gone:** the box filter's axis side lobes (power at |f| > 0.36 on the axes over the diagonal) Coarse
    1 / 3 / 5 10.1 / 23.9 / 33.4 -> 1.6 / 1.6 / 1.2 (grain Off 1.9..2.0, the camera's own floor); neighbours
    sideways / diagonal Coarse 0.64 / 0.41 -> 0.73 / 0.53 (rounder, a touch bigger);
  - **repeats down to the floor:** the largest autocorrelation peak away from 0, Medium 0.05..0.10 -> 0.03..0.04,
    Coarse 0.06..0.10 -> 0.04 (grain Off 0.03);
  - Halation 5 + Film Grain 5 Coarse on a lamp (PB194021): the orange glow is there; a burst of 18 at Coarse 5
    (PB194022..039): all saved, all grained (high-pass 24.6..25.1). The log's last write was at the burst's
    half-press (event 68, 11 photos), so the burst's own tiles and timing are not in it.
  - The new chart shots' greys are bluer (grey patch RGB 168 / 174 / 194 against 177 / 177 / 174): the camera's own
    Auto WB chose more blue (WB_RBLevels 380 / 818 against 438 / 636, afternoon light); both record WB compensation
    0 0 (exiftool WhiteBalanceBracket), so not the grain (analysis).
- **WB (#88): no photos and no log line for it in this run;** the owner's report on the panel steps is pending.
- **Camera result, #88 (owner's OM-3, 2026-11-19, the owner's report on the WB steps: "All looked right";
  camera-tested by eye, no photos or log for it):** the film's WB compensation in the super control panel, a change
  there kept by the film, and the films' WB after power-off / on as TEST-STEPS 1-5 describe. Not reported separately:
  live view's colour per film, video's WB, the optional new film set (SETS/WB-TEST), photos comparing the shift's
  strength with v0.40, in-camera RAW Data Edit.
- **Fourier transform of the camera photos (owner asked, 2026-11-19; analysis):** Y high-pass (minus a Gaussian 8),
  Hann 256 x 256, power normalised and averaged over the 24 chart patches of each photo; picture
  `camera-results/grain-fourier-v040-vs-g4-camera.jpg` (private package folder). v0.40 Coarse 5: dark lines at
  +-1/3 cycle / px on both axes with bright side lobes beyond (the 3 x 3 box); v0.40 Medium 5 a square outline. The
  new grain: round spectra, Coarse falling off smoothly with no lines or side lobes, Medium round; Fine flat in both
  (single-pixel noise). The dots in the grain-off spectra (both) are the camera's JPEG 8 x 8 blocks.
