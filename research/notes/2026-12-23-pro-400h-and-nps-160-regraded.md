---
date: 2026-12-23
status: analysis
areas: [films, tone-colour, looklab]
branch: claude/project-thread-dj64af
issues: [205]
stock-index: none
---

## Pro 400H and NPS 160 regraded with the measured color model (camera model, not camera-tested)

- The 15 color-matched films that still use our own grades were checked against their chart references with the
  measured model (`webapp/src/camcolour.ts`, `renderColours`). The references stay outside the repo. Error = mean Lab
  distance over the patches the scan did not clip, exposure difference taken out.
- **Only Pro 400H and NPS 160 are further from their reference than no film at all:** Pro 400H 5.4 (no film 3.8),
  NPS 160 7.9 (no film 6.0).
- **Refit:** Hue, Saturation, Lightness, WB shift, RGB curves and Color Mix together, from zero and from the old
  values, with a cost on every step away from 0. Tone, Contrast, Sharp and split toning are kept.

  | Film | Before | After | After, on patches left out of the fit (6 folds) |
  |---|---|---|---|
  | Pro 400H | 5.4 | 2.6 | 3.5 |
  | NPS 160 | 7.9 | 3.1 | 4.5 |

- The new grades also use far smaller settings.
- **The other 13 are kept.** The same refit lowers their error on the chart, but on left-out patches the result is
  mixed: Portra 800 (3.4 → 2.7), Provia 100F (9.0 → 7.8), Portra 160 and ColorPlus 200 gain a little, Superia 400 and
  Ektachrome E100 stay the same, the other seven get worse. 24 patches are too few for that many settings.
- The owner's own films (`OWNER` in `webapp/scripts/films.py`: Portra 400, Gold 200, Velvia 50, Kodachrome 64,
  CineStill 800T and others) are not touched.
- `webapp/scripts/films.py` `GRADED` and `CURVES_MIX`, `webapp/src/data/om3films.json`. LookLab's tests pass.
- Accepted by the owner from the LookLab before / after previews, without a camera test (2026-12-23).
- **Open:** the tour's film pictures (`research/showcase/mklooks.ts`), the release
  `FILMS.BIN` and `looklab/` still have the old two.
