---
date: 2026-12-24
status: camera-tested
areas: [halation, borders, shading, stock-reuse]
branch: claude/project-thread-6c80yy
issues: [229]
---

## High Res Shot: the third try draws nothing; work stopped (owner)
- **Camera (owner, 0.43-t1 = 6aa70de with #250 and #252, 2026-12-24): no glow on High Res Shot.** COLOR 1, Kodachrome 64, Halation 5, Wide.
  The normal photo has the glow; the handheld High Res Shot (8160x5440) of the same lamps has none, in the main picture, its preview or its
  thumbnail. Both saved, no warnings. No tripod shot.
- **Log:** `high-res-shot: jobs=4 drawn=0 last_size=1584x1056`. The hook at 0x604c98ac runs, but the last job's buffer 0x24053 is 1584 wide, exactly the
  size of the preview inside the JPEG. Our code skips pictures under 2560 wide. The sizes of the other three jobs were not logged.
- **So `2026-12-24-high-res-shot-glow-before-the-files-are-made.md` is wrong**, and the earlier reading in
  `2026-12-24-high-res-shot-has-its-own-development-route.md` fits (analysis): 0x604c848c with d0 not 0 writes the big JPEG (0x1c02) directly,
  and 0x24053 is only the small picture beside it. Lowering the width limit would put the glow on the preview only.
- **Film Grain is probably missing too:** a plain dark wall has a spread of 3.40 on the normal photo and 0.02 on the High Res Shot (measured; the
  exposure and the merging differ).
- **Shading, not tested (analysis):** `xb_sh` clears the camera's own Shading at the shot, and our vignette never draws on a High Res Shot, so
  Shading on COLOR 1-4 may be lost there, in v0.42 too. A fix would leave the camera's Shading on for these shots.
- **The one way left, not tried:** let the pass at 0x604c848c write 0x0c02 into a full-size buffer, draw there, then make the JPEG with a second pass.
  Unknown: whether that pass takes a picture wider than 5184. A failure could lose the photo or freeze the camera.
- **Decision (owner, 2026-12-24): stop.** High Res Shot photos stay without Halation, as in v0.42. The code on this branch is not for merging.
