---
date: 2026-12-07
status: camera-tested
areas: [buttons-dials]
branch: feature/min-shutter-a
seq: 273
---

## 2026-12-07: Lowest S/S on a dial in A (branch `feature/min-shutter-a` on `feature/dial-swap`; camera-tested PASS 2026-12-07)

Owner's ask (Phase 2 of "A improvements"): a minimum shutter speed in A set with a dial, shown in the stock style,
lit while adjusted, Off by default (as stock), moving with Dial Swap. Owner's choices (2026-12-07): the engine is the
camera's own **ISO-A Lowest S/S** (so it works only with Auto ISO; with a fixed ISO or a film's own ISO nothing
changes), at the ISO upper limit the shutter goes slower (stock), and the control is a new **Dial Function choice**
for A. Code: `firmware/src/minss.s` (its header has the design), `build.py` `min_shutter_menu`, one jump each in
`peakmenu.s` `pk_wsv`, `screeninfo.s` `si_upd`'s end and `editor.s` (strings, pictures, log).

What was found (analysis + emulator):
- **Correction to the Dial Function notes:** in stills, A's dial rows are sids 74 / 75 (lever position 1) and 1304 /
  1305 (position 2), validator list 0x6061748e = (3200 Off, 1697 F-number, 2 exposure comp., 17 flash comp., 1701 WB,
  1578 ISO, 1632 CWB K), used by those four only. 1699 is S's shutter speed; sids 72 / 73 / 1306 / 1307 (list
  0x6061749c) are S's. `research/BUTTONS.md` had the S and A rows swapped (fixed there).
- ISO-A Lowest S/S = sid 1172 (0 Auto, 1 a speed; validator 0x606174f3) + sid 1173 (the speed, APEX Tv x 256, signed
  16-bit, 58 values in 1/3 steps -1536 = 60" .. 3328 = 1/8000, list 0x606174f6; default 2048 = 1/250). Shooting Menu 1
  page 3 (om-emu: `menu` + right x 9, down, ok).
- **A dial choice is a setting id:** the dial handler sends the facade SetValue(choice, d1 = 1 / 2 = one step next /
  previous). With 1173 in A's list, the rear dial steps 1173 with no other change (om-emu). om-emu's rear dial:
  `sub-1` = a step faster (mode 1), `sub+1` = slower (mode 2). The camera stops at 1/8000 itself.
  `0x610834f4(event)` gives a dial's job now (front 0x01010002, rear 0x01010003; lever and Dial Swap included).
- **The Dial Function screen** does not use the validator list: A's page is descriptor 0x6156e068 {1, names
  0x6156dad8, pictures 0x6156ddb4, counts 0x00070007, obj} (12 B entries {code, id << 16 | type 4 string / 0xc
  picture, obj 0x6156da80}), and up / down walk RAM rings of {code, next} (headers 0x6037e2c4 and 0x6037e2fc) picked
  at 0x6128f5ab / 0x6128f5ba, with the count 6 at 0x6128f628 shared by P, S and A. All three (list, descriptor, ring
  + count) are needed for a new choice. P's page checked unchanged.
- **The screen:** the shutter speed item's buffer is (88,sp) in the updater's frame at `.hook_si` (+0 display code,
  +4 shown, +5, +7 2 = seconds, +20 dial mark 2 front / 1 rear). The camera draws a value lit whenever a dial mark is
  over it (+5 does not change the colour), so a mark at rest would light the metered speed as if set: the minimum is
  shown only for 2 s after each step (in the speed's place, lit, with the mark, as S), the camera's own screen
  otherwise. Display codes: the table at 0x61545af8 (87 {Tv, code} pairs, (-1536, 6000) .. (3840, 3200000); every
  1173 value is in it).
- `sget(109)` read 0 in A in om-emu (not the shooting mode there), so `ls_upd` does not check the mode: only A's lists
  can hold 1173.
- Off: one step slower than 60" sets 1172 = 0 (Auto); from Auto a step faster turns 1172 on at the speed 1173 holds
  (1/250 on a camera that never set it, 60" after Off was reached through 60"); a step slower does nothing.

Tests (emulator, mode dial A): `lowest-ss-faster-step-turns-it-on`, `-slower-step-at-auto-does-nothing`,
`-steps-in-thirds`, `-past-60s-turns-it-off`, `-stops-at-1-8000`, `-on-position-2-follows-dial-swap`,
`-on-position-2-not-without-the-swap`, `-not-assigned-leaves-a-alone`. Static: the two hooks and 10 data runs
(4 validator records, the descriptor's two pointers and counts) reviewed and added to `hooks.json`; the 4 validator
words into `ls_buf` listed in `LATE_RELEASED` (as Dial Swap's `ds_buf`).

Not covered by the emulator: the exposure itself (that the camera holds the minimum and raises ISO), Film ISO
together with it, the front dial, the lever's own flip, movie, timing.

**Camera-tested 2026-12-07: PASS** (package min-shutter-1, a build of 05eec09; owner: "That works really really well.").
The card's log shows the build ran with every card file matching and the minimum at 853 (1/10 s); it was written
before any dial step. Which checklist items were tried (front dial, lever, Film ISO, movie) was not said.
Owner's decision (2026-12-07): the 2 s view while turning stays ("2 seconds is enough, keep it as is"); no display at rest.
