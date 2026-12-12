---
date: 2026-12-11
status: camera-tested
areas: [start-up, code-space]
branch: feature/sd-card-loader
---

## SD-card loader sl1 on the camera: the hook runs at 0.72 s, CORE.BIN runs at 0.96 s; probe 1's line count fails (probe 1b)

Build and design: `2026-12-11-sd-card-loader-probe-1-and-plan.md` (E1479999.BIN `dd17db5c…`, CORE.BIN `791df19c…`).
The owner flashed it on a freshly formatted card and went through the test steps. `OM3MOD/SDPROBE.TXT` held one line:

"Caduceus SD loader probe 1, start 1: hooks 1, first at 719 ms (sections 0x3ff then); all sections at 951 ms;
CORE.BIN opened at 954 ms (try 1); checked at 959 ms; this line at 963 ms; task id 176; tasks too late 0"

- **Camera-tested:** with stock 1.1 + the 764-byte loader, FastEndCb runs once at that start, **0.72 s** after
  power-on, when all ten sections are already in (SECBITS 0x3ff; OMKit sees ~1.2 s on the OM-5 II). The task SLOAD
  (id 176, priority 56) first runs 232 ms later (0.95 s), opens CORE.BIN on the first try (3 ms), reads and checks it
  (5 ms) and calls the body (0.96 s). No second hook, no second task.
- **Probe 1's count is wrong, not the loader:** the file is dated 18:39:08, two seconds before the two photos of the
  "shoot right away" step, so the body ran at that start as well and wrote "start 1" again: reading the old file back
  gave nothing on the camera. Guess: OS_FREAD with a count larger than the file returns nothing on the camera, where
  om-emu returns what is there (the emulator test passed). Film ISO's camera-tested loader takes the size with
  fseek / ftell first. Probe 1b (CORE.BIN `8b11e532…`, the firmware unchanged) does the same and logs the size and
  the bytes read.
- `DCOLYMP/E1479999.BIN` stayed on the card, so the OK-held step most likely flashed the same file again: the OK
  skip is not tested yet.
- Not reported yet: how the starts felt (lag, freeze), viewfinder start, quick off-on, off right after on, sleep.

**Probe 1b on the camera (2026-12-11):** again one line ("start 1 … hooks 1, first at 651 ms; all sections at 808 ms;
CORE.BIN opened at 811 ms (try 1); checked at 813 ms; … file before 0 bytes, read 0"), dated 18:44:48, two seconds
before that session's photos (18:44:50), as probe 1's was (18:39:08 vs 18:39:10). Both tests' one line was written at
the switch-on where the owner shot right away. Open between (A) the body runs at every switch-on but never reads the
old file back, and (B) FastEndCb runs only at some switch-ons. Probe 1c (CORE.BIN `dce2fbf0…`, firmware unchanged)
also writes each start's line to its own `OM3MOD/SDPnnnnn.TXT` (nnnnn = that start's ms) and logs whether the old
file opened, so the count needs no read-back.

**Probe 1c on the camera (2026-12-11):** three plain switch-ons, one with a quick photo, one with OK held: ONE
per-start file (`SDP00808.TXT`, "hooks 1, first at 614 ms (sections 0x1ff then); all sections at 808 ms; CORE.BIN
opened at 813 ms (try 1) … old file opened 0"), dated 20 s before the photos, so written at an earlier switch-on of
the session, not the photo one. So the card code ran at one switch-on of five: (A) is out. All three tests fit "only
the first switch-on after the card was put back in". Open: (H1) later switch-ons wake the camera with its memory
kept (no boot, no FastEndCb; the once flag still set), or (H2) the camera boots but FastEndCb runs only on some
boots. First seen here: section 10 was not yet in when FastEndCb ran (0x1ff), so FastEndCb does not wait for every
section; the task's SECBITS wait matters.

**Two plain switch-ons, card left in (2026-12-12):** probe 1c unchanged, the 1c card as it was. The owner switched on
for 10 s, off, on for 10 s. The card then held `SDPROBE.TXT` with three lines: 1c's "start 1", then **start 2**
(hook at 878 ms, sections 0x3ff; all in at 952 ms; CORE.BIN opened at 1011 ms, try 1; old file opened 1, 263 bytes
read back) and **start 3** (hook at 651 ms; all in at 792 ms; opened at 796 ms; old file opened 1, 533 bytes read
back), and the per-start files `SDP00952.TXT` and `SDP00792.TXT`. So the loader ran at both switch-ons, the second
one too, and both lines stayed on the card: (H2) "FastEndCb runs only at the first start" does not hold for these two,
and the second start found the first one's file, so the camera did start the card code afresh at each of them.
Still open: why only one of 1c's five switch-ons left a line (1c waited 5 s between switch-ons; the gap here was not
noted). Flaw in 1c's per-start names: they are the start's ms (808, 952, 792), close at every start, so two starts can
share a name; the line count in `SDPROBE.TXT` is the count to trust. Next: 1c's sequence again with the same files.

**1c's five switch-ons again (2026-12-12):** same files, same steps as 1c (three plain switch-ons 5 s apart, one with
a quick photo, one with OK held). `SDPROBE.TXT` gained four lines, starts 4 to 7: hook at 649 / 647 / 645 / 641 ms
(sections 0x3ff each time), all in at 790..813 ms, CORE.BIN on the first try, each start reading the file before it
back in full; four new per-start files. Four lines for five switch-ons, the OK-held one skipped. **Camera-tested:
the loader runs once at every switch-on, OK held skips the card**, nine starts out of nine (2026-12-12) with no lag or
odd screen reported. 1c's single line stays unexplained (not seen again); the loader and card code did not change
between the two runs. **Milestone 1 (the loader) is done.** Next: sl2, memory.
