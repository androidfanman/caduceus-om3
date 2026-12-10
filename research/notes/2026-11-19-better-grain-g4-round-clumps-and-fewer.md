---
date: 2026-11-19
status: emulator
areas: [grain]
branch: feature/better-grain-g4
seq: 169
---

## Better grain g4: round clumps and fewer repeats (2026-11-19; branch feature/better-grain-g4; emulator only)
- **Owner (2026-11-19): "lets work on better grain"**, after v0.40's chart photos (the section above: square clumps at
  Coarse, repeat peaks 0.04..0.10). Kept: the tile format and levels (1536 x 1536 YCbYCr, Y 48 / Cb, Cr 128, sigma 16,
  seamless, row y + 768 = row y), so xb_c1e's gains / offsets and Film Grain 1..5 are unchanged; no new hook; nothing
  at start-up.
- **Look approved from a Mac preview (owner, 2026-11-19: "Looks good, build it").** The preview (exact model, v0.40 next
  to g4, Fine / Medium / Coarse at 100 % and 300 %; flat grey at Film Grain 5, the public-domain `portrait.jpg` at 3,
  added as xb_c1e intends) is in the private package folder `test-builds/2026-11-19-grain-g4/preview/`. It was made
  with 32-row strips; the build uses 40 (same filters, so the same look; repeats 0.016..0.017 -> 0.017..0.018).
- **Design (model: `research/grain/tile_model.py` `g4_tile` / `g4_full`; measures: `research/grain/g4_measure.py`):**
  - Round filters on uniform random bytes instead of the w x w box, the same both ways: Fine 1 (single pixels, as
    before), Medium 1-3-1, Coarse 1-3-3-1; Cb / Cr at half width and half height as before, Fine and Medium 1, Coarse
    1-3-1. K = round(16 / (73.9 sum h^2) 65536), add = (mid << 16) + 32768 - ((255 (sum h)^2 K) >> 1), value =
    max((K s + add) >> 16, 0). Random bytes per plane row from tg_seed(row, plane) (xorshift32 words; word g = pixels
    4g, 4g + 1, 4g + 2, 4g + 3 from bytes 0, 2, 1, 3, so `x & 0x00ff00ff` and `x >> 8 & 0x00ff00ff` are two pixels each,
    in order). Picked from candidates by neighbour correlation (Medium ~ box 2's 0.5, Coarse ~ box 3's 0.67) and
    look: 1-4-1 / 1-3-1 / 1-2-1 / 1-3-3-1 / 1-2-2-1 / 1-2-3-2-1 (box-like kernels such as 1-2-2-1 and 1-2-3-2-1 keep
    side lobes along the axes).
  - The band: 128 rows (period 128) made that way. Rows 128..767: 16 strips of 40 rows, each 12 blocks of 128 px from
    a random x0 (tg_seed(k, 3)); block j (tg_seed(k << 4 | j, 4)): band rows from sy (even), upside down for half the
    blocks (rows sy + 1 - i, so chroma row pairs stay together), turned sideways by sx (even px). Each block's first
    G groups of 2 px crossfaded from the block before going on (Y per pixel over 2G steps, Cb / Cr per group over G;
    Medium G 2, Coarse 3), each strip's first Bh rows from the strip before going on (Medium 4, Coarse 6; strip 0 from
    the band going on), and at the end rows 0..Bh - 1 from the last strip (the wrap; read from the tile as it is then).
    Weights round(256 cos / sin ((i + 1) 90 / (B + 1) degrees)) as g3. Fine needs no crossfades (white noise). Across
    a 128 MB window edge: all 768 rows the band's way (period 768), rows by tg_put.
- **Model, seed 0x12345678 (another seed the same within 0.01):**

  | | Y mean / sigma | neighbours side / down / diagonal | box mark (axes / diagonals, 0.35..0.45 cycle / px) | repeats: tile / 640 x 640 |
  |---|---|---|---|---|
  | Fine g3 / g4 | 48.0 / 16.0 both | 0 / 0 / 0 both | 0.98 / 1.00 | 0.044 / 0.051 -> 0.007 / 0.014 |
  | Medium g3 / g4 | 47.9 / 16.0 -> 48.0 / 16.0 | 0.50 / 0.50 / 0.25 -> 0.55 / 0.54 / 0.29 | 0.64 / 1.07 | 0.047 / 0.052 -> 0.009 / 0.015 |
  | Coarse g3 / g4 | 47.9 / 16.0 -> 48.0 / 15.95 | 0.67 / 0.66 / 0.44 -> 0.75 / 0.75 / 0.56 | 14.6 / 0.42 | 0.048 / 0.055 -> 0.011 / 0.018 |

  g2c's full tile (no reuse) for comparison: repeats 0.005..0.010 / 0.007..0.013. The box mark >> 1 is the box filter's
  side lobes along the axes (the straight edges the camera photos showed); the round filters have none. Joins
  (Medium / Coarse): the step between neighbouring rows at a strip's crossfade 1.02 / 1.04 x inside (g3 1.03), between
  neighbouring columns at a block join at most 1.04 / 1.05 x inside (2-px weight steps gave 1.10: per-pixel Y weights
  fixed it). Coarse with Bh 4 instead of 6: 1.07 (Y) / 1.10 (chroma), so 6 kept.
- **Firmware (editor.s):** `tg_fill` rewritten (frame 120 -> 40; tr_ld2's call follows) with `tg_bnd` (the band; rings
  of the last T - 1 random rows per plane, `tg_rf` / `tg_gw` fill them), `tg_vt` (vertical sums, T = 1 / 3 / 4, two
  pixels a word), `tg_hy` / `tg_hc` (horizontal, five variants from the macro `TGH`), and in `.ext13` (ext12 is full)
  `tg_str` (strips), `tg_tab` (a strip's 12 blocks), `tg_cmp` (a row: `tg_br`, `tg_cp`, `tg_jn`), `tg_lk` / `tg_ul` /
  `tg_tr`, tables `tg_g4p` and the weights. Kept: tg_seed, tg_put, tg_op, tg_cl, tg_rc, tg_bl. Gone: tg_par, tg_col,
  tg_row, tg_mix, tg_ra, tg_wi, tg_kt, tg_wt. The data after tg_bl needs its `.balign 4` (without it tg_n sat on an odd
  address and om-emu stopped at the first half-press, in lg_sum). Work buffer one malloc of 14,280 B (row 3072, V 3080,
  rings 4608 + 3072, two strip tables, context). Deepest stack tg_fill 40 + tg_str 40 + tg_cmp 56 + tg_cp / tg_jn 44 =
  180 B, or via tg_lk -> tg_op -> hl_open about 148 B (g3: about 240 B). Locks a tile (analysis): Fine 208, Medium 276,
  Coarse 310 (g3 210 / 252 / 294); the longest (estimates from the code): a Coarse crossfaded row ~85 K instructions,
  8 other strip rows ~100 K, both under HL_LOCKN 120 K. Sizes: ext12 261,872 of 262,144 (v0.40 262,016), ext13 74,880
  (73,664): the loader end word 0x60fbe000 -> 0x60fbf000 (the camera's boot copy 4 KB longer, inside the GX4-proven
  reserve). Debug log: "Grain tiles (better grain g4): made N, failed N, last size S (1..3), last time (ms) T, fast N".
  VERSION "v0.40-dev (grain g4)".
- **om-emu** (tg_fill called directly, FLUSH stubbed): every tile equals the model byte for byte: Fine, Medium and
  Coarse the fast way, Medium across an edge (suite test `grain-tile-matches-the-model`, now 4 cases; `--without` the
  v0.40 build: caught, its tg_fill has the old frame and does not come back). Instructions a tile: **Fine 9.5 M,
  Medium 18.7 M, Coarse 24.2 M** (g3 16.3 / 18.5 / 20.7 M); across an edge 49.1 M (g3's fallback 66 M). Suite on
  6816925 (its own build): **112 of 112 pass**.
- Package `test-builds/2026-11-19-grain-g4` (private folder): E1479999.BIN `fbaeec52…5a2a` (a second build of 6816925
  matches) with its GUIDES.BIN `4d3eb8a0…af95`; go-back v0.40 `1e039ee2…1c37` (patch.py --release v0.40) with v0.40's
  GUIDES.BIN `9460bf1a…4b1a`; TEST-STEPS: the chart test at Off / Fine / Medium / Coarse 1, 3, 5, Halation 5 + grain,
  a burst of 10, the log's time line.
- **Fourier spectra (owner asked, 2026-11-19; picture `preview/grain-fourier-v040-vs-new.png` in the package):** Y of
  the model tiles (768 x 768, power, log scale) and of the owner's v0.40 chart photos (mid-grey patch, 512 x 512,
  averaged over 256 x 256 windows). v0.40 Coarse, model and camera alike: dark lines at +-1/3 cycle / px on both axes
  (the box 3's zeros) with bright side lobes beyond: the square clumps and 1 px stripes. v0.40 Medium: the box 2's
  square edge at +-1/2. v0.40 Fine and Medium: fine vertical streaks (the full-width strips' repeats). g4: smooth
  round spectra, no lines or streaks; at Coarse the block joins add 0.002..0.005 % of the power at |f| > 0.4 (a fresh
  band 0.006 %, g3's box side lobes 2.8 %), faint streaks only on the log scale.
- **Faint lines in the first spectra picture were the measurement (owner, 2026-11-19: "I see some very very faint
  ones in medium").** That picture took a 768 x 768 corner of the 1536-wide tile: the cut edge leaks a faint streak
  pattern into the spectrum where the grain's own spectrum is small (the far left / right, strongest at Coarse,
  whose 1-3-3-1 has a zero at the finest detail); filtered numpy random bytes and a tile with no copies at all
  show the same. Taken over the whole tile half (768 x 1536, seamless both ways) there are none; the corrected
  picture replaces the first in the package (`preview/grain-fourier-v040-vs-new.png`): g4 next to fresh noise with
  no copies looks the same at every size. Measured (log spectrum divided by its smooth shape, 4 seeds): the copies
  leave a faint mottle, Medium 0.084 (fresh noise 0.065, v0.40 0.24), slightly elongated along fy (correlation
  over 6 bins 0.043 / 0.024 along fy / fx; fresh about 0, v0.40 0.50 / 0.21). It follows the block shape, not the
  crossfades (joins made in the white noise before the filter, so with no crossfade at all, gave the same numbers):
  40 x 64 px blocks bring it to 0.077 and 0.015 / 0.020 (32 x 64: 0.075, 0.009 / 0.011), repeats down to 0.008 /
  0.011, at an estimated 20..25 % more work for Medium and Coarse (twice the joins). Not built: **owner (2026-11-19):
  "Keep the test build"** (40 x 128 blocks stay).
- **Camera-only:** the time per tile (v0.40 ~270 ms; guess: Fine quicker, Coarse about the same or a little slower),
  the look on photos (no squares, stripes or repeats), Halation with grain, bursts, start-up with the 4 KB longer boot
  copy.
- **g4 against real film (2026-11-19; analysis from the exact filters, not camera photos).** Sources the owner passed
  on: a real-film measurement note (35 mm scans at 4000 dpi on a Coolscan V ED, public domain on Wikimedia Commons,
  user Wiley.andrew.r; lags and power in camera pixels for a 35 mm frame filling 5184 px; power = the 2-D spectrum
  along the sharp scan axis at 1/6, 1/3, ~1/2 cycle / px over the lowest frequencies), Newson, Faraj, Galerne, Delon,
  "Realistic Film Grain Rendering", IPOL 7 (2017) (the open version of their CGF 2017 Boolean-model paper), and
  D. Patrut, "Simple Physically-Based Film Grain Simulation: An Experiment" (2025).
  - Clumps (lag 1 / 2 / 3; power 1/6 / 1/3 / 1/2): Ultramax 400 0.48 0.15 0.05; 0.61 0.24 0.12. Tri-X 400 0.42 0.13
    0.04; 0.63 0.26 0.16. Ektar 100 0.59 0.24 0.11; 0.40 0.13 0.05. **g4 Medium 0.55 0.09 0; 0.66 0.16 0.04: the
    right size, a little too smooth at the finest detail. g4 Coarse 0.75 0.30 0.05; 0.44 0.02 0**: softer than any
    film there. Adding ~20 % (of the variance) single-pixel grain to the clumps: Medium 0.44 0.07 0; 0.67 0.20 0.09,
    Coarse 0.60 0.24 0.04; 0.46 0.04 0.02 (closer to ISO 400 and to Ektar), still round. Fine (white) has no 35 mm
    match at this scale (the note).
  - Colour: real colour grain is strong and mostly blue-yellow (Cb / Y 1.04..1.25, Cr / Y 0.58..0.70: Cr about 0.56
    of Cb), layers close to independent, as fine as the brightness grain. g4 has Cb = Cr and chroma at half height.
  - Tone: real grain peaks at mid-grey and fades in shadows and highlights (the note's Ektar scene; the Boolean
    model's coverage variance u (1 - u)), with bright-leaning specks at mid-grey (skew +0.4..+0.8). **Out of reach
    for the tile:** the texture blend adds it at the same strength in every tone (camera-tested 2026-11-16). Both
    references make the grain from the photo itself (Newson: discs at a density set by the tone, Gaussian 0.8 px,
    2.4 s for a 512 x 512 grey on a parallel CPU; Patrut: a blue-noise texture stepped by the pixel value at 2x2..8x8
    sub-pixels), which needs a pass over the photo (the CPU grain route took ~3 s, 2026-11-05).
  - Strength (the note, model numbers): Film Grain 2 / 3 / 5 at Medium = 10.6 / 15.9 / 23.8 (8-bit), real Ektar 100
    4.5 and Ultramax 400 7.6 (6.5..7.5 in a finished scan): level 1 is about ISO 100 film, 2 about ISO 400.
  - Possible g5 (not built; the owner's call): ~20 % single-pixel grain in Medium and Coarse (a centre-tap boost in
    the band pass), Cr weaker than Cb, chroma at full height. All three only change the band rows (the copies follow).
    The centre-tap boost (same random bytes, 2-D kernel 1-3-1 x 1-3-1 with the centre 9 -> 12..14) gives Medium
    lag 0.46..0.41, power 0.69..0.71 / 0.22..0.26 / 0.09..0.12, still round (axis / diagonal 0.99); Coarse (one
    centre tap 9 -> 17..21) lag 0.65..0.58, power 0.47..0.49 / 0.04..0.06 / 0.01..0.03.
- **g5 preview (2026-11-19; model only, owner: "Make a preview now"):** g4 with the centre tap +4 (Medium, 9 -> 13)
  / +12 (Coarse) and Cr sigma 9 (Cb 16). K = round(sigma / (73.9 sqrt(sum k^2)) 65536) over the 2-D kernel
  (Medium 981, Coarse 515), add from (sum k) = 29 / 76. Exact model (seed 0x12345678, whole tile): Medium lag 0.43
  0.05 0, power 0.61 0.22 0.12 (Ultramax 400 0.48 0.15 0.05; 0.61 0.24 0.12); Coarse 0.58 0.20 0.02; 0.43 0.05 0.03;
  Y 48 / 16, Cb 16, Cr 9; repeats tile / 640 Medium 0.008 / 0.015, Coarse 0.010 / 0.016 (g4 0.009 / 0.015, 0.011 /
  0.018); spectra round with an even floor at the edges, no lines. With no boost and Cr 16 the model equals g4 byte
  for byte. Full-height chroma left out: at Medium / Coarse the colour grain is already about the size of the
  brightness grain (lag 1 about 0.5 / 0.77 against Y 0.55 / 0.75). Pictures in the private test-builds folder.
- **Owner on the g5 preview (2026-11-19): "g5 looks worse. it looks more pixelated again"**; one grain only, compared
  with v0.40.1 (= g4, released). So the single-pixel part (centre-tap boost) is out, whatever the real-film numbers
  say. Next preview: v0.40.1's clumps unchanged (Y and Cb byte for byte) with Cr sigma 9 instead of 16 (less
  red-green colour speckle); pictures in the private test-builds folder; owner's verdict pending.
- **Fourier of the colour-only preview (2026-11-19, owner asked; model + v0.40.1 camera photos):** brightness spectra
  identical to v0.40.1 (Y byte for byte); red-green colour the same shape at about a third of the power (Cr sigma 9).
  Both show, in Coarse's colour only, **faint horizontal bands** (dark at |fy| ~1/4, a small rise at 0.35..0.45
  cycle / px): the colour grain is made at half height and each colour row serves two pixel rows (g1..g4, so
  v0.40.1 too). Camera-confirmed: the OM-3 JPEG is 4:2:2 (chroma full height), and the v0.40.1 chart photos
  (PB194017 / 020 against grain Off PB194011, 40 flat 256 px blocks, red-green high-pass power down the rows over
  |fy| 0.05..0.45) give Coarse 5 1.00 0.64 0.27 0.09 0.04 0.04 0.06 0.05 0.03 against the model's 1.00 0.60 0.25
  0.08 0.03 0.04 0.06 0.06 0.03 (Medium 5 smooth, as the model). Faint (the rise is about 6 % of the coarse colour
  power) but real. Fix if wanted: colour grain at full height with a smooth vertical filter (estimate ~10 % more
  work a tile; the 2-px colour width is the 4:2:2 format's and stays).
- **Colour fix preview (2026-11-19, owner: "just do the fix"; model only, not built):** v0.40.1's brightness byte for
  byte; colour grain made at full height (own random bytes per row, tg_seed(row, 1 / 2) for rows 0..127): Fine /
  Medium vertical 1-1, horizontal 1 (the same spectrum as before, without the 2-row grid); Coarse vertical 1-3-3-1,
  horizontal 1-6-1 (was 1-3-1 at half height); Cb sigma 16, Cr 9. Coarse red-green down the rows (|fy| 0.05..0.45)
  1.00 0.83 0.54 0.32 0.15 0.05 0.01 0.00 0.00 (v0.40.1 1.00 0.57 0.23 0.07 0.03 0.03 0.05 0.06 0.03): **bands gone**.
  Coarse colour lags rows 0.75 0.30, px 0.66 0.32 (the brightness clumps' 0.75 0.30; v0.40.1 colour 0.77 0.55: the
  colour specks a little finer, as real film's). Repeats Cr 0.008..0.012. Pictures (grey, photo, Fourier: brightness,
  blue-yellow, red-green) in the private test-builds folder; owner's verdict pending. Firmware cost (estimate):
  the colour band twice as many rows; Coarse uses the existing 4-tap vertical pass.
- **Cost of the colour fix (estimate from the loops, 2026-11-19; not built):** colour band rows 64 -> 128 a channel;
  tg_vt about 4.5 / 7.75 (a new 2-tap loop) / 10.5 / 12.75 instructions a pixel at 1 / 2 / 3 / 4 taps, tg_h1c 9,
  tg_h3c 16 (1-6-1 about 17). Extra a tile: Fine and Medium +2.0 M, Coarse +3.2 M (om-emu v0.40.1: 9.5 / 18.7 / 24.2
  M). At the camera's v0.40.1 rate (Coarse 322 ms for 24.2 M): Fine ~126 -> ~152 ms, Medium ~248 -> ~274 ms, Coarse
  322 -> ~365 ms (+26 / +26 / +43 ms). Work buffer +1,536 B (Coarse's 3-row colour rings): 15,816 B. Fine and Medium
  had no bands: keeping their colour at half height costs nothing there (only Coarse +43 ms).
