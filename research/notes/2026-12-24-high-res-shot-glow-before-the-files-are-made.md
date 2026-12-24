---
date: 2026-12-24
status: analysis
areas: [halation, borders, shading, stock-reuse]
branch: claude/project-thread-6c80yy
issues: [229]
---

## High Res Shot: the glow is drawn on the stage's own picture, before the files are made (hook 0x604c98ac)
**Wrong, failed on the camera:** see `2026-12-24-high-res-shot-no-halation-stopped.md`.
Static reading of the stock code, after the log build (`2026-12-24-high-res-shot-log-build-camera-result.md`). Not camera-tested.
- **Corrects two earlier entries:** they said that the +45 = 7 stage writes the big JPEG directly, so no pixels are in memory, and that a
  fix needs a full-size buffer and a second pass of its own. That path (0x604c848c with d0 not 0) is taken only when an output of a JPEG
  format (0x1c02, 0x1c03) is larger than 5184x3888.
- **What the photo's job asks for:** 0x605557ac sorts the outputs, the tallest first. The main picture (0x6055520e, W and H from the request) is asked
  for as pixels, format 0x0c02 (or 0x0ce2), not as a JPEG. So 0x604c9808 finds no big JPEG and calls 0x604c848c with d0 = 0:
  one pass writes one 0x0c02 picture, buffer id 0x24053, at the size of output 0 or 1/7 of the source, whichever is larger. Then 0x604c8ab2 makes every
  output from it (0x604ca20d). The JPEG of the main picture is made later, by code outside this job.
- **So stock already does two passes, at the full width.** The open question about a second pass on a wide picture goes away if this reading is right.
- **The hook:** `mov a3,a0; mov d2,d0; call 0x604c8ab2,[d2,d3,a2,a3],52` at 0x604c98ac (7 bytes) becomes `call g_sl`, same frame. `sl_run`
  (hradius.s) finds buffer 0x24053, lends its record the id 0x1000 that `xb_gs` looks for, runs `xb_gs` (Halation, gentler Shading, Border; no CPU grain),
  puts the id back and goes on to 0x604c8ab2. No memory is added and no stock pass changes. Other jobs (key not 11) and pictures under 2560 wide pass through.
- **Rests on:** output 0 being the main picture. If a smaller output came first, the picture would be about 1600 wide: no glow, the photo as in stock.
  The debug log tells: `high-res-shot: jobs=N drawn=N last_size=WxH`, right after [NOW].
- The last-stage hook at 0x604b928e is removed; that word is stock again. The big-photo drawing code of 770dc7e stays.
