---
date: 2026-12-31
status: camera-tested
areas: [start-up, stock-reuse]
branch: feature/films-native
---

## SD card build: card put in at power-off

**Reported (camera, loader `ccedaa67…`):** started with an empty slot, so stock. Switched off, card put in, switched on again quickly:
still stock. After waiting a few seconds before the switch-on, Caduceus loads.

**Cause: the camera took its power-off back.** Read over USB in that session: the start event was the power switch (12), the loader had
ended at 0.9 to 1.0 s with 0 tries (`h_st` 0x0b, `sl_st` 4), and the card was mounted later in the same start. The start was over for the
loader. Why the power-off lasted that long was not measured.

**Where stock does it (analysis):**
- The app's power-off is 0x60b2cbc1. Its last step is 0x60066827: d0 1 = look at the keys, d1 a time, a0 a list of key codes, 0 ends it.
- 0x60066827 waits for Bluetooth, then asks 0x60178998 (a0 the list, `[],4`, d0 0 or the key that is on), twice.
- No key: it stops the card driver and the lens, then cuts the power at 0x6006695d. It never returns.
- A key, such as the switch (12) or a card put in (0x1506): 0x60066966 tells the drivers "taken back" (4) and returns the key. The app
  then goes on in the same start.

**Fix: a fifth hook in `loader.s`, `h_again` at 0x60066966.** It restarts the camera when all three hold:
- this start is over without our code (`h_st` `H_OVER`, and the hook is still there: the switch-over puts stock's bytes back),
- the slot was empty in this start (`ky_empty`, set by `h_wait` and by `ky_pop` when a card is taken out),
- a card is in now (`key_state`).

In every other case stock's two instructions run and nothing changes.

**The restart is stock's:** 0x6007a4c2 sets the watchdog to its shortest time and waits with interrupts off. The camera's crash
handling and its update's "Reboot Soon..." (0x6106bdb4) set the same watchdog. Before it, `h_again` calls stock's card step of the
power-off (0x60046355) and sleeps 100 ms.

**First version, camera (loader `386c5e0a...`): it restarted, but stayed stock.** Read over USB in the new start: event 0x1000002, start
factor 10 (watchdog), `h_st` 3, `ky_empty` 0, app mode 4, `CORE.BIN` opened at the first try at 2.18 s, too late. That event is also the
one after a crash, and the loader leaves such a start stock, so that a crash cannot repeat itself.

**Second version: the restart says what it is.**
- `h_again` puts 0x0cad0000 + the key into the word stock keeps through a power-off, 0x98e00004 (0x60070cd2 writes, 0x60070ce0 reads).
- A sixth hook, `of_mark` at 0x6017a5bc, runs where stock has just found the event and clears that word. With event 0x1000002 and the
  mark it makes the event the key, so the start is an ordinary one for the loader and for stock. A crash has no mark and stays stock.
- It restarts only for a key that also starts the camera: the power switch 12, a card put in 0x1506, 0x100, 0x1223. Stock never
  gives 0x1229 here (0x600668b4 cuts the power for it). The app's list for a normal power-off starts with the switch.

**Does the word survive the restart? Yes, by stock's own use (analysis).**
- The flash guard 0x600217b4 writes 0x98e00038, sets the same watchdog in the same way, and the next start reads it back and
  reports it (0x60045a41, "FLASH_ACCESS_GARD").
- 0x98e00004 is 13 words before it. Stock touches it only in the two routines above, called at 0x6017a59e, 0x6017a5bc and 0x6017a92c.
- The boot program (read on 2026-12-29) has no reference to it.
- If it were lost, the start would be stock, as with the first version.

**Who else sees the difference between a restart and a switch-on (analysis).** The start factor 0x600706a7 stays 10. Its readers: the
log, the sub-processor's reset (0x6007aadf, only for 0, 10 and 11, the same on the first version's restart), and the last power-off's reason
(0x60070d1e, which treats 10 as 1). The event's readers (0x60178578, 7 callers) all run after `of_mark`.

**Read for camera harm**
- `h_again` runs only where the power would have been cut a moment earlier. The app has saved its settings by then.
- `of_mark` runs at every start. It is in section 1 like the routine it is called from, and that section is copied as one
  block before the start-up task's first call into it. It clears the word at every start, as stock does.
- No restart loop: each restart needs a slot that was empty in that start, and a new press of a key.
- The boot program runs at a restart too, so OK held starts the update as at any switch-on.

**Checked (om-emu, direct calls):** `card-put-in-at-the-power-off-restarts` fails on both loaders before. `our-restart-is-a-switch-on`,
`our-restart-by-a-card-is-a-card-start`, `restart-after-a-crash-keeps-its-event`, `switch-on-keeps-its-event`,
`card-put-in-switched-off-restarts`, `card-taken-out-is-noted` and the four `power-off-taken-back-*` tests. om-emu runs neither the
power-off nor the restart. **Camera (loader `2cf322de…`, 2026-12-31): passed.** Caduceus loaded at every start with a card put in,
switched on at once or after 10 s, and quick power cycles with the card left in start as before. The loader needs one flash. `CORE.BIN` and its ABI stay the same.
