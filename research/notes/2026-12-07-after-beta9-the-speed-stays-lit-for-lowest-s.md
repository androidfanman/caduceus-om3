---
date: 2026-12-07
status: emulator
areas: [buttons-dials, performance, releases]
branch: feature/min-shutter-mark
seq: 275
---

## 2026-12-07: after beta9: the speed stays lit for Lowest S/S, and ISO-A Upper Limit on a dial in A (branch `feature/min-shutter-mark`; not camera-tested)

Owner (after beta9): "can we have the shutter speed at the bottom remain yellow with the dial over it? the set speed
can still go away after two seconds" (min-shutter-mark-1, f64900f), then a new dial choice: "ISO upper limit on a
dial", A only, shown like Lowest S/S (iso-limit-1, d0b5286). Code: `firmware/src/minss.s` (`ls_upd`, `lu_sv`),
`build.py` `min_shutter_menu` (now nine choices: the stock seven, 1173, 112).

- **The mark at rest:** `ls_upd` writes the dial's mark (+20) on the shutter speed whenever a dial's job is 1173, so
  the camera draws the metered speed lit (the reason min-shutter-1 left it off is now what the owner wants); the
  setting's value still only for 2 s after a step. Log: ", marked N".
- **ISO-A Upper Limit = sid 112** (Shooting Menu 1 page 3 "ISO-A Upper/Default", the first number; validator list
  0x606162ca, 28 values APEX Sv x 256, 1536 = ISO 200 .. 3840 = 102400 in 1/3 steps; stock 3328 = 25600). The default
  (the second number) is sid 172 (list 0x60616302, 200 .. 6400; stock 1536). Sids 1704 .. 1707 have the same kind of
  lists (1704 = 112's values, 1705 200 .. 12800, 1706 / 1707 200 .. 6400) and read 3328 / 3072 / 1536 / 1536 in
  om-emu; not in any dial list; not used here (likely another mode set's limits; not checked). om-emu `getv:` read them.
- **A dial with 112:** the camera's own SetValue steps it (mode 1 = up, om-emu `sub-1`); it stops at 102400 itself.
  `lu_sv` swallows a step down at or below sid 172 (so the limit never goes under the default).
- **The ISO item** (the buffer at (4,sp) in the updater's frame; om-emu dumps with ISO on the rear / front dial as the
  stock choice): +2 shown, **+64 = 2 while a dial sets the ISO**, **+407 the dial's mark** (1 rear, 2 front), +409 the
  "Auto" flag, **+412 the ISO number, u32** (102400 = 0x19000). Writing +64 / +407 makes the ISO lit with the mark;
  writing +412 for 2 s shows the limit (e.g. "ISO Auto 32000"). An om-emu `wait` is 1.2 s of lab time (a picture one
  wait after a click is already past the 2 s).
- **The Dial Function ring:** up from the stock Exposure Comp. walks F-number, Off, then the ring's last entries
  backwards (112, 1173, CWB K, WB, ISO); `LS_SET` needs four ups now, `LU_SET` three; `LS_SET2`'s three downs from
  ISO (WB, CWB K, 1173) are unchanged.
- Space: `ls_buf` 8960 B (two pictures, the lists); .ext16 33280 B, section 4 loaded to 0x60a98000 (GX5 proved
  0x60ad8000). No new hooks.

Tests (emulator): `lowest-ss-dial-marks-the-speed-at-rest`, `iso-limit-dial-step-up`, `-stops-at-the-default`,
`-stops-at-102400`, `-dial-marks-the-iso-at-rest`; the not-assigned test checks the limit too. Not covered: the
exposure, the front dial, the lever's own flip, movie, timing.

**Camera-tested 2026-12-07: PASS** (package iso-limit-1, a build of d0b5286; owner: "Works well"). The card's log: this
build ran with all card files matching, "nothing unusual"; Lowest S/S 11 dial steps (now 1280, 1/30; shown 70, marked
279), ISO upper limit 11 dial steps (now 2816, ISO 6400; shown 62, marked 139), Dial Swap 1 press. This covers
min-shutter-mark-1's change too (in the same build).
