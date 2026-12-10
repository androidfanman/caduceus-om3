---
date: 2026-11-12
status: analysis
areas: [films]
seq: 59
---

## The 20 films redesigned as signature looks (v7, 2026-11-12; Control Panel preview only so far)
- Owner: "our film sims in the looklab tool just don't look like what they are simulating". In the preview the v6 films
  (graded to reference-photo statistics, 2026-11-11) sat close to the original and to each other: matching averages of
  many photos washed out each film's character (e.g. Portra 400 v6: Contrast +1, Highlights +2, no split, where the film
  is soft). Owner's choices: signature looks; 5 first (Portra 400, Kodachrome 64, CineStill 800T, Velvia 50, Gold 200),
  then all 20 ("Yes, do all 20"); a film may carry its WB mode and Halation where it is known for them.
- `webapp/scripts/films.py` SIGNATURE: a trait recipe per camera film that replaces the recipe and GRADED; new keys
  `bal` (Tone Balance), `halo` (Halation), `wbmode`; split toning in halves (v0.28); Blacks / Whites to ±7. Film / filmLook
  carry tone_balance, halation, film_wb. CineStill 800T: Custom WB 3200 K, Halation 3, teal shadows / warm highlights
  (blue in daylight, true under lamps); CineStill 400D: Halation 2. Our own designs from public descriptions (no LUTs).
  First-pass fixes after the all-20 sheets: Superia's green and Eterna / Vision3's flatness toned down, CineStill 800T's
  greens less cyan (the taxi went olive).
- Sheets (private mockups/films-v7-*): original / v6 / v7 on portrait, meadow, taxi, night street. Not camera-tested;
  not live. The released LOOKS.BIN (v0.27.1's films) is unchanged.
- **Passes against internet references (2026-11-12, owner: "do a few more passes ... compare them to pictures found on
  the internet"):** Wikimedia Commons media search per film (freely licensed photos naming the film; 28-40 per film,
  only 2 for CineStill 400D and 9 for Agfa Ultra; Fuji C200's results are mostly black-and-white scans: not used),
  measured in the browser at 256 px (no files kept): 2 / 50 / 98 % luminance, mean chroma, and the cast of near-neutral
  pixels in shadows / midtones / highlights. The same numbers on our 20 in the preview over the 9 sample photos.
  Different scenes, so each film is compared by how it stands out from the average of the 20 (references vs ours).
  Pass 2: more colour for Portra 400, Gold, Pro 400H, ColorPlus, Superia, Ektachrome, Provia; less for CineStill 800T,
  Ektar, Velvia; blacks less lifted (Portra, Pro 400H, Vision3, Eterna); ColorPlus warmer orange, Gold's midtones
  redder (gm -1 / -2), Superia and Ultramax less green / warm as their references, Velvia cooler, CineStill 800T's teal
  shadows halved. Pass 3: the remaining black / white points and casts. Result (colourfulness vs the average, refs /
  ours): Portra 400 0.96 / 0.86, Gold 1.22 / 1.06, Kodachrome 1.14 / 1.11, CineStill 800T 0.70 / 0.75, Ektar 0.97 /
  1.09, Velvia 1.14 / 1.24, Superia 1.19 / 1.13, Vision3 0.67 / 0.75, Eterna 0.72 / 0.69. The near-neutral cast is a weak
  measure for strongly tinted films (their tinted pixels drop out) and CineStill 800T's references are night scenes
  under lamps while the preview assumes daylight: those two judged by eye. Reference numbers: private folder.
- **Cuban Negative (not a film stock; 2026-11-12):** the popular Fujifilm recipe "Classic Cuban Negative" (by the
  photographer Osan, built on Classic Neg). Ours stays our own design (no recipe settings copied); compared, as the films,
  with the 14 community photos made with it in the Fuji Rumors roundup (measured in the browser, nothing kept): about
  as colourful as the film average, bright whites, cyan-green shadows, slightly warm-pink highlights. v6 had yellow
  highlights and dim whites. New SIGNATURE: olive greens, muted teal blues, orange-leaning reds, honeyed skin, firm
  contrast, Whites +1, split Cyan 1.5 / Red 1 with Tone Balance -1. Measured vs the photos (relative to the 20 films'
  average): colourfulness 0.96 / 0.96, shadow cast -9 / -9 (green), midtone -5 / -4, highlights +4 / +1 (warm).
