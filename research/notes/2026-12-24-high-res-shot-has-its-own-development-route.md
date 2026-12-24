---
date: 2026-12-24
status: camera-tested
areas: [halation, borders, shading, stock-reuse]
branch: claude/project-thread-6c80yy
issues: [229]
---

## High Res Shot: the last-stage hook fails on the camera; the photo has its own development route
**Corrected** by `2026-12-24-high-res-shot-glow-before-the-files-are-made.md`: the stage does leave a full-size picture in memory for this job.
- **Camera (owner, 0.42-hr1 = 770dc7e, 2026-12-24): no glow on High Res Shot.** COLOR 1, Halation 5, Wide: three normal photos have
  the glow, two handheld High Res Shots (8160x6120) have none. Log: `photo-passes: photos=3 ... last_stage=0`. Neither `xb_gs`
  nor `sl_run` drew on them. Everything below is analysis (static reading), not seen on the camera.
- **The earlier cause was wrong** (`2026-12-24-high-res-shot-halation-last-stage-hook.md`): a request byte +45 does clear job flag
  0x80000, but such a job never reaches the work-list builder 0x604b8cf7 at all, so no Soft Focus stage is made, first or last.
- **Where it splits:** 0x604b57c6 picks the list. Byte +45 = 0 or 4: the usual builders (0x604b7717 -> 0x604b8cf7 for COLOR).
  Any other value: 0x604bf149, which has a short fixed list for each value (1, 2: 0x604c70f7; 3: 0x604c57cc; 5: 0x604c0fe8;
  6: 0x604c831a; 7: 0x604c832e). None of these reads the effect flags (+12, 0x80 = Soft Focus).
- **High Res Shot is 6, then 7** (0x60555bff with 0x6055a3b4, for sequence types 20 and 22). 0x6055e78d makes the jobs: 6 compares
  the frames (0x604c8c77, up to 8 at a time), 7 develops the merged picture (0x604c98d0). That 7 is the photo's final job rests on
  0x604c9808, which looks for an output larger than 5184x3888. Not proven: that sequence types 20 and 22 are High Res Shot.
- **Why no buffer to draw on:** 0x604c98d0 -> 0x604c9808 -> 0x604c848c is one development pass. For an output larger than 5184x3888
  it writes the JPEG (format 0x1c02) directly, plus a smaller 0x0c02 picture (buffer 0x24053) from which 0x604c8ab2 makes the
  other sizes. The full-size picture is never in memory as pixels, so a CPU pass has nothing to work on.
- **What a fix needs (idea, untested):** for a COLOR job with Halation, Border or Shading: let that pass write 0x0c02 into a
  full-size buffer (100 MB at 8160x6120, 161 MB at 10368x7776), draw there (the big-photo code of 770dc7e), then make the JPEG
  with a second pass, as an Art Effect photo does (0x0c02 -> 0x1c02, stage 0xf005). Open, and only the camera can tell: is there
  memory for the buffer, and does that second pass take a picture wider than 5184. If either fails, the photo is lost.
- **Next:** a build that only logs these jobs (key, +45, +272, +273, output formats and sizes, free memory) and changes no photo.
- **Test gap:** `high-res-shot-last-stage-gets-halation` calls our hook directly, so it could not show that the camera never gets
  there. A test for the new fix must start from the list choice at 0x604b57c6 with +45 = 7.
- **Log build 0.42-hr2:** `main` 2720de8 plus `research/halation/hrs-log-build.patch`, no fix in it. A hook on the call at 0x604b57de
  copies the last 8 combined-photo jobs' values, and the debug log prints them after NOW, newest first (`combined-photo`, `combined-job`; early, as a full log is cut at its end): +45, key, kind, flags,
  class, pool (bytes of the job's memory pool, job+9080), source and each output (format, size, work size). It cannot show
  whether the second pass takes a wide picture.
