---
date: 2026-12-19
status: camera-tested
areas: [start-up, code-space]
branch: feature/sd-load-wait
---

## SD hold sdw1 on the camera: it held, no restart, Caduceus in at 0.82-0.89 s; it let go ~0.15 s early (fixed in sdw2)

Build: `2026-12-19-sd-build-hold-sdw1.md` (loader `d3711db6…`, CADUCEUS.BIN `c790b29c…`, main's crop modes, XPan saved).
The owner flashed it and ran the steps: 12 starts logged in SDLOAD.TXT (5 rear screen, 4 viewfinder in the timelines;
the 10 SDBOOT files hold starts 3-12, starts 11 / 12 wrote over 1 / 2), two photos.

**Camera-tested:**
- Every start came up and Caduceus went in at each (SDLOAD.TXT "hooks in"); no restart left a trace (the breadcrumbs of
  start 1 read by start 2: step 12, 82 heartbeats).
- With the start-up task parked, the camera's own start went faster: section 6 ready and the loader task made at
  0.38-0.39 s (was FastEndCb at 0.63-0.70 s), all sections at 0.69 s (was 0.78-1.0 s), Caduceus in at 0.82-0.89 s
  (was 1.21-1.29 s).
- Timeline: "Flg-ThroughStart" at 0.18 / 0.21 s, then the hold; the camera's live view steps ("F10" ... "thr_start!")
  resumed at 0.69 s in most starts (0.83 s once), the picture up ("ThroughComp!!") at 0.89-0.94 s (1.08 s once), was
  0.41-0.49 s. "RhpSetCb" now comes at 0.53 s from another path while the task is held; FastEndCb at 1.15-1.33 s.
- **The bug:** the hold let go at 0.69 s while Caduceus went in at 0.82-0.89 s. The waiter took sl_st 3..10 for "the
  loader ended", but sl_task sets ST_BADHDR (5) the moment CORE.BIN opens (0.69 s) and steps through 6..10 while it
  checks the file. So live view started ~0.15 s before Caduceus was in, on most starts.
- Start 11 (half-press held at switch-on): the card code waited 6.84 s for the shutter button and put Caduceus in at
  9.15 s, with live view running since 0.7 s; the camera did not restart (a late switch-over at 5 s had restarted
  every cold start on 2026-12-12; that build switched over differently, this is one data point).
- CADLOG (last start): crop round 15, tag 0 at start-up, Image Aspect now 3. What the owner saw is in the camera notes.

**sdw2:** the loader writes `sl_over` (+58) where its task ends without Caduceus in; the waiter lets go on it (and on
the second open try, Caduceus in, or 4 s), no longer on sl_st values. New direct-call case `checking-core-bin-waits`
(sl_st 5, not ended: must wait) fails on sdw1 and passes on sdw2.
