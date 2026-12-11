---
date: 2026-11-13
dated: from the entry's text
status: emulator
areas: [buttons-dials, menus, bugs]
issues: [37]
seq: 73
---

## Delete button remap (#37), step 2: the Button Function row
- 2026-11-13. Emulator only, no camera test.
- **Build:** `firmware/build.py` copies the key table into `.ext12` (`dl_keys`) with
  the record `{14, 570, 1276, 1}`, points the three imm32 at the copy and the three `cmp 28` at 29. The validators of
  570 and 1276 point at the Fn lists of 47 and 1272.
- **The default reads as Off:** `dl_get` in `firmware/src/editor.s` (called from `sl_get` for sid 570) reports the
  stored 3333 as 3200, so the row shows "Off" and the walk finds no function.
- **The OK-entry table holds 15 rows:** menus 363 (def `0x6151085c`) and 365 (def `0x615108a4`) read
  `{0x6150ce14, 15}`, 24 B entries `{1, sid, 0, 8, item, 0}`, walked at `0x611a2631` (loop `0x611a26c7`). A 16th row
  needs a copy (`dl_oks`) with `{1, 570, 0, 8, 0x2d8, 0}` and both defs set to `(dl_oks, 16)`.
  The movie menus 364 and 366 use `{0x6150cf7c, 15}` and need the same copy (`dl_moks`, see the movie row below).
- **The picker:** descriptor table `0x615c540c` (416 x 24 B `{item, 0x44, sid, 0x60, picker key}`). Item 0x2d8 and
  picker key 1 are unused. The build reuses 1967's descriptor (`0x615c762c`) as `(0x2d8, 0x44, 570, 0x60, 1)`. The
  variant table `0x61571ba0` gives key 1 Fn's 55-entry lists. Title icon list `0x6139e26c` index 1 was blank and now
  holds `DL_IC`, the camera's trash picture 14135, as on its name-entry screens (camera-tested
  d6, 2026-11-14: photo and video rows, picker title).
- **Body diagram:** Delete is the AF-ON-sized button below and left of the ✥ pad (ring x 287..309, y 299..318).
  `firmware/diagrams.py` adds `button_hi()` and `delete(pos)`. Delete follows ▼ in both menus, with the other back
  buttons. The rows below it move one place, and a stock diagram keeps pointing at its old place, so every moved row
  needs our own diagram (`DGK`). Photo: Delete page 2 place 3, L-Fn 4, CRT 5, ART 6, COLOR and MONO page 3 places
  0 and 1. Movie: Delete page 2 place 1, L-Fn place 2. At place 2 the movie L-Fn row is level with the top of the
  dot, so `lfn()` turns its corner off the dot's right edge.
- **Emulator results:** the Delete row shows after ▼ with the trash icon and "Off". Its
  diagram line meets the lower-left button. OK opens a picker titled with the trash icon that lists the Fn
  functions. Choosing C1 stores 3348 in 570 and the row shows C1. The ▲ and CRT pickers match v0.29.1 (▲ is blocked
  by "✥Function" in both).
- **Movie row (emulator only):** the same steps for 1276 in the movie Button Function (menus 364 / 366 def
  `0x61510880` / `0x615108c8`, OK entries `{0x6150cf7c, 15}`, rows mode 366 at `0x6152a114`, item tree `0x61569078`).
  It uses 1285's descriptor (`0x615c7614`, 1285 is in no row list) as `(0x2e8, 0x44, 1276, 0x60, 17)`. Picker key 17
  has the movie Fn lists. A variant word's high half is the title icon index + 1, and key 17's is 2, so it shares
  key 1's trash title. `sl_get` sends 1276 to `dl_get` as well. In om-emu the row shows after ▼ with "Off", the
  picker lists the movie Fn functions, and C1 stores 3457 in 1276. om-emu has no photo / video switch, so the movie
  menu opens from Button Settings (`menu left left left left left ok down ok`) and a press in video is not tested.
- **Camera:** the rows are camera-tested from d1, the press path from d5 (step 3).
