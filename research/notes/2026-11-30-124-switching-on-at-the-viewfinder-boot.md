---
date: 2026-11-30
status: camera-tested
areas: [start-up, bugs]
branch: fix/evf-bootloop
issues: [124]
seq: 261
---

## #124: switching on at the viewfinder boot-loops, evfboot-1 (2026-11-30; camera bisection, analysis, emulator; branch fix/evf-bootloop)
- **Camera (owner):** with the eye at the viewfinder at switch-on, v0.41-beta3 and beta4 restart over and over; with
  the rear screen they start. The eye-sensor setting makes no difference. A user reported it on stock too; the owner's
  camera (each version about 5 switch-ons at the viewfinder): **stock 1.1 starts; v0.40.3 starts; v0.41-beta starts;
  beta4 loops with or without the FILMROLL folder; v0.41-beta + #105 + rt1 (try/rt1-fix105) loops; v0.41-beta +
  #105 alone (fix105-1, c1ffb3f) loops.** So #105's fix105-1 (in v0.41-beta2 and later) brought it in.
- **Cause (analysis; not seen in om-emu):** fix105-1 moved cr_el's `call get_tid` (cr_gtid, the GUI task) above its
  SECBITS gate. cr_el runs at every GUI state change while cr_on is 0, which on a camera with no crop saved is every
  one; so get_tid now ran at the GUI's first state changes while sections 8..10 were still being copied, against the
  start-up rule. get_tid (0x6003193e, section 1) reads the current task's control block through the CPU's kernel
  table; how that fails on the camera at that moment is not known. With no crop saved, the rest of #105 does nothing
  (cr_rst never runs, cr_rch stays 0), so this was the only start-up change. A switch-on at the viewfinder presumably
  reaches the GUI's first state change sooner (the camera opens the EVF directly), inside the copy of 8..10.
- Not the cause, checked: the hook list (only hook_rv / hook_rel new, in beta2, both doing the stock instructions
  until Film Rolls loads; no stock branch into their 7 bytes; isCtrlReleaseEnable takes no a0), the loader end words
  (beta3 = v0.40.3), `static:section-order` extended to hooks in sections 6 and 7 (only hook_pu -> gd_set, behind
  PVAL), stock writes into the section-6 extension during an om-emu viewfinder boot (only get_tid's own store).
- **evfboot-1 (crop.s only):** get_tid back after the gate, as v0.41-beta. Same size; the VERSION the same length as
  beta4's, so the code layout is beta4's (only cr_el's 28 bytes, VERSION and the build tags differ). Also noted:
  cr_gtid starts at 0xffff, so #105's "still starting" check in cr_hp (cr_gtid 0) never holds a restore back; its
  behaviour is beta4's either way (left as it is: a change there is the owner's call).
- **Test** `crop-start-up-calls-nothing-before-all-sections` (direct: cr_el as gx_map calls it, SECBITS 0x7f /
  0x1ff / 0x3ff, no crop saved): get_tid 0 / 0 / 1 calls. Caught on beta4's build; passes on v0.41-beta's (the right
  order there). om-emu cannot boot into it (TESTING.md, Past regressions).

### #124 correction: only the first viewfinder switch-on after a flash (2026-11-30; camera)
- **The cause above is wrong.** A control test put v0.41-beta back on the card: it looped, where the same build had
  started fine that morning; stock 1.1 then started fine again. A diagnostic (experiment/evf-early-load-dial
  ac8d3b8: no early load with the dial at A) looped once in P on its first switch-on and never again, in P or A.
  Owner: "It seems to only loop after a fresh flash then doesnt loop anymore."
- So the loop is the **first switch-on at the viewfinder after flashing a new firmware**, once; an off / on ends it.
  Every camera test of the day began with a fresh flash, so the version-by-version bisection measured nothing.
  Seen after flashes (owner, 2026-11-30): stock 1.1 twice, no loop; v0.40.3 and v0.41-beta flashed right after stock,
  no loop; every build flashed over one of ours (beta4, rt1+fix105, fix105-1, evfboot-1, v0.41-beta, evfdiag-1), a
  loop. Whether ours over ours is the pattern, and why, is not known (analysis / guess).
- evfboot-1 (get_tid after the gate) is harmless and keeps the start-up rule, but it is **not** a fix for #124. Its
  test `crop-start-up-calls-nothing-before-all-sections` stands on its own (start-up rule), not as #124's.

### #124: a long time off loops too (2026-11-30, evening; camera)
- **Owner, on v0.41-beta4 (framing-lines-3), with no flash:** the camera sat off for about two hours. Then it was
  switched on with the eye at the viewfinder, and it looped. So a flash is not the trigger. What a flash and a long time
  off have in common (analysis / guess): it is the first switch-on after the camera has been fully powered down. A
  short off / on right after a loop has never looped.
- Correction to the list above: that morning v0.41-beta was flashed over v0.40.3 (ours), not over stock, and did not
  loop. So "ours over ours" did not hold either.
- Two guesses, both unproven:
  - (a) Start-up after a full power-down is slower, or runs in a different order. Something of ours at start-up then
    lands where the viewfinder's own start-up needs the GUI task. The rear screen leaves more room. The candidate is
    v0.30's early load: el_go runs at the GUI's first state change and spends 46..96 ms on the GUI task, taking the
    films from memory, not from the card.
  - (b) RAM kept over a short off and lost over a long one or a flash: a value or code of ours read at start-up
    before it is set would be stale but good after a short off, and wrong after a full power-down. static:section-order
    (hooks) found no such path.
- Next, with no flash: take the battery out for about a minute, then switch on at the eye in P. If that loops, it is
  a quick way to reproduce the loop, and the early load can be tested against it: evfdiag-1 (no early load in A),
  battery out, then A at the eye vs P at the eye.
- **Battery-out test (owner, 2026-11-30): no loop.** beta4: camera off, battery out about a minute, back in, P, switched
  on at the eye: started normally. So a full power-down by itself does not bring the loop. That makes guess (b), RAM
  lost over a long off, less likely, since a minute without a battery loses RAM as well. What a flash and two hours off
  share and a battery pull lacks is not known. It could be time off, the camera cooling down, or chance (one try each).
- **Repeatable trigger (owner, 2026-11-30, beta4):** switch on with the eye at the viewfinder, then switch off again
  before the viewfinder shows the picture. The next switch-on at the eye loops. This fits everything seen so far:
  a flash, or a long time off, can follow a start that was cut short. A battery pull after a normal start does not.
  Guess (analysis): the camera saves its settings memory (M) at power-off. A switch-off part-way through the start-up
  may save something half-set (the camera's own, or ours: v0.30's early load el_go / el_pre runs at the GUI's first
  state change and changes RAM settings and the films block). The next viewfinder start then reads it. Not known
  whether stock does the same: the next test is stock 1.1 with this trigger.
- Correction: since 12:30 that day the card ran **v0.41-f125** (v0.41-beta4 + the #125 CURVES.BIN fix, put on for
  the #125 test), not beta4. So the two-hours-off loop, the battery-out test and the repeatable trigger were on f125.
  The #125 change only acts at the first half-press, so they count for beta4 as well (analysis).
- **Stock 1.1 with the trigger (owner, 2026-11-30): started fine, and the trigger could not be done.** On stock the
  viewfinder shows the picture with no delay after switch-on, so there is no black screen to switch off in. On ours
  (v0.41-f125) there is a black viewfinder long enough to switch off in. So **our firmware makes the viewfinder start
  later** (a start-up lag, against the start-up rule). That black window is what the trigger needs. Which release
  brought the delay, and what in it, is not known yet. Next: v0.40.3 with the trigger (is the black window there?).
- **v0.40.3 with the trigger (owner, 2026-11-30): black viewfinder after switch-on, and the loop.** So the delay and
  the loop are older than v0.41. That fits the trigger being found only now, not a new bug. Main suspect (analysis):
  v0.30's early load, which runs on the GUI task before the shooting screen draws. Next: evfdiag-1 (beta4 + no early
  load with the dial at A), with the trigger in A and in P.
- **evfdiag-1 with the trigger (owner, 2026-11-30): no loop in A or in P.** In P evfdiag-1 runs the same start-up
  code as beta4. The films block check (ub_chk: magic, version, length, CRC) does not depend on the build, so the
  early load runs in P as on f125. So the trigger does not loop every time. A guess: it depends on exactly when in the
  black window the switch-off lands.
- evfdiag-1 detail (owner): the black viewfinder was there in **both A and P**. A has no early load (el_go returns
  before ub_chk), so **the early load is not the black window**.
- om-emu cannot time the start-up: its lab time to the shooting screen is the same to the nanosecond for stock,
  v0.40.3 and beta4 (3121573457 ns, EVF). It does not run the section loader (S-SECLOADED).
- Section loader (stock, analysis): sections 1..10 per the table at 0x60029b28 {RAM start, source, flag} and the end
  words in 0x60045e6c's switch; sizes 2.01 / 3.53 / 0.81 / 2.52 / 0.01 / 4.64 / 6.34 / 1.34 / 1.71 / 0.69 MB (23.6 MB).
  Ours: section 6's end 0x60f49800 -> 0x6103f000 (+982 KiB, +4 % of the copy). The GUI's section 7 comes after it.
- **Probe s6load-1** (camera test pending): stock 1.1 + only that end word (3 bytes; E1479999 3a167a0c…6737). It
  answers whether the bigger load alone makes the viewfinder late. Made by a small script (stock + the word, checksums
  redone), kept with the package in the owner's private test-builds folder.
- **Probe s6load-1 camera result (owner, 2026-11-30): black viewfinder at switch-on.** Stock code, only section 6
  loaded to 0x6103f000: the black screen is there, as on ours. So **the bigger start-up copy of section 6 alone
  makes the viewfinder start late** (camera-tested); our start-up code is not needed for it. The copy runs before the
  GUI's section 7, so every byte of the extension delays the first picture. That delay is the window the #124 trigger
  needs (switch off in it, then the next viewfinder start can loop: v0.40.3, f125; not every time).
  The next step: load less at switch-on.
- **Probe s6load-2 camera result (owner, 2026-11-30):** stock + section 6 loaded to 0x60fdd000 (+590 KiB, our code
  size without the two big work areas): **about half a second of black viewfinder, "better"** than s6load-1
  (+982 KiB). The trigger could not make it loop (a few tries; the loop is not every time, so this is weak). So the
  delay grows with the copied size, and 590 KiB still shows.
- What the copied range holds (Firmware Space audit of v0.41-beta3, 2026-11-27): about 373 KB of real content (code,
  pictures, tables). The other ~590 KB is scratch RAM that our code writes before it reads: the Halation Radius work
  area (364 KB), CV_WRK (37 KB) and zero-filled buffers inside ext11..15 (~190 KB, dg_b0 128 KB the largest). The
  history: v0.40.2 copied ~470 KiB extra (end word 0x60fbf000). Halation Radius raised it to 0x6101d000, and fix99-4
  to 0x6103f000.
- **Fix direction (analysis):** copy only the real content at switch-on. Scratch RAM moves above the end word, into
  section 6's own gap, which the camera does not touch when it is not loaded (GX3: gap sums unchanged). Step 1: move
  HR_WRK and CV_WRK above ext13..15, which gives 590 KiB as in s6load-2. Step 2: the zero-filled buffers as well, to
  about 380 KB. Each step needs the emulator suite, then camera tests of halation photos, the curve page and the
  Picture Mode diagrams.

### #124 fix: evfboot-2, section 6 loads only real content (2026-11-30; emulator + analysis, camera test pending)
- **What changed.** Section 6's loaded end (loader word 0x60045e9c) goes from 0x6103f000 to **0x60fbd000**: the
  start-up copy of our extension shrinks from 982 KiB to 462 KiB (v0.40.2 had ~470 KiB). No code changed. Three
  scratch areas left the loaded range, and the code sections moved down to close the gaps:

  | | v0.41-beta4 | evfboot-2 |
  |---|---|---|
  | .ext11 | 0x60f49800..0x60f59800 | the same |
  | .ext12 | 0x60f59800..0x60f99800 (256 KiB, the 2 x 64 KiB diagram buffers dg_b0 inside) | 0x60f59800..0x60f79800 (128 KiB) |
  | built-in GUIDES / LABELS / TONES | 0x60f99800..0x60fa2f50 | 0x60f79800..0x60f82f50 |
  | CV_WRK (curve page work area, 36 KiB) | 0x60fa3000, loaded | 0x60fdd000, **not loaded** |
  | .ext13 | 0x60fac000..0x60fc0000 | 0x60f83000..0x60f97000 |
  | .ext14 | 0x60fc0000..0x60fc4000 | 0x60f97000..0x60f9b000 |
  | HR_WRK..HR_END (Halation Radius, 356 KiB) | 0x60fc4000..0x6101d000, loaded | 0x60fe6000..0x6103f000, **not loaded** |
  | .ext15 | 0x6101d000..0x6103f000 | 0x60f9b000..0x60fbd000 |
  | dg_b0 (diagram buffers, 128 KiB) | in .ext12, loaded | 0x60fbd000..0x60fdd000, **not loaded** |
  | loader end word | 0x6103f000 | 0x60fbd000 |

  build.py's `SCRATCH` checks the three areas lie back to back from the end word to 0x6103f000 and are free (0xFF) in
  the image. Free space is as before (.ext12 48 B).
- **Why the scratch RAM is safe there (analysis).** It is the same RAM we already use (inside the GX4-proven
  range); the only difference is that the start-up copy no longer writes 0xFF over it. The camera does not touch that
  RAM when it is not loaded (GX3: 0x60f99800..0x6103f000 unloaded, gap sums unchanged over a camera run). After a
  power-on it holds what the last run left, or anything after a battery change, so nothing may read it before writing
  it. hr_run zeroes Ef / Qf / E6 before use (E6B and the list are written first). hr_busy is in .ext14, loaded. The
  curve drawing fills CW_XR, CW_LO / CW_HI, the row and the stream before reading. CW_SU / CW_SS are packed before the
  locked write. dg_get writes a diagram buffer before the camera draws it, and its bookkeeping (dg_rok, dg_bs ...)
  stays in .ext12, loaded.
- **om-emu** (loaded-ranges mode: what the boot does not load holds 0xA5, where beta4's loaded areas held 0xFF):
  32 screenshots byte-identical between evfboot-1 (beta4's layout) and evfboot-2: Color Mix page (7), RGB curves page
  with dial turns (8), H&S / five-point curve pages (5), Button Function with the composed body diagrams (12). The
  suite's halation checks compare frames against the models bit for bit.
- **static:changed-bytes:** 14 more changed bytes at existing patch sites: the top byte of pointers into .ext15,
  which was 0x61 (as stock's own byte there) and is 0x60 now. No new site.
- **Test:** `static:start-up-copy` holds the loaded end at 0x60fbd000; beta4 fails it (0x6103f000).
- **Not known until the camera test:** how long the viewfinder stays black now (the stock probe at +590 KiB gave
  about half a second; this is +462 KiB), and whether the trigger can still loop it. Halation photos, the curve
  pages and the Button Function diagrams need a look on the camera (om-emu cannot show stale RAM as the camera has it).
- **What is left for a start like stock's:** ~60 KB of small zero-filled buffers still load, and beyond that our real
  content (~400 KB) would have to load later than switch-on. That is a larger design change and not started.
- **Suite (om-emu, evfboot-2):** 211 tests, 209 pass, and the 2 static FAILs v0.41-beta4 has itself (hook-list:
  Film Rolls' two hooks; changed-bytes: its patch sites; that branch's hooks.json was not updated). The halation
  checks against the models pass bit for bit with the work area starting as stale RAM. `static:start-up-copy` passes
  and prints `caught` on beta4. A build of HEAD (503911a + 9a9cbd2) matches the package: E1479999 d54d7963…deded,
  GUIDES af7de26c…fb5a, FILMROLL.BIN 32124d88…fb32. Package: the owner's test-builds, 2026-11-30-evf-bootloop-2.
- **evfboot-2 camera result (owner, 2026-11-30): "All good"**, after the package's steps: the viewfinder's start, the
  switch-off trigger tried several times, halation photos with a Radius, the RGB curves / Color Mix / tone curve pages,
  the Button Function diagrams. **Camera-tested.** The black moment at the viewfinder: "its shorter" (owner), so
  not gone: stock still starts the viewfinder sooner.
- **Caveat on that camera result (the camera's log after the evfboot-2 test, read 2026-11-30):** its last power-on
  shows Halation Radius Bloom on all four COLOR slots and no photo with our passes. Bloom is v0.40's pass and does not
  use HR_WRK. So the moved Halation Radius work area may not have run on the camera yet (the log covers the last
  power-on only). Until a Tight / Medium / Wide halation photo is seen from the camera, HR_WRK's move is
  emulator-tested only (halation checks bit-exact with the area starting as stale RAM). Asked the owner.
- **Combined build evf2+f125 camera result (owner, 2026-11-30): "All good"**, asked with the Tight / Medium / Wide
  halation photo named (`try/evfboot2-f125` 7277c6b = evfboot-2 + fix125-1; E1479999 e13a5cc8…362a; om-emu suite
  214 tests, 212 pass + beta4's own 2 static FAILs). The camera's log of that test was not read (the card was not in
  the reader), so the halation photo with a Radius stands on the owner's word. **evfboot-2 and the combined build are
  camera-tested.** With the fix the black moment is shorter, not gone, and the trigger no longer looped in the
  owner's tries.
