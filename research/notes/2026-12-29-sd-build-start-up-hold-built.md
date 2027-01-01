---
date: 2026-12-29
status: camera-tested
areas: [start-up]
branch: feature/223-sd-start-up-hold
issues: [223]
---

## SD card start-up hold (#223)

**Camera-tested 2026-12-30, no issues.** Loader package `029c75d5…`, `CORE.BIN` `26bbb905…`. The test covered a second OK-held update
with this build installed, a start with no card, video and S&Q, normal starts, buttons pressed in the dark, and XPan and 21:9 saved.

From `SDLOAD.TXT`, 8 starts with the hold:
- Loader task at 391 ms, all sections in at 600 to 605 ms, Caduceus in at 731 to 1081 ms.
- `CORE.BIN` opened on the first try each time. In 6 starts that was at 604 to 606 ms. In the other 2 the open waited for the card's
  mount, until 928 ms.
- The GUI task did not exist yet at the switch-over (`GUI task 0`), and no wait for the shutter button or the GUI was needed.
- Without the hold, the 7 starts before had Caduceus in at 1411 to 3016 ms.

**The build after the next one works too (2026-12-30).** Loader `966c5260…`, with the faster stock start and the clean-up below.

**The next build failed on the camera (2026-12-30).** Loader `0cc0b414…`, `CORE.BIN` `0387003f…`, with the faster stock start and
the clean-up below. It started with an empty slot. With any card in, with or without Caduceus, the screen and its backlight stayed
off. See "The build that did not start with a card in".

The camera's start-up waits until the card's code is in, so tasks no longer run through code that changes. It continues the draft
on `feature/sd-boot-hold` (design 2, waits that fail open) on top of #273.
[The boot program](2026-12-29-the-boot-program-and-the-ok-held-update.md) runs the OK-held update by itself, so a hold cannot block it.

### How it works (`firmware/sdcard/loader.s`)
- Two flashed hooks: `h_lv` at the start-up task's live view call 0x60215b60, `h_ov` at 0x6021920b in USTART4, before the camera
  hands over to its app. The hook at the end of the fast start (0x60217eab) is gone.
- `h_wait` makes the loader task once section 6 is in, then sleeps 10 ms at a time. It ends when the code is in, 3 s after power-on,
  or after 300 passes. No stock signal is withheld.
- After it has ended without our code, the card code writes nothing: that start stays stock ("too late" in `SDLOAD.TXT`).
- `CORE.BIN` is tried every 50 ms, not every second.
- Loader and `CORE.BIN` have a new ABI number. Old and new files refuse each other, and the camera stays stock. Users must flash the new loader once.
- With `DEBUG.TXT`, the camera's own start-up timeline goes to `SDBOOTn.TXT`.

### Faster stock start without Caduceus (empty slot camera-tested)
- **Empty slot: the hold ends at once.** `h_wait` asks `key_state` (0x601780e5) for key code 0x1506: 0 = a card is in. The stock
  start-up (0x60219b0c) and the card driver's detect (0x608ef868) ask the same way. It reads a copy in RAM, 0xa32da088 bit 4.
  Before the first scan the copy is 0, so the hold goes on. The build that failed read the register itself, 0x98e000b0 bit 31.
- **Card without `CORE.BIN`: the hold ends once the card is mounted.** The card driver sets bit 17 of 0xa33c9c20 near the end of
  its mount and clears it at the start (bit 16 comes too early, in the middle). The first builds took one failed
  open with the bit set as "no such file". That was wrong at some starts: see "Starts without Caduceus after a card change".
- A card the camera cannot mount still waits for the 3 s limit.
- A hold that ends before section 6 is in has no loader task yet. `h_ov` makes it later, so a saved crop still goes back to 4:3.
- `h_st` is now bits: 1 the task was made, 2 the hold is over (4 and 8 came later, see "The camera awake with the switch off"). That makes loader and `CORE.BIN` ABI 3.

### The failed build
Camera, 2026-12-30, all on the failing build. **The cause is not proven.**

| Saved ratio | Card | What happened |
|---|---|---|
| 21:9 in the last log before the flash | in | Black screen, no backlight. No log or record |
| not read | empty slot | Starts. `sl_crx` sets 4:3 when a crop was saved |
| 4:3 | in, all files on it | Starts as stock, Caduceus not in. Seen at 2 starts, probably also at a third |

The loader's record of the last start, read over USB: task made at 383 ms, all sections in at 600 ms, **49 tries to open `CORE.BIN`, all
failed**, state 4 (no file). 49 tries of 50 ms end at about 3 s, so the clock ended the hold. The card was mounted afterwards.
The camera-tested build opened the file at the first try in all 8 logged starts, at 604 to 928 ms.

**Two separate faults are likely:**
1. **The card does not come up during the hold.** Suspect: `h_wait` read the card switch's register 0x98e000b0 every 10 ms. It is in the
   sub-processor's window, which stock drivers use at the same time and wait on with no time limit. It is the only new access to
   hardware in the loader. On the running camera the same read did no harm: 5 with an empty slot, 6 with a card in, over USB.
2. **A stock start with 21:9 saved goes black with a card in.** The crop start-up support (`crop.py` `sd_start_runs`, `SD_START_CODE`)
   was not flashed. Which stock code stops is not known. sdw2 and sdw3 had no support either and started with XPan saved.

**Changed, and camera-tested 2026-12-30, no issues** (loader `966c5260…`, `CORE.BIN` `0387003f…`): the OK-held update from the failing
build, three starts with a card in at 4:3 with Caduceus in, an empty slot, a card in again, and a start with 21:9 saved. All three changes
went in together, so the test does not show which one fixed what:
- `h_wait` asks `key_state` (0x1506), as stock start-up does. The copy it reads, 0xa32da088, was 0x7e with an empty slot and 0x6e with
  a card in (camera).
- The crop start-up support is flashed again, the same bytes as in the camera-tested build.
  `crop-start-live-view-ratio-before-and-after-the-load` fails on the failing build, and no longer skips itself without the support.
- The mounted flag is 0x20000, not 0x10000. Stock sets 0x10000 in the middle of the mount, so a failed open then would have ended the
  hold too early. It was not the cause here: such an end takes one or two tries, not 49.

Putting a card in while a USB debug session was in use stalled the USB connection. The camera itself went on working.

**The limits of the hold do not cover a crash.** The clock and the pass count only end a wait.

### Changed from the draft
- **The hold's code moved to the end of the section-4 tail,** now 0x60a8f600 to 0x60a8f7f0. The section-1 tail is full (1740 of 1744
  bytes). `h_lv` waits for section 4 first with the camera's own wait, 0x60045e52 (`call ..,[d2],8`, d0 the section).
- **OK is read from the pin,** 0x9b880680 bit 4, as the boot program does. `key_state` (0x601780e5) reads a copy in RAM. That copy is
  probably still 0 this early, which means "held", and every start would have been stock.

### Known effects to judge on the camera
- No card: up to 3 s of dark screen in the tested build. See the faster stock start.
- A card that is ready only after 3 s, or a half-press held through the load: that start is stock.
- Black video was seen with the earlier hold builds sdw1 to sdw3, with a build without a hold, and on the official firmware. A full
  camera reset cleared it. It was saved camera state, and what wrote it is not known.

### Read for camera harm
- The start-up task and USTART4 only sleep in the hold. The camera's section loader waits for neither, so there is no deadlock.
- Earlier builds held at the same live view call for up to 4 s without a restart (camera-tested, sdw2, `feature/sd-load-wait`).
  They let go right after the code was in, at 0.76 to 0.83 s, with the picture at about 1.05 s.
- The second place, 0x6021920b, had never been held on a camera before this test.

### Late-start repairs removed (starts camera-tested, see above)
The hold puts the code in before live view and the GUI start, so these had nothing left to do:

| Removed | What it repaired |
|---|---|
| `v41.s` `k_quiet`, `k_poll`, `k_gidle`, `k_wake` | waits for the shutter button and the GUI, and an event to wake the GUI. No wait happened in 8 starts, and no GUI task existed yet |
| `level.s` `hz_remk`, `levelmenu.s` `hzc_rep`'s look at draw time | the level line's timer and boxes made before our hooks |
| `earlyload.s` `el_sd` | film name and viewfinder level after a late load |
| `curve5.inc` `gx_one` | Picture Mode opened before our code |
| `cv_tset`'s first send, `filterrow.s` `cf_blue` | our palette colors sent again |
| `crop.s` `cr_sdr`, and `startup_*` in the debug log's `crop` line | Image Aspect set again |
| `loader.s` second-task guards, the "section 4 not in" path, `sl_crx`'s look for our hook | cases of the old hook at the end of the fast start. `sl_info` is 48 bytes now |

- **Space:** 864 bytes of the section-6 extension in both builds. `CORE.BIN` is 7500 bytes, not 8540.
- **The AF module reads Image Aspect again after a load.** With XPan saved, its settings block holds 16:9 after a late load with
  nothing set again (`crop-saved-kept-after-the-load`, emulator).
- **Kept:** `k_refile` (the settings are filed before any card read), the 60 bytes of crop tables, the crop start-up support (above), `sl_crx`, the #286 band repairs
  (the flashed build needs them), and `caduceus_marks` in `sdcard.py` and `patch.py` (v0.42 and v0.42.1 are rebuilt with them).
- **Tests:** the emulator loads at the first half-press, with the GUI running. The tests of the removed repairs went with them.

### Starts without Caduceus after a card change (fix camera-tested)
Camera, 2026-12-30: with all files on the card, some starts came up as stock. It happened after the card was taken out and put back.
Two failed starts were read over USB.

| | Loader `966c5260…` | Loader `a5689e55…` (tries on, see below) |
|---|---|---|
| Tries to open `CORE.BIN` | 1 | 49, none waited |
| Hold ended | at 0.6 s, by the loader | at 3.0 s, by the clock |
| Start factor (`StFct` in the start-up timeline) | not read | **5**. It is 1 in all 27 logged good starts |

**Cause: the hold and the card's mount waited for each other.**
- Start factor 5 means the card switch woke the camera (0x600705c7 reads it from 0x98e00090 bit 4). The start's event is then
  0x1506, not 12 for the power switch (0xa32d9c98, set at 0x6017a590).
- Stock mounts the card early in USTART3: 0x60219e0f sends the request, 0x62a67c82 = 1. It does so only for the events 12, 0x100,
  0x1223 and 0x1229, and with the power switch on (0x60219cd3).
- For any other event the camera's app asks for the mount, after USTART4. That is where the hold waits. On the failed start
  0x62a67c82 was 0, and the app had still chosen its normal start (0x60369448 = 1).
- A first start with a new battery has event 0x1000001 and the same gap (analysis).

**The first part of the fix, `ev_first` in `loader.s`:** a third hook, at 0x60219e22, where 0x60219e0f reads the event.
- For 0x1506 and 0x1000001 it goes straight to stock's battery check and mount request (0x60219e5e), whatever the power switch
  says. The app takes over an early request whatever the event was (0x6041c33c). The card driver still waits its 740 ms after a
  card was put in (0x608eba23).
- A start that stock will not mount early for is no longer held. Example: the power switch turned off again at once.

**The first version failed on the camera** (loader `ce9052f5…`, 2026-12-30: card out and in, switched on after 10 s). It gave the two
events as 12, so stock still checked the power switch, and it did not hold a start with the switch off. Read over USB after the failed start:
- Start factor 5, event 0x1506, 0x62a67c82 = 0, `h_st` = 3. The camera's app took over at 601 ms, not held.
- `CORE.BIN` was opened at the first try, at 2543 ms. That was too late, so the start stayed stock.
- The app had chosen its normal start (0x60369448 = 1), which it does for this event only with the switch on (0x60aef9e1).
- First reading (analysis): the card put in woke the camera with the switch still off. That was incomplete, as the next failure
  showed: the camera was awake before the card went in.

**The second version failed too** (loader `5ad83da6…`, 2026-12-30, the same steps). It also mounted the card with the switch off. Read over
USB after the failed start:
- `CORE.BIN` never opened, one try. `h_st` was 3 before that try, at 743 ms. The app took over at 598 ms, not held.
- The key queue (0xa32d9cc4) still had the first two changes after power-on: 0x6f, a card in with the switch off, then 0x6e, switched on.
- The app had started in its dark mode (0x60369448 = 8). No restart came between the wake and the switch-on.

A start after a card change also loaded well with this version (`SDBOOT1.TXT`, start factor 5, hooks in at 1712 ms). So the early
mount works when a card is in at the wake.

#### The camera awake with the switch off
**Cause: taking the card out wakes the camera.** The slot is empty then, so the hold ended at once and the start was stock for good.
The camera stayed awake with the screen dark. The card put back and the switch-on went into that same start.

**The fix. Camera-tested 2026-12-30, no issues** (loader `ccedaa67…`, `CORE.BIN` `5fe57b9c…`): card out and in, switched on after 10 s (10
times), right away (5) and after a minute (2), a card put in with the switch on, battery changes, an empty slot, a card without Caduceus, a
half-press at switch-on, video, and the OK-held update. Such a start is `H_DARK` (`h_st` bit 4), decided at `h_ov`: the event is 0x1506 or 0x1000001, the
switch is off, and the hold ended without our code.
- The loader waits for a card with no time limit, and loads as soon as one is mounted. Nothing is drawn yet.
- `ky_pop`, a fourth hook, is in the key task at 0x6017892a, where it takes a change from its queue. The switch-on waits there until our
  code is in, 3 s at most. With an empty slot, or a card without Caduceus, it goes on at once and the start is stock.
- Only a key that goes on with that change counts. The camera can also be set to start by a lever (setting 21057), and that key may be on
  all the time.
- The key task runs before section 4 is loaded, so the hook looks at a word in the section-1 tail (`ky_dark`). It sleeps only in the hold
  region, which the switch-over leaves alone. The queue routine (0x60178e45) takes a lock but does not sleep.
- `h_st` bit 8: live view's start went on without our code. The loader does not touch the card until `h_ov` has decided.
- The card code writes its log only after the switch-on, because the camera may power off before it.

Not covered: a card without Caduceus put in first and swapped for one with it before the switch-on, and a card and the switch in the
same reading of the port. Both start as stock. The first is covered at the next power-off by
[a card put in at the power-off](2026-12-31-sd-build-card-put-in-at-the-power-off.md) (emulator).

**Also changed: one failed open is not enough.** The first failed start took one failed open for "no such file". An open now counts
only when, before it, the driver saw a card (u16 0xa31ff5b4 = 1), no mount ran (u16 0xa33c507c bit 0) and the mounted bit was set.
The loader gives up after 3 such opens in a row. A card without `CORE.BIN` costs about 0.1 s more. Why that open failed with the bit
set is not known.

**Tests:** the four `card-put-in-*` and `new-battery-*` tests, with the switch on and off, and the three `*-is-held` / `*-is-not-held` tests
for the event, `card-taken-out-switched-off-is-a-dark-start`, the `dark-start-*`, `switch-on-*` and `key-task-*` tests, `no-file-on-a-mounted-card-three-tries` and one test per driver word. om-emu runs no start-up tasks, so the mount itself shows
only on the camera. `dark-start-loads`, `dark-start-loads-from-a-card-put-in-later` and four more fail on the second version.
The loader changes: it must be flashed once.

### Diagnostics removed from the card code (ten starts camera-tested)
Only `CORE.BIN` on the card is new here.
- **The load-only mode, its memory test and the switch file `SDFULL.BIN`.** Caduceus now loads without the file, and one left on the
  card does nothing. `patch.py` still writes it for releases up to v0.42.1, whose `CORE.BIN` needs it.
- **The 30 s of "still alive" marks after the switch-over.** The task now sleeps 2 s, writes its log and ends. The step marks stay:
  they show where a failed start stopped.
- **`build_sd.py --skip-crossing-jumps`.**

### Rest of the camera test
2026-12-30, loader `966c5260…`, no issues. A card without `OM3MOD`, a half-press held at switch-on, a video recorded and played back, XPan saved over a restart, the focus points at
XPan and 21:9, the level line, film name, curve page colors, and a Border at viewfinder Styles 1 and 2.
