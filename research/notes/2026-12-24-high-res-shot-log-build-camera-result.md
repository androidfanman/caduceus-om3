---
date: 2026-12-24
status: camera-tested
areas: [halation, borders, shading, stock-reuse]
branch: claude/project-thread-6c80yy
issues: [229]
---

## High Res Shot: the log build's camera result, and the memory of the develop job
- **Camera (owner, 0.42-hr2, 2026-12-24):** two handheld High Res Shots (8160x6120, RAW kept) and four normal photos, all saved, no
  warnings. The log has four combined-photo jobs, two for each High Res Shot, all with +45 = 7: first key 2 (Natural), flags 0, then
  key 11 (COLOR), flags 128 (Soft Focus, our Halation). So a High Res Shot is developed by +45 = 7 through 0x604bf149, and the
  COLOR job carries the Halation request. No job with +45 = 6 was seen. No tripod High Res Shot was taken.
- **What the log missed:** source, outputs and pool are all 0, because the hook at 0x604b57de runs while the job is being made. The
  stock code fills them in later (0x6054f8d2 and the per-shot table below). Values must be read from the stage 0x604c98d0 on.
- **Memory (analysis):** 0x60551725 (table entry 0x606e5c9c) sets job+9072 / +9080 for shot types 5 and 8 to a block of 1,222,165,120 bytes.
  Its neighbour 0x605516c4 treats the same two types with +45 = 6 / 7 apart, so this is taken to be the High Res Shot block. In
  0x604c848c an optional scratch buffer (id 0x24059) takes 1,045,250,048 of it, which leaves 176,915,072. The 2 x w x h buffer (id 0x24052)
  needs 100,270,080 at 8192x6120 and 161,243,136 at 10368x7776. So stock already gets a full-size buffer, described as 0x0c02, in this block.
  A two-pass fix can use that same buffer for the pixels; it needs no more memory at its peak than stock.
- **Still open:** whether the second pass (0x0c02 -> 0x1c02, stage 0xf005) takes a picture wider than 5184. No width limit was found
  in the code read so far, which proves nothing. Only a trial on the camera shows it, so a trial build must fall back to the stock pass when
  a step returns an error. A hang would not be caught by that.
