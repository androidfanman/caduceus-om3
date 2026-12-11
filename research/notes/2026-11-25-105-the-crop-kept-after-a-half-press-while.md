---
date: 2026-11-25
status: emulator
areas: [crop, bugs]
branch: fix/105-xpan-early-half-press
issues: [105]
seq: 250
---

## #105: the crop kept after a half-press while the camera starts, fix105-1 (2026-11-25; emulator + analysis, camera test pending; branch fix/105-xpan-early-half-press)
- **Issue #105 (jirimachovec, v0.40.3):** XPan set, the camera starts in 16:9 for a moment, then XPan; a half-press in
  that moment (or while the camera starts) leaves 16:9 for the rest of the power-on. The owner reproduced it on the
  camera 2026-11-25 (no debug log of it). Branch from `try/v0.41-beta` 27f1553 (rebuilt byte for byte first:
  `af85e312…e98c`).
- **Cause (analysis of crop.s; not proven on the camera):** two paths. (1) cr_el restored the crop at the GUI's first
  state change and armed cr_chk's watch (cr_rch), and cr_hp, at the first shutter event, checked once and cleared it:
  an early half-press ended the watch, and the camera's own later revert to the base (crop83-1's "then 3, set to 6,
  after 6, now 3") went unwatched. (2) A shutter event before the GUI's first state change ran cr_rst there (d0 = 2),
  which never armed the watch, and cr_el then saw cr_on 1 and did nothing: a restore made while the camera's start-up
  still runs, with nothing to catch a revert. Camera logs on hand with a crop (#97's reporter: "checks 13, base back
  at check 0") show no revert, so how often the camera reverts is not known.
- **fix105-1 (crop.s only; no new hook or patch site):**
  - cr_hp: still runs cr_chk at a shutter event while the watch is on, but no longer clears cr_rch. Before the GUI's
    first state change (cr_gtid still 0) it restores nothing: cr_el does it at that state change and arms the watch.
    cr_el now notes cr_gtid before its SECBITS gate (so cr_gtid != 0 means "the GUI's first state change came", even
    when the sections were not all in yet and the restore waits).
  - cr_rst: arms the watch after every restore (a shutter-event one too: the video-boot fallback, or cr_el held back
    by SECBITS).
  - cr_chk: a new stop: the mode dial or photo / movie switch (UI_DIAL halfword, 0xa32d9d0c) differs from the one
    noted when the watch began (`cr_rmd`). Found in om-emu while testing: with the watch outlasting the half-press, a
    live turn to C1 assigned with 16:9 had XPan set in C1 (a custom mode's own base ratio taken for the camera's revert).
    The same gap existed before any half-press in v0.41-beta.
  - The watch now ends at: a GUI state change (a screen opened), a ratio picked through the facade from the GUI task
    (cr_usr), a mode dial / switch move, a ratio that is neither the crop nor its base, or CR_NRE (3) re-sets. It does
    not end by time: it runs on each shooting-screen update (a few loads and compares) for the rest of the power-on
    if none of those come.
- **Size:** .ext12 16 B left (40 before: cr_hp and cr_rst shrank, cr_chk and cr_rst grew, +2 B data). Others unchanged.
- **Tests:** `crop-kept-after-a-half-press-at-start-up` (boot 2: XPan back, half-press, then the base poked back as
  `crop-kept-when-the-camera-puts-the-base-back` does: XPan set again, "set again 1"; v0.41-beta: caught, "629209c2:
  03, not 06"). `crop-custom-mode-ratio-kept-after-start-up` (C1 assigned with 16:9, XPan in P; after start-up and a
  half-press, a live turn to C1 keeps 3; fails on fix105-1 without the dial stop, passes on v0.41-beta). Direct cases in
  `crop-start-up-restore-photo-only`: "half-press while the camera still starts" (cr_gtid 0: cr_rst not run; v0.41-beta:
  caught, ran once with cr_dwh 2) and "keep: 16:9 back, the mode dial turned since" (v0.41-beta: caught). om-emu cannot
  give a shutter event before the GUI's first state change (its commands start after it), hence the direct case.
- **Camera-only:** whether the camera reverts after the restore at all, and when (the log's "base back at check K,
  set again R"); a half-press held from switch-on; start-ups in video with a crop saved.
- **Build** of the commit: E1479999.BIN `21cbb00b…7ed5`, GUIDES.BIN `c8b7bbf1…8b57` (a second clean build matches),
  VERSION "v0.41-b1 fix105-1 (#105: crop after an early half-press)". Package `test-builds/2026-11-25-fix105-1`
  (private folder), go-back v0.41-beta. Suite **166 of 167 pass**; the FAIL is `static:changed-bytes` (21 changed runs
  in 0x61451e40.. and 0x61536af4.. not in tools/test/hooks.json), identical on v0.41-beta's own build: pre-existing,
  not from this branch, left for whoever records v0.41-beta's patch sites (not `--write-hooks`'d here).
  `static:hook-list` passes. Camera test pending.
