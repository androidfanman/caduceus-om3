---
date: 2026-12-24
status: camera-tested
areas: [borders, halation, crop, stock-reuse, bugs]
branch: feature/border-aspect-214-3b
issues: [214]
---

## The Border and Halation take the photo's own aspect, not Image Aspect (camera-tested)

- **Symptom** (camera, cb10): a RAW shot at XPan and developed to 21:9 in RAW Data Edit had its Border at XPan's edges.
- **Cause:** `cr_bdc` sized the area for the Border from the camera's current Image Aspect (0x629209c2).
  `hr_run` read the same byte to leave out the glow under the Border. Stock ratios were wrong too.
- **Where the photo's own aspect is** (analysis): a u8 in its capture record at +37774 (0x938e).
  - A shot: written at 0x603e7c1f from key 12417.
  - The edits: written at 0x618e4953, then again at 0x618e5827 from key 57185 (function 0x618e580d).
  - The camera computes the photo's sizes from it (from 0x618e24d1) and fills the maker note's AspectRatio
    (+7622 / +7623) in the same record. cb10 read "7 7" there for the RAW developed to 21:9.
- **The way from the job to the record** (analysis): the job S that `xb_gs` gets keeps the still parameters at S+4
  (copied at 0x604b391a). S+4 is a callback, S+8 its context, and the context's +20 the capture record. Two callbacks have
  such a context: 0x60554a65 (set at 0x60553aa9) and 0x605522ea (set at 0x6054f6e1). 0x60554a65 reads context +20 itself.
- **Shading:** not affected. The camera draws its own.
- **Fix:** `xb_gs` hands its job to Halation and the Border in `a1`. `cr_asp` follows the chain from it and returns
  the aspect. For another callback, a missing record or an id outside 1..9 it returns 0 and counts the miss in `pt_na`.
- **When the aspect is not found:** the photo gets no Border, and its glow is drawn everywhere. The debug log shows
  `no_aspect` on the `photo-passes` line, one for each Border or Halation pass. Image Aspect is never used instead: it
  equals the photo's own aspect for a normal shot, so a failed lookup would not show.
- **Can it fail?** (analysis) No photo is known to. 0x604b374b, which copies the still parameters, has 10 callers:
  - 0x60550770, 0x60557e9d, 0x6055e5a8, 0x6055e88a, 0x6055e9e4, 0x60561e8c (builder 0x6054f6bf) and 0x60562264
    (builder 0x60553a8a) set one of the two callbacks.
  - 0x608ab650 sets picture mode key 2, and `xb_gs` works only on key 11.
  - 0x60479daf is live view. 0x6047bcbc (from 0x6046b613 and 0x6046b706) is not traced to its end. `xb_gs` hooks the Soft
    Focus stage of stills only.
  - 0x60554a65 reads through context +20 without a check for 0.
- **Dropped:** the first version (2dbf3830) kept the job in a global, `cr_job`. Two photos' passes can overlap, so one could
  have taken the other's aspect.
- **Same fault, older:** the Border's margins past a crop's cut were in globals too (`cr_mr`, `cr_mp`). `cr_bdc` now returns
  them in `d1`. Found by reading: no photo is known to have shown it.
- **Clean-up in the same branch:** [our Shading pass and dead code](2026-12-25-our-shading-pass-and-dead-block-code-removed.md).
- **Not used:** the job's own aspect copy at S+46 / S+47. Some shooting cases set it to 1 (0x60548a7d).
- **Space:** `.ext12` 127,184 B (40 B more). `.ext13` and `GUIDES.BIN` shrank with the clean-up.
- **Tests** (emulator): 21 tests of the photo passes, Shading row and debug log pass, and so do the static checks and unit tests.
  - These four fail on a build without the fix: `border-area-takes-the-photos-own-aspect`, `photo-passes-get-their-own-photos-job`,
    `border-matches-the-model` and `halation-leaves-out-the-glow-under-the-border`. They use a made-up job.
  - `art-filter-job-takes-no-film-grain` and `grain-stays-with-its-photo-in-a-burst` expected `xb_gs`'s old 44 B frame, now 40 B.
    They now check only that the stack is lower than at the call.
- **Build with the camera test below** (it still used Image Aspect when the aspect was not found): package `aafc0b22a023`, `GUIDES.BIN` `f6511fbc5ccb`. SD card build: `CADUCEUS.BIN` `0d6e433a13e4`, loader `4a92c2f41f50`.
- **Camera test** (2026-12-25, SD card build above, Border 5, sizes measured in the JPEGs): passed, no restart, log "OK no warnings".
  - A RAW shot at XPan and developed to 21:9 (Custom1): 5184 x 2224, the band 166 / 166 / 165 / 166 px (top, bottom, left,
    right; the model gives 166). A RAW developed to 4:3: 291 / 291 / 291 / 292 px (291).
  - Shots at 4:3 (291 px) and XPan (143 px): the band at the edges.
  - 20 photos at XPan with Halation and the Border, most of them in bursts: the same band in all.
  - Film Grain, Shading at both ends, Glow and Clarity each show in a photo.
  - So a real RAW development reaches one of the two callbacks. The log does not say which.
  - The shots do not show that their own aspect was read: Image Aspect gives them the same band.
- **Tests without Image Aspect** (emulator): 46 pass (photo passes, debug log, static checks). The full suite ran on the
  build with the camera test above, before this change (513 pass). These four fail on the build above: `border-area-takes-the-photos-own-aspect`,
  `border-matches-the-model`, `halation-leaves-out-the-glow-under-the-border` and `debug-log-times-the-shutter-events-and-writes`.
- **Build without Image Aspect:** package `e347a8bd2f1e`, `GUIDES.BIN` `3c2172241d78`. SD card build: `CADUCEUS.BIN`
  `b9c036fa8dc6`, the same loader `4a92c2f41f50`.
- **Camera test without Image Aspect** (2026-12-25, SD card build above, XPan, Halation 5): passed, no restart, log "OK no warnings".
  - The log says `photo-passes: photos=17` and `no_aspect=0`. So shots, bursts and RAW developments all give their own aspect.
  - Border 5: a shot and a burst of 5 have 143 / 143 / 144 / 144 px (top, bottom, left, right; the model gives 143). A RAW
    developed to 21:9 has 166 px on all four sides (166).
  - Border 0: a shot, a burst of 5 and a RAW developed to 21:9 have no border.
