---
date: 2026-12-19
status: emulator
areas: [start-up, code-space]
branch: feature/sd-load-wait
---

## SD card build: holding the camera until Caduceus is in needs a hook before live view; probe sdt1 measures the start-up first

Owner, 2026-12-19: "open a new session on slowing down the SD card build". Why: crombach's camera test of the crop SD
build cb13 (#210 review). With XPan saved and a switch-on at the viewfinder, live view came up stretched, flashed 4:3,
then settled on XPan stretched, on most such starts and once at the rear screen. Once the camera restarted by itself.
He proposed that the loader block the screen and buttons until Caduceus is loaded (a slower start).

**How the SD build starts today (from the notes, camera-measured):** the loader's hook at FastEndCb runs at 0.61..0.88 s
after power-on (sl1, 9 starts). Its task waits for all ten sections (0.79..0.95 s), opens CORE.BIN at once, and the card
code switches Caduceus in at 1.20..1.36 s (rc1, 5 starts). crombach's loads finished at 1.5..1.9 s. Then, for a saved
crop, the crop branch's `cr_sdr` sets Image Aspect again (base, then the crop) once all sections are in.

**When the picture comes up (analysis, not measured on the OM-3):** before FastEndCb. On stock the viewfinder shows
the picture with no delay (#124 entry, 2026-11-30). OMKit measured the OM-5 II's own timeline: picture at about 0.6 s,
FastEndCb at about 1.2 s. So on the SD build, live view and the display start in stock code, with the stock idea of
the saved ratio, 0.5..1.5 s before Caduceus is in. Anything Caduceus does to the live view later races with what the
camera is still doing then (the viewfinder / rear screen switch included).

**The camera's start-up task (analysis):** 0x60215aa2. It writes the event "MainStart", waits until 0xa32dd168 is set
(1 ms steps, `0x6004d705`), writes "camone" and "Flg-CamOnE", then loops on an event flag (0x6004cdf8, pattern 511)
and handles each bit in order: 1 "Flg-LensSetupStart" (0x6021607e), 2 "Flg-ThroughStart" (0x6021609c: live view
starts), 4 "Flg-2ndStart", 8 "Flg-2ndChk" (key_state 0x601780e5 with 257 = full press: a shot during start-up),
16 "Flg-2ndEnd", 32 "Flg-TakeFunc" (0x6021616c), 128 "Flg-RhpTake" (0x60ae72ee; the start-up stage 0xa32dd158 = 12,
13), 64 "Flg-EcecEnd", 256 "Exch-DispDevice" (0x60216125: the viewfinder / rear screen switch).
0x60215e10 writes "RhpSetCb" and registers FastEndCb (0x60217eab) and FastRelChkCb (0x60217ee5) through 0x60ae7319 /
0x60ae7354.

**Where a hold would have to go (analysis):** in this task, before "Flg-ThroughStart" runs 0x6021609c, with a timeout.
That is a new flashed hook in the camera's start-up task. The current hook (FastEndCb) is too late. Open questions,
each one a way for the hold to wait for something that never comes, or to restart the camera:
- whether all sections and the card's file system are ready before live view starts, or only after (this task may
  be what lets them go on);
- the task handles every start-up event in turn. Held, it also holds the lens set-up, the shot-during-start-up check
  and the later steps, and other tasks may time out waiting for it;
- the switch-over writes v0.41's code over the loader's own code in the section-1 tail, so the code that waits there
  can't sit in that tail;
- the 5 s switch-over that restarted every cold start (2026-12-12) was never explained; an earlier one (while held) may
  be safer or not.
A mistake in that hook restarts the camera at every switch-on with or without the card. The fix is flashing stock 1.1
(hold OK at switch-on). So, as the brief asked, this goes to the owner before such a build.

**Probe sdt1 (card only, nothing flashed):** the camera keeps a start-up timeline in memory, written by 0x60044f21:
a u16 count at 0xa32dd2e4, records {char name[20]; u32 time} from 0xa32dd2e8, at most 196. The time comes from
0x60023c05 (microseconds since power-on, the counter 0x98900284, the loader's own clock). The OM-5 II has the same table
at 0xa26e1400 (OMKit, camera-read). Event names in the firmware include "MainStart", "Flg-ThroughStart",
"thr_start!", "EYS-START!", "OUT-BIEVF1!", "OUT-TFT1!", "DISP4-3!", "FastEndCb". v41.s `k_boot` (with DEBUG.TXT only)
writes the table to `OM3MOD/SDBOOTn.TXT` 2 s after the switch-over: the first line with the start's number, the
"hooks in" time and the count, then "TIME_MS NAME" per event. The file is always 6144 bytes (the camera's "w" does not
truncate). Read only.
- CORE.BIN `897841e0…` (7676 B). Built from main's v41.s without the change it is `b8d758b8…`, the card's CORE.BIN for
  main and for the crop branch's cb13 SD (v41.s is the same there). So the probe drops into cb13's card, and the
  owner can run crombach's repro with it.
- Emulator: `sdcard41_test.py`, new `start-up-timeline-written` (om-emu keeps no timeline, count 0: the test pokes in
  three events, one with a full 20-byte name and a non-text byte, and checks the file holds exactly those);
  `no-debug-txt-no-sd-log` also checks no SDBOOT1.TXT is written without DEBUG.TXT.
- Package: owner's test-builds `2026-12-19-sd-load-wait-probe-1`.

**What the probe answers:** the time from the picture ("Flg-ThroughStart" / "thr_start!") to "hooks in", which is how
much later the picture would come with a hold; whether the card and sections are ready before live view starts;
and, in the bad XPan starts, where the display switch falls against the crop's set-again.
