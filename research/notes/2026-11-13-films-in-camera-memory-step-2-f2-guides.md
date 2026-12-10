---
date: 2026-11-13
status: emulator
areas: [films, custom-modes]
seq: 62
---

## Films in camera memory, step 2 (f2): GUIDES / LABELS / TONES built into the firmware (2026-11-13; emulator only)
- **Where:** build.py puts GUIDES.BIN (pictures + code block), LABELS.BIN and TONES.BIN, as built, in the GX4-proven reserve
  after ext12 (0x60f99800..0x60fa26e0 in f2, 36,576 B, 16-aligned) and raises the loader's end word 0x60045e9c to 0x60fa3000
  (GX4: proven to 0x6103f000, camera 2026-11-12). `bf_tab` (editor.s) gets each one's address and size.
- **How:** the camera's file functions are renamed in editor.ld (OS_FOPEN / OS_FCLOSE / OS_FSEEK / OS_FTELL / OS_FREAD);
  `fopen` / `fread` / `fseek` / `ftell` / `fclose` in editor.s are wrappers with the same frames (the stock ones: [],4;
  [d2,d3,a2,a3],24; [d2,d3,a2,a3],20; [d2,a2,a3],16; [d2,a2,a3],16). A read open of "C:\OM3MOD\GUIDES.BIN", "LABELS.BIN"
  or "TONES.BIN" gets a handle on the built-in copy (a pool of 4 {in use, address, size, position}, taken with dispatch
  held); anything else goes to the camera. The code block links its fopen / fread / fclose to the wrappers (build.py
  make_xblock), so its LABELS.BIN read is served too. No caller changed; the card's copies are never read.
- **Debug log:** with a valid block, LOOKS / EDITS / BUNDLES read "not needed (kept in the camera's memory)", or "on the card
  (the camera takes only films it never had)" / "on the card, not used"; they no longer count as a mismatch.
- **Bug found and fixed (f1 code):** ub_chk, ub_bun, ub_put (and f2's vf_new) had frames of 16 with four registers saved,
  so their own calls wrote the return address over a saved register ((0,sp), research/NOTES.md "Picture-mode sliders").
  Harmless for their callers in f1; in f2 it broke lg_chk's row pointer (an fopen of address 0x12f80400, an om-emu trap).
  Now 20. `session_ed1.mjs`: WLIVE=1 prints WATCH hits as they happen (a run that crashes writes no OUT).
- **Emulator (out-f2: E1479999.BIN 1d55d524…):** f1's suite again (first time from the card; a card without films; an edit
  kept; new films taken; an old card ignored; the cards' f1 GUIDES.BIN ignored, the code block still loads); a blank card and
  a card with only DEBUG.TXT: GPTR / XPTR / tg_ptr set from the built-in copies, the three opened at the first half-press
  (rows 0, 1, 2), the Picture Mode screen drawn in full, CADLOG "Card files: all match this firmware".
- Test package for the owner (kept outside the repo): only E1479999.BIN to copy. Camera test pending.
- **Camera, round 1 (owner, 2026-11-13, f2): passed.** (A first attempt still ran f1: the owner had not held OK at power-on;
  f1 kept working, an edit -> generation 4.) After the flash: CADLOG build "v0.29-dev (films in camera f2)", "Card files:
  all match this firmware", LOOKS / EDITS / BUNDLES "not needed (kept in the camera's memory)", "a valid block at power-on:
  yes, generation 4 / Films from: the camera": the block written under f1 survived flashing f2 (our own firmware update keeps
  M's tail). Photos PB132423..25 (FILM 1 Portra 400, photo code: Glow -5, Grain 3 High, ISO 200..800): the grain is plain in a
  1:1 crop of a flat wall and the Glow blooms around a lamp, so the code block runs from the built-in GUIDES.BIN.
- **Camera, round 2 (owner, 2026-11-13, f2): passed, with no OM3MOD folder on the card at all** (removed with the owner's
  OK; backup kept privately). Photos PB132426..29 at ISO 1000: FILM 2 Gold 200 with Glow -5 (the soft bloom around a lamp and
  a window) and FILM 3 Kodachrome 64 with Grain 3 High (flat-tile high-pass texture 10.1 against 1.2 for the Glow frames, the
  grain plain at 1:1). So the films and Extras come from the camera's memory, and the code block, labels and tone pictures
  from the firmware: **any card works.** (No debug log in this round: no DEBUG.TXT on the card.)
- **Camera, new films from a Control Panel export (owner, 2026-11-13, f2): works.** The camera's 20 films loaded into the
  Control Panel (a bank link made from the card's LOOKS.BIN taken in at f1), FILM 15 (one of the owner's own films) Midtones +6 -> +7 with the
  UI's + button, then Export › Single files › LOOKS.BIN ("v0.28 or later"); the file differs from the camera's films only in
  that byte (record 15 +45), its CRC and the selection bytes. On the card (a new OM3MOD with LOOKS.BIN and DEBUG.TXT). Camera:
  the photo PB132430 on FILM 15 has Midtones 7 in its photo code (Shadows 3, Highlights -1, Contrast -1,
  Blacks 3, as exported); the last power-on's CADLOG: "LOOKS.BIN: on the card (the camera takes only films it never had) /
  a valid block at power-on: yes, generation 8 / Films from: the camera" (the set was taken at an earlier power-on, then not
  again). So the whole path works on the camera: Control Panel -> one LOOKS.BIN -> the camera's memory.
