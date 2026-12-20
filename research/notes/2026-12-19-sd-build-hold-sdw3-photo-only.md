---
date: 2026-12-19
status: emulator
areas: [start-up, video]
branch: feature/sd-load-wait
---

## SD hold sdw3: photo only, and held through a held shutter button (after sdw2's video hang)

**sdw2 on the camera (camera-tested, owner, logs `test-builds/2026-12-19-sd-load-wait-2/results-2`):**
- **Video broke.** Black screen in movie mode, a movie stuck at "saving", the camera would not switch off: battery pull.
  Timeline of the movie start (start 10): "Flg-ThroughStart" 208 ms, held, "F10" 824 ms, then "ErrThMovie": the
  live view call (0x6021609c) checks the mode through 0x60216821 and leaves movie live view to another path; that
  path did not come up after the hold. No timeline of a movie start without the hold to compare yet (analysis).
- Start 8 (first after the card went back in): start factor 5, "camoffs" / "camoffe" 181-383 ms, "ErrLePstate", then
  "F10" at 1725 ms straight to "F15" (0xa32dd158 != 1: the start-up task started no live view), the card readable only
  at the 7th try (8.1 s). Not explained; it may be the start the movie hung in (start 9 found it ran 16.6 s).
- **Half-press held at switch-on keeps 16:9** (start 9): the hold let go at HOLD_MAX (4.0 s, "F10" 4003 ms), the body
  waited 4.88 s for the shutter button and put Caduceus in at 6.74 s, after live view was set up.

**sdw3 (emulator only):**
- sl_th reads the photo / movie / S&Q switch byte (UI_PSW 0xa32d9d0d, 2 = photo) and holds only on photo; anything
  else calls the camera's live view start at once, as before the hold (and FastEndCb makes the loader task, as
  before). sl_psw (sl_info +59) = the byte + 1 when the hold was reached; the timeline file's first line prints it.
  Unknown: whether the byte is already set 0.2 s after power-on. If it is not, photo starts are not held either (the
  stretched start comes back, nothing worse); the first line shows it ("3 photo").
- The waiter goes past HOLD_MAX (4 s) only while the body runs (sl_st ST_RUN: it is waiting for a held shutter
  button), up to HOLD_LONG (10 s). Not emulator-testable (the microsecond counter cannot be set); camera only.
- New ncall cases movie-no-hold / s-and-q-no-hold (switch 1 / 3: live view start reached, no heap block, no FLUSH);
  every case checks sl_psw.
