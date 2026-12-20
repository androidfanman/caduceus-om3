---
date: 2026-12-19
status: camera-tested
areas: [start-up, crop]
branch: feature/sd-load-wait
---

## SD hold sdw2 on the camera: live view starts right after Caduceus is in, XPan right at every start, picture at ~1.05 s

Build: sdw2 (`2026-12-19-sd-build-hold-sdw1-camera-result.md`; loader `d09b26e2…`, CADUCEUS.BIN `639ae597…`), main's
crop modes, XPan saved. The owner: 7 starts, 4 at the viewfinder and 3 at the rear screen (timelines), a photo.
Owner: "xpan came up everytime". No restart.

**Camera-tested (ms after power-on):**

| | viewfinder (starts 1-4) | rear screen (5-7) |
|---|---|---|
| live view call reached, the hold starts ("Flg-ThroughStart") | 182 | 208 |
| loader task made by the hold (SDLOAD "hook at") | 336-392 | 384 |
| all sections in | 599-696 | 687 |
| Caduceus in ("hooks in") | 743-826 | 816 |
| the hold lets go (next live view step "F10") | 761-833 | 825 |
| "thr_start!" | 812-879 | 868 |
| picture up ("ThroughComp!!") | 1018-1077 | 1074 |

- The hold now lets go 7-18 ms after Caduceus is in (sdw1: ~0.15 s before it). Live view and its layout are set up
  with Caduceus in.
- The picture comes about 0.6 s later than without the hold (probe sdt1: 0.41-0.49 s), not the 1 s first estimated:
  with the start-up task parked the camera copies its sections sooner and Caduceus is in by ~0.8 s (was 1.21-1.29 s).
- XPan came up right at every start, at both screens (owner). CADLOG (last start): crop round 15, tag 43520006 at
  start-up, Image Aspect 3 set to 6, now 6, kept 74 checks, set again 0: main's crop restore at the GUI's first state
  change now runs with Caduceus in, as in the flashed build.
- Breadcrumbs: each start found the one before it alive 8-27 s (heartbeats), as long as the owner kept it on: power-offs,
  not restarts (the breadcrumb RAM kept its contents over these short power-offs).
- Not tested on sdw2: no card, video, a half-press held at switch-on, a button during the black screen (sdw1: a
  half-press held, Caduceus in at 9.15 s with live view running, no restart).
