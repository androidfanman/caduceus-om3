---
date: 2026-11-24
status: emulator
areas: [film-rolls, bugs]
branch: feature/film-rolls-card
seq: 240
---

## Film Rolls: hooks from the card, "flash once" (2026-11-24; emulator only, camera test pending; branch feature/film-rolls-card)
Owner: flash once; Film Rolls changed, updated or removed on the SD card only. Design: the flash keeps the loader and
the sockets (FRJ stubs) it already has; any new hook is put in by the card file itself when it loads (OMKit's method,
camera-verified on the OM-5 II, their docs/platform/om5m2/fw1100/system.md and src/platform/om5m2/fw1100/drv.c).
- **OM-3 cache control (analysis):** CHCTR is the halfword at (0x8070): bit 0 I-cache on, bit 1 D-cache on, bit 4
  I-cache invalidate, bit 5 D-cache invalidate (the start-up code at 0x60029bae writes 0x30, then 3). FLUSH 0x60070e69
  cleans and invalidates the D-cache only (and 0x98100000 + 0x400 x cpu, bit 4); no run-time I-cache invalidation in
  the firmware was found, as OMKit found on the OM-5 II. Not needed: a CPU holding the site's line runs the old
  instruction whole until it reloads the line, if the new 5 bytes stay in one 16-byte line.
- **fb_hooks / fb_hook (frblock.s):** for each fb_htab record {site, target, 5 stock bytes, result}: refuse a site whose
  5 bytes cross a 16-byte line (3); under LOCK (0x60075f73) compare the stock bytes through the uncached view (site +
  0x40000000) and refuse a difference (2); write the displacement bytes 1..4, then 0xdc (`jmp (d32,pc)`) last (1).
  Called from fb_init, at the load: the first shutter event, never at start-up.
- **Moved:** .hook_pk (0x610beb1a) left the flash; the card file's fb_tpk is `call rl_key,[d2,a2],16; jmp pk_ret`
  (0x610beb21), the same frame as before (rl_key's (32,sp) is still the handler's (16,sp)). Tests: no card file ->
  0x610beb1a keeps `dd 0e b2 fc ff a0 10`; with it -> `dc ..` and the Playback lock / OK rewind as before; the log's
  "key hook (1 in) 1".
- **Camera-only risks (in the fr6 test steps):** a CPU's stale line until it reloads (the first press may act as stock);
  Film Rolls code runs from the uncached heap (slow fetches, as GUIDES.BIN's block before v0.29: lk7 / lk9 lesson: keep
  hot paths short); rl_shot runs from the card file during a capture (lk6 rebooted with code from the block on the
  S1 / AE path; this is the EXIF fill, called once per photo).
- **D2 (owner, Q3: "turn image review off"): Image Review is setting 19** (om-emu: its screen, shooting menu tab 1,
  "1. Basic Settings/Image Quality", the row under Image Aspect; manager writes at OK: Off 0, 0.3 s 3, 1 s 10, in tenths
  of a second, Auto 255). Card file only: rl_irv at each shutter event (rl_hp, after rl_sync): a roll loaded and 19 not
  0 -> the first value + 1 kept in the record's new u16 RL_IR (+20; record version 2, 24 B) and 19 = 0 through the
  manager (as rl_arms' ISO); no roll and RL_IR set -> 19 put back, RL_IR 0. The roll's record is on the card, so the
  value to put back is too. Test film-roll-image-review-off-during-a-roll (0.3 s set in the menu; Off with a roll;
  back after the rewind). The firmware did not change (fr6 = fr7 byte for byte): only FILMROLL.BIN.
