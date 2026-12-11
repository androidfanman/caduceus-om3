---
date: 2026-11-15
status: emulator
areas: [custom-modes]
seq: 77
---

## Per-mode settings p1: each custom mode keeps its own copy of everything (2026-11-15; emulator only)

Branch `feature/per-mode-settings-2` (from main v0.29.4; the r4-based first try is kept on `feature/per-mode-settings`).
Owner (2026-11-15): Assign > Set to Cn copies every setting of ours; nothing done in another mode (edits, a film reset,
picks) changes Cn's copy. Plan and earlier findings: `research/per-mode-settings/PLAN.md`.
- **Camera facts (om-emu):** stock firmware: P / A / S / M share one COLOR block, each photo custom mode has its own.
  Video / S&Q at the P position shows the same block as photo P (v0.29.4's movie switch wrote nothing there because
  rc_put had already forced the films into it); movie custom modes have their own. Mode code: P..B 1..5, C1..C5 53..57,
  video / S&Q 10; the photo / movie / S&Q switch's position is the byte 0xa32d9d0d (2 / 1 / 0), next to the dial's.
- **p1 (`ss_*`, end of the custom-mode code, ext12):** six sets (C1..C5, P group), record 'OM3S' at M + 0x3D000
  (11,896 B; M + 0x3C000 is taken by film-rolls and screen-info, which clash with each other there). A set = the looks,
  the four slots (our rows), the camera's 18 values when it was made (diagnostic), and its own EDITS image (every
  film's changes). At a photo dial change (rc_go): the set being left is kept when it holds (P always, Cn on Hold);
  entering a "trusted" set (P, or a Cn with films of its own) loads its EDITS image before cm_go, switches films
  without the camera's 18 settings (`ss_lib`, no manager writes), puts its slots back, and rc_put writes nothing (the
  camera's own per-mode values are right). First entry of a set: made from what is shown (migration: nothing changes
  at the update). Cn without films of its own: as before (rc_put); after Assign > Reset its films as built, no changes.
  Assign > Set copies everything (`ss_asg`); Recall takes Cn's set. Kept at every half-press (`cm_hp`) and on leaving
  Picture Mode (`pm_save` -> `ss_pm`). Video / S&Q: as before, except at the P position with P's slots, where nothing
  is put back (else rc_put overwrote P's own values: found by the video write count).
- **Emulator (p1 vs v0.29.4, same scripts):** the owner's scenario (P: Halation +2, Contrast +1, Assign C1; C2, C3, A,
  S, P, C1; reset the film in P; C1; power-off; C1, P): p1 C1 keeps +2 / +1 throughout and P stays reset; v0.29.4 loses
  C1's values at the P reset and P's Contrast at the power-off. P's later edits and film switches never reach C1.
  Before the first half-press: 4 screens and 99 settings-manager calls identical. Video / S&Q switches in P and C1:
  179 manager writes (v0.29.4 183), none more per switch; P's Contrast kept through video.
- **Assign > Reset is not caught (v0.29.2..v0.29.4 too):** the menu's Reset calls the facade's entry 19 (vtable word
  0x60e574c0, stock 0x60b86aaf) with d0 = the custom mode 0..4 (om-emu trace), not entry 18 with d1 != 0 as cm_rec
  assumed. p1's CADLOG check showed it: after a Reset of C1, entering C1 found 44 camera COLOR values that differed from
  C1's noted ones (the camera's defaults against our films). Hook entry 19 in p2.
- Package p1: `E1479999.BIN` e5dfded3… (VERSION "v0.29.5-dev (per-mode settings, p1)"), go-back v0.29.4 757e2d39….
  Emulator: Hold (C1 keeps its own change over the dial and a power-off; P never shows it); go-back to v0.29.4 starts
  normally with the films and changes of the last mode.
- **Camera (owner, 2026-11-15, p1 e5dfded3…): "It all worked"** (camera-tested): the owner's scenario (Assign C1, other
  modes, a film reset in P: C1 keeps its copy), P keeping its own changes, video, start-up. CADLOG (as reported by the
  main chat): 35 events, saves 1, sets saved 8, 0 differences in Reset custom modes. Not camera-tested: Assign > Reset
  (not handled, see above), every row besides those the owner changed.
- **p2: Assign > Reset** (`cm_rst`, facade entry 19, vtable word 0x60e574c0 -> `cm_xstock` 0x60b86aaf, build.py WORDS):
  cm_rec's clear path (the custom mode loses its films of ours; ss_rst: its set dropped, built from the films at its
  next entry), then the camera's own Reset. Emulator (p2): P Halation +2 / Contrast +1, Assign C1, Reset C1: C1 shows
  the films as built with no changes (all four COLORs; FILM 15 Halation 0, Sharp +1, Contrast 0), at each entry and
  after a power-off; P keeps +2 / +1; 0 differences. The p1 scenario gives p1's results. VERSION "v0.29.5-dev
  (per-mode settings, p2)".
- **Camera (owner, 2026-11-15, p2 27f44762…): "it works"** (camera-tested): Assign > Reset puts the custom mode back to
  the films as built; the p1 scenario still holds. CADLOG (as reported by the main chat): 23 events, saves 1, built from
  the films 1, 0 differences in Reset custom modes.

### v0.29.5: per-mode settings (2026-11-15; camera-tested)
- **Released as v0.29.5** (owner) from `feature/per-mode-settings-2` (p2, 9a92cc1, camera-tested; notes 0820c13).
  VERSION "v0.29.5 (per-mode settings, tested)" (same length as p2's; byte diff: only the name, the code-block tag, the
  built-in GUIDES CRC). `releases/v0.29.5`: patch.json (175 runs, 342,144 bytes), extras as v0.29.4. `patch.py` makes
  01ea3d14….
