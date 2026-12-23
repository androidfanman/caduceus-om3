---
date: 2026-12-22
status: camera-tested
areas: [debug-log, performance]
branch: feature/cadlog-history
issues: [202, 85]
---

## Debug log format 2 and CADPREV.TXT (camera-tested)
- **CADPREV.TXT (#202):** the writer task (`lg_wk`) copies `CADLOG.TXT` to `OM3MOD/CADPREV.TXT` once in a power-on (`lg_keep`), before its first write. It fills its buffer with spaces first, so a shorter log of an older version leaves no old bytes. A power-on with no logged event copies nothing. The copy is closed before `CADLOG.TXT` is opened for writing. A copy, not a rename: the notes name no stock rename routine. The 8.3 name is used because no note shows a long name working with the camera's `fopen`.
- **Format 2:** each line is `topic: key=value`, problems are `WARN` lines at the top, and the counters are in `[DIAG]` at the end. A full report used to lose events, since the counters came before them. Now it loses the last counters and says `[END] truncated=yes`. `tools/test/log_format.py` checks every log the emulator tests read.
- **Event times:** `lg_tick` adds up `USCLK` (a 31-bit microsecond counter that counts down and wraps in about 35 minutes) under LOCK, at each event and at each poll of the writer. Whether it counts while the camera sleeps is not known.
- **Less in the shutter's task:** the six card file header reads (`lg_chk`) moved to the writer, so the first log of a power-on says `card-files: match=-`. The fallback that wrote the file from the shutter's task is gone: with no writer task there is no log. The writer does one piece of card work per 100 ms poll, and only with the button up and no new event.
- **Why the text is still built in the shutter's task:** it needs the settings getter (0x60063380), which restarted the camera when called during a capture (v0.24). The writer cannot know when a capture runs.
- **Cost** (om-emu clock, `lg_write` to `lg_ptm`, 8 half-presses at P, unmodified main 4e3261bf against this change): first logged event 1132 to 445 us, later releases about 226 to 182 us, half-presses about 57 to 58 us.
- **Removed:** the Picture Mode button's key, lookup, and last-check lists, and the stack addresses of Halation and the tile builder, with the code that recorded them. Two of the lists were filled at every button press.
- **Tests:** the new `debug-log-*` tests in `research/TESTING.md`. The ones for #202 fail on unmodified main.
- **On the camera (2026-12-23, SD card build, `CADUCEUS.BIN` 329f9baa):** both files follow the format and are 9216 B. After a restart and one half-press, `CADPREV.TXT` held the 177 s session before it, with its last 32 of 45 events. Five photos in Single came about 0.6 s apart with the log on. Building the report took 1.6 ms, at most 3.2 ms. The file writes in the background took 12 to 506 ms. The longest wait at a shutter event was 86 ms, at event 1 (the first loads, 69 to 83 ms in older logs). Each photo logged two half and two rel events.
- A third start had no event in the log, and both files stayed as they were. The loader's log shows the shutter button down while it was still loading, so that press came too early to be logged.
- **Second camera test (2026-12-23, same files):** after a battery pull, `CADPREV.TXT` held the log of the session before the pull. The first event of that session took 181 ms, on a start where the loader also needed a second try to open its card files.
- **After the camera tests:** the Fn lever's lines moved to the top of `[DIAG]`, since a long trace lost its newest events at the end (emulator only). A log built before the card files are checked says so in place of `OK no warnings` (emulator only).
- **Still open on the camera:** event times over a sleep. One 61.5 s gap may be the 1 minute sleep timer plus an untimed sleep of about 5 to 10 s, which would mean `USCLK` stops during a sleep (a guess). In the second test one half-press woke the camera from a longer sleep, and the log does not show that press.
