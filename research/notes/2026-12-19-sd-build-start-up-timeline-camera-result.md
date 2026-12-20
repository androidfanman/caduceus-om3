---
date: 2026-12-19
status: camera-tested
areas: [start-up, crop]
branch: feature/sd-load-wait
---

## SD card build start-up timeline on the camera (probe sdt1): live view is up at 0.41-0.49 s, Caduceus in at 1.21-1.29 s

Probe and method: `2026-12-19-sd-build-start-up-timeline-probe.md` (CORE.BIN `897841e0…`). The owner's camera ran the crop
SD build cb13 (loader `a2a8a5f1…`, CADUCEUS.BIN `b0cb64a6…`) with the probe's CORE.BIN, XPan saved. 8 starts: 1 at the
rear screen (the first after the flash), 4 at the viewfinder (eye at the viewfinder at switch-on), 3 at the rear
screen. Owner: live view was stretched on both screens. No restart. (The first try left nothing: the camera had stock
1.1 flashed, so the loader never ran.)

**Camera-tested times (ms after power-on):**

| | viewfinder (starts 2-5) | rear screen (1, 6-8) |
|---|---|---|
| "MainStart" (start-up task) | 121 | 121 |
| "Flg-ThroughStart" (live view starts) | 182 | 208 |
| "thr_start!" | 261 | 285 |
| "ThroughComp!!" (live view up) | 409-460 | 491-492 |
| "FastEndCb" (the SD loader's hook) | 630-647 | 653-702 |
| all ten sections in (SDLOAD.TXT) | 779-948 | 794-1005 |
| CORE.BIN opened | 787-954 | 800-1009 |
| Caduceus in ("hooks in") | 1211-1220 | 1240-1294 |

- The picture is up 0.75-0.8 s before Caduceus is in. FastEndCb runs in the camera's start-up flow after live view is
  up (logged with "Flg-RhpTake", after "ThroughComp" and "Flg-2ndChk"). The sections finish 0.6-0.8 s after live view
  started.
- No display switch during any start: "Exch-DispDevice" (0x60216125) never appears. A switch-on at the eye logs
  "OUT-BIEVF3!", "Crrnt dsp EVF?", "DISP-ST3!" and opens the viewfinder directly; the rear screen "OUT-TFT1!",
  "DISP-TFT!". So the stretched XPan of these starts was not a race with a viewfinder switch (crombach's guess on
  #210): the camera's live view was set up for the stock idea of id 6, and the crop's set-again after the load (CADLOG:
  decision 3, set again 1, display 6 at 900 x 332, histogram 0 x 0) did not change the live view's layout.
- The camera's timeline stops at ~0.7 s (last event "MIE", 79-80 events, under the 196 cap), so it does not show
  anything after FastEndCb.
- "DISP17-9!" at every start is not about the crop. The picker at 0x602177b9.. logs "DISP4-3!" / "DISP17-9!" /
  "DISP16-9!" from setting 0xf031 (4 / 9 / other), not from Image Aspect (analysis).

**For the hold (analysis):** holding before "Flg-ThroughStart" until Caduceus is in moves the picture from ~0.45 s to
about 1.5 s (Caduceus in at ~1.25 s, then live view's ~0.3 s): about 1 s slower. The open risks of the probe entry
stand, and two are now sharper: the loader's task is made at FastEndCb, which comes from the start-up flow only after
live view, so a hold would have to make it itself; and the sections finish after live view started, so whether they
keep loading while the start-up task is held is not known (a probe can't show it without a flashed hook).
The other way: Caduceus redoes the live view's set-up after the load (crop session, no start-up hook).
