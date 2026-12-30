---
date: 2026-12-29
status: camera-tested
areas: [start-up]
branch: fix/sd-gui-wait-task-id
issues: [223]
---

## GUI task id at SD start (fixed)
The wait described here (`k_gidle`) was removed again: the [start-up hold](2026-12-29-sd-build-start-up-hold-built.md) made it unneeded.

- **What was wrong.** Before the hooks go in, `k_gidle` (`firmware/sdcard/v41.s`) checks that the GUI task is not in the
  middle of drawing a page. It looked at task 168 only. Another task there: no wait, and nothing in SDLOAD.TXT.
- **The id differs between starts (camera).** The task log build found GUI code on the stack of task 170 on one start
  and 171 on another, both at the switch-over and both without a wait. 29 of 86 logged starts did wait, so the GUI was
  task 168 there. [An earlier log](2026-11-14-films-at-start-up-from-the-camera-s-memory.md) has it as 170.
- **Why (analysis).** The kernel gives a new task the first free id, searching at 0x60035331. In om-emu it is always 168.
- **The fix.** The camera keeps the GUI's thread object at 0x62b7f898. Its first word is a handle, and the stock lookup
  0x60aee1c8 finds the handle's record, with the task id at +4. `k_gidle` asks it each time. The task's entry must still
  be 0x6119a095. Anything missing: no wait, as before. No search, so the time under the lock hardly changes.
- **A wrong turn.** 0x603692cc holds the event flags' records, with the same layout. The threads' are at 0x603692d8.
- **Test.** `hooks-wait-for-a-page-with-another-gui-task-id` (`sdcard41_test.py`) makes the kernel skip 168 and 169, so the
  GUI is task 170. It fails on the old card code and passes on the new.
- **Camera.** Six starts asked for (untouched, OK twice, MENU twice, a half-press with a photo): no restart, freeze or wrong
  page reported. SDLOAD.TXT holds two of them, one with a wait of 20 ms (stack 1612). It did not say which task id the GUI
  had, so a wait at another id than 168 is shown in om-emu only. SDLOAD.TXT now has "GUI task N", 0 when not found.
- **One restart (camera), on the build with the log changes below.** Six more starts: five without a fault, then the
  camera restarted at a half-press right after switching on. About ten more tries of that start did not repeat it. SDLOAD.TXT
  has no line for it. It fits the task race of #223, but the cause is not proven. The three logged starts say task 168.
- **Files.** Only CORE.BIN changes. The flashed loader and CADUCEUS.BIN are the same bytes.
- **Not solved.** This makes the race of #223 smaller. Tasks on CPUs 1 to 3 are still not looked at, and CPUs 2 and 3
  run some of our hooks.

## SDLOAD.TXT wiped by a failed read (fixed, emulator only)
- **What was wrong.** Each start reads the old text, adds its line and writes the whole file. After three failed reads it
  wrote all the same: its own line, then empty lines over the rest. The next line was "start 1" again.
- **Camera.** The six starts above left "start 1" and "start 2" only, with empty lines after them. A failed read gives that
  file in om-emu. That it is what happened on the camera is a guess.
- **The fix.** The file is there but its text was not read, or it gave no size: `k_wlog` writes nothing. That start's line
  is lost, the others stay. No file at all: written as before.
- **Not the whole story.** In the six starts with the restart, two good starts are missing too, and nothing was wiped.
- **Test.** `an-sd-log-that-cannot-be-read-is-kept` makes the read of the log fail. It fails on the old card code.
