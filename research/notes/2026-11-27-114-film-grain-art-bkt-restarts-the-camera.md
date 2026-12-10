---
date: 2026-11-27
status: emulator
areas: [grain, films, bugs]
branch: fix/114-grain-art-bkt-b3
issues: [114]
seq: 258
---

## #114: Film Grain + ART BKT restarts the camera, fix114-1 (2026-11-27; emulator + analysis, camera test pending; branch fix/114-grain-art-bkt-b3, on v0.41-beta3)
- **Report (#114, ourparhelion-collab, v0.40.3):** a film with Film Grain 1 / 3 / 5 and ART BKT (Art Filter
  Bracketing) on: the shutter restarts the camera, nothing saved; JPEG and RAW+JPEG. Grain off, or ART BKT off (their
  Test 5 was a typo, 2026-11-27): fine. **Owner's camera (2026-11-27, v0.41-c5 = v0.41-beta2 + #116, the C5 fix in v0.41-beta3): restarts too**
  (FILM 1 with Film Grain 5 Coarse, A, Drive Single [30], quality [14]). The log is the next power-on's (0 photos):
  Single means the Detail processing anyway, so not the #91 path.
- **Cause (analysis, matches every report):** the firmware makes ART BKT's pictures through the RAW-edit path
  (`EditRaw::startArtBktEdit` / `saveArtBktEdit`), one development per bracketed Art Filter, while the camera's
  picture mode stays the COLOR. Every grain hook checks the job's key (COLOR 11) except **xb_gs** (code block +56,
  editor.s g_sf, the Soft Focus blend setup 0x604be2aa that the Art Filters' own Soft Focus passes use too): it takes
  Grain / Halation / Border / Shading from xb_slot, i.e. setting 63153 (the camera's picture mode), not from the job.
  So an Art Filter's development got our CPU grain (xb_grain, and Halation / Border / Shading if set) on its
  buffers. In normal shooting with an Art Filter the picture mode is that Art Filter, xb_slot answers 0, and nothing
  of ours runs: only ART BKT puts the two together.
- **fix114-1:** xb_gs first checks S+10276 -> job, job+5352 = 11; anything else (or no job) -> the stock setup, as if
  called directly. Code block +16 B (GUIDES.BIN 14,808 of 16,448). No new hook, no flash byte changed except the
  code block in the firmware's built-in GUIDES. COLOR stills keep everything (their job key stays 11 on Grainy Film's
  list too, xb_wl). Behaviour: ART BKT's Art Filter pictures now have no Film Grain / Halation / Border / Shading of
  ours (they never were meant to).
- om-emu: test `art-filter-job-takes-no-film-grain` (xb_gs natively on a fake S, COLOR 1's Grain 5, stopped at the
  stock setup: COLOR job -> our passes, Soft Focus key and no job -> stock) passes; `--without` the v0.41-beta3 build
  (= the release): **caught** (both took our passes). The restart is camera-only (TESTING.md "Past
  regressions").
- **Camera result, fix114-1 (owner, 2026-11-27): still restarts** ("card back in. Still rebooted"; FILM 1 Grain 5,
  A, Drive Single, RAW+JPEG [14]). The log (private `issue-114/owner-fix114-1-2026-11-27/`) is the next power-on's
  (event 4, 0 photos, grain tiles 0): it cannot say how far the shot got. So the xb_gs job check is not the (whole)
  cause; xb_gs on Art Filter jobs was a real gap but not what restarts the camera. Open.
- **Owner's tries on fix114-1 (2026-11-27, camera):** RAW Data Edit of one RAW into Natural, COLOR 1-3 and an Art
  picture mode: all five saved, no restart (the RAW-edit route alone is fine), but the COLOR 1 one (FILM 1, Grain 5) had
  no grain (grain tiles 0; v0.29 gave grain there, 2026-11-14: open, a separate question). ART BKT with Natural +
  Instant Film only, and with COLOR 1 only: no restart; the COLOR 1 frame came out with the camera's own COLOR 1 values
  (no film look, no grain). No Focus Stacking in the restarts.
- **fix114-2 (owner, 2026-11-27: "the films should have film grain ... I'd rather just skip them in art bracketing. go
  ahead and build it"; camera-tested 2026-11-27: no restart):** ART BKT takes no COLOR 1-4.
  - The ART BKT Setting list (Shooting Menu 2 > 3. Bracketing > ART BKT) draws from table 0x61529a18 (48 halfword
    picture-mode codes, Pop Art I 0x19c .. Underwater 0x361; COLOR 1-4 = 0x417..0x41a at rows 36-39), record
    {0x61529a18, 48, next id} at 0x61529fd4 (om-emu: patching only the other copy, 0x60380070 with records 0x6163faf0
    / 0x6163fafc, left the screen as it was). Both tables: the four COLOR codes moved past the end, counts 44 (DATA in
    `firmware/build.py`). om-emu: Monochrome Profile 4 is followed by Color Creator; OK, wrap-around and an all-unticked
    list (the camera allows it on its own) behave; the cursor opens at the top.
  - A tick is setting 35668 at index = the code (the camera's generic indexed store, a word each from 0x62952724; the
    getter 0x6041a1f9 / setter 0x60063431 as the list's wrappers 0x60419834 / 0x6041985a call them) plus, for COLOR 1-4,
    a mirror, setting 63521 index 0..3 (a byte each from 0x62959a43; the menu writes it in the same OK). Clearing 35668
    alone left the screen's ticks (om-emu). `abkt.s` ab_clr (ext6, section 6's tail: static:section-order refused ext8), from lg_pr at each shutter event: a COLOR 1-4 tick
    in either is cleared through the camera's setter; nothing is written when none is ticked.
  - Kept from fix114-1: xb_gs acts only on COLOR jobs.
  - Tests: `art-bkt-color-tick-cleared-at-half-press`, `art-bkt-list-skips-color-profiles` (both beta3 `caught`).
    Whether this stops the restart is the owner's camera test (the trigger itself is still not pinned).
  - **Camera result (owner, 2026-11-27, fix114-2 flashed, E1479999 6ee592ea…): "no restart happens now".** The card
    gained one ORF and three JPEGs from one shot (RAW+JPEG, a three-picture bracket by the look of it; the settings
    were not given). Owner, the same day: COLOR 1-4 are gone from the list, and films with ART BKT off keep their grain
    (camera). Owner: "yes lets add this to the next release".
  - Open, separate: RAW Data Edit of a RAW with FILM 1 (Grain 5) gave no grain (camera, 2026-11-27), while v0.29 did
    (2026-11-14). Not looked into.
