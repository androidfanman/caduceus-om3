---
date: 2026-11-14
status: emulator
areas: [screen-info]
seq: 133
---

## Shooting-screen info: how it is drawn, and hiding single items (2026-11-14; emulator + analysis, nothing on the camera)
Owner's wish: choose which pieces of information the shooting screens show (rear screen and viewfinder), item by item,
instead of the camera's whole display styles. Stock 1.1 only offers per-display choices: Image Only, Information 1 / 2 /
3 in the INFO cycle, and per Information display Histogram, Highlight&Shadow, Level Gauge and the silent icon. No
camera build made; everything below is om-emu on the **stock** main block (plus emulator-only probes) or static reading.
Tools: `research/screeninfo/` (probes, runner), new `session_ed1.mjs` tokens (`dbdump`, `rdump`, `w8`, `strdump`,
`panels`, `warm`, `DEVICE=evf`).

### How the camera draws it (om-emu + analysis)
- **Screen:** GUI state 0x0108 SS_COMMON/ID_ST_CA_REQ_DISP, **panel 10** (as on the OM-1, om-emu menu spec §15;
  ShowPanelEx = run-time 0x61296e8e, `panels` token). INFO does not change the panel: every display style is panel 10.
- **Data path:** the camera side builds the items into **GUI variables** (the Genifa variable store, object at
  (0x6036f6e4), 288 variables, table 0x603701a4 of 16-B {get, set, ptr, size}; set = 0x610cd5c4 (= om-emu's VAR_SET,
  d0 id, d1 size, a0 source), get = 0x610cd5ac). Sub-panels (C++ `GCSubPanel_*` classes, "OnUpdateDB") read the variables
  and draw. The shooting screen's **updater 0x6122fb93** (`this` = its a0, om-emu heap 0x62474a70) runs about 6 times a
  lab second while idle: at its start it copies every buffer to a "previous" copy (memcpy calls 0x6122ffe0..0x612301b2),
  calls the item builders, then from **0x6123043d** compares each buffer with its previous copy (memcmp 0x6004b542) and
  sets only the changed variables (or all when forced). Buffer pointers sit in its frame: (4,sp) var 38, (72,sp) 31,
  (8,sp) 34, (76,sp) 60, (80,sp) 32, (88,sp) 33, (104,sp) 35 grid, (112,sp) 41 AF frame, (24,sp) 129, (20,sp) 20,
  (44,sp) 39, (60,sp) 40, (68,sp) 104, (52,sp) 105 (list of all 28 in the 0x61230448..0x6123096f chain).
- **Items come from code, one builder per item**, not from a layout table: each builder clears its field, then fills
  it from settings through value -> picture lookups (0x611c7738 / 0x611c7751 / 0x611c776b, {key, value} lists); e.g.
  the picture-mode label 0x612349b4 (clears var 38 +60 at 0x612349cf), mode icon 0x61235e79 / 0x61243802, AF mode
  0x6123344b, shutter 0x61236184 / 0x61244811, aperture 0x61236801 / 0x61244e0e, shots left 0x612301e5 / 0x61243531.
  **Image Only is the same mechanism:** the builders leave their fields cleared (dbdump in each INFO mode).
- **Display mode word:** `this`+6992 = 19 Information 1, 20 Information 2, 23 Information 3, 3 Image Only (om-emu
  default cycle: Information 1 = histogram, Information 2 = level, Image Only; 2087 Information 3 off). `this`+6916 =
  output (1 rear screen; 5 = viewfinder by the code at 0x6123d35e, not seen).
- **A stock per-item visibility table exists:** 0x6123d135 fills `this`+6920 (18 words) with 0x01 (memset 0x50002a15),
  then per display mode reads On/Off settings into it: [0] histogram, [4] level, [8] stabiliser, [12] picture mode,
  [16] WB, [20] AF mode, [24..32] 797 / 795 / 798 (no menu), [36] time code, [44] 1241, [48] grid, [52] H&S, [56]
  silent, [60] subject detection, [64] sound level meter, [68] headphone volume. **Movie** reads all of them (menu
  lists: 0x6156c91c 787 / 786 / 794 / 799 / 796 / 790 / 2158 / 2107 / 2108 / 788 / 792 / 1242 for movie Information 1,
  0x6156ca6c 1244.. for Information 2: the camera's movie "Info Settings" check lists). **Stills** read only histogram,
  level, H&S, silent (rear 806 / 805 / 2088 / 2089, 812 / 811 / 2090 / 2091, 2092 / 2094 / 2095 / 2096; viewfinder
  809 / 808 / 2098, 815 / 814 / 2099, 2100 / 2102 / 2103). Probe: the memset value 1 -> 0 (`POKE=6123d13d=8000`) hides
  **only the picture-mode label** in stills (om-emu); stabiliser, WB, AF mode stay. So the stills builders mostly ignore
  the table: it is not enough on its own.
- **Viewfinder:** the same variables feed it. `DEVICE=evf` (1024 x 768): same layout in om-emu's default EVF style,
  and every field cleared below hides the same item there (tested: aperture, picture mode, shots left, EV value, bottom
  row). EVF styles 1 / 2 have their own sub-panels (`*_FinderStyle1and2`, `GCSubPanel_Evf_Om_*`): not checked.
- The Super Control Panel uses its own variables (278..280) and was unchanged with the masks below; menus too.

### Item map (om-emu, rear screen and viewfinder; "var N +off" = byte offset in GUI variable N)
Found by clearing one field at a time (probe `hk_set.s` at the variable set) and diffing screenshots, then confirmed
with the updater prototype. All of these are fields that **Image Only clears** (so "cleared" is a state the camera
already draws as "not shown"):
- Top row: shots left var 34 +8 (u16 803) / +12 (shown flag); movie time left var 34 +16 (shown; +1 / +2 = min / s);
  aspect var 38 +48; still quality var 38 +49; movie quality var 38 +50. Bluetooth / Wi-Fi: var 0 +41 / +43 (var 0 is
  set from several places, **not** by the updater).
- Right column: AF mode var 38 +36; face / eye detection +3; drive +40; metering +35; stabiliser +38; picture mode (and
  our "FILM N" label) +60 (u16 picture id 15706..); WB icon +39, WB block +401, Kelvin +404 (u16).
- Bottom row: shooting-mode icon var 38 +0 (u16); shutter var 33 +0 / +4 / +7; aperture var 33 +24 / +28; exposure bar
  var 32 +84 / +88; EV value var 32 +5 (+80 its marker); ISO var 38 +2 (+409 label, +412 value).
- Left: touch-shutter icon var 31 +75; histogram var 129; level gauge var 60 +0 (both already stock per-display settings).
- Not to hide: AF frame var 41, grid var 35. Group switches var 0 +74 top row, +82 left column, +84 right column, +85
  bottom row also hide whole groups in om-emu, but Image Only never clears them: not proven safe, not recommended.
- Not seen in om-emu (needs the camera or more settings): battery, card, flash, Live ND / GND, temperature and other
  warnings, peaking, focus indicators. Warnings should never be hideable.

### Prototype: one hook in the updater (om-emu only; `research/screeninfo/hk_upd.s`, `mkimg.py upd`)
- At **0x6123043d** (`mov 0x62ceeb54,a0`, 6 B) `jmp` to code that walks a table {u8 frame slot, u8 length, u16 offset}
  and clears those bytes in the updater's own buffers, then does the replaced instruction and returns to 0x61230443.
  Uses d0 / d1 / a0 / a1 only (the stock code reloads them). 52 B of code + 4 B per field.
- **om-emu, saved settings with more icons shown (NV_FILE):** hiding shots left, movie time, aspect, picture mode, WB
  and the touch icon in both Information displays: those items are gone, everything else unchanged. Variable sets
  during idle: 10 per 3.6 s with and without the hook (only var 129, the histogram): the change check still works, no
  extra redraws. Clearing the table at run time (`w8`) brings the items back within one update (< 1.2 s), restoring
  it hides them again: no INFO press needed.
- Because the masked buffer becomes next cycle's "previous" copy, the compare stays quiet; and because every builder
  clears and refills its field each cycle (as for Image Only), un-hiding needs nothing special (seen for the tested
  items; an item whose builder skips unchanged values could lag until INFO: watch in the camera test).

### What a real version would be (analysis)
- **Firmware:** the hook above, plus a choice of table by the display mode word (`this`+6992: 19 / 20 / 23, stills
  only; movie keeps the camera's own lists), reading the hide lists from our block P. Until P is published at the
  first half-press the hook does nothing, so start-up stays stock (as frame lines do with `fg_on`). Code ~150-300 B in
  an ext tail; the lists ~12 B (a 32-bit item mask per Information display, rear and viewfinder alike).
  Bluetooth / Wi-Fi (var 0) would need a second, copy-based hook at the variable set (0x610cd5c4); leave out at first.
- **Where the choices live:** LookLab "Screen items" with check boxes per Information display and presets (Everything,
  Clean, Exposure only), saved with the Extras (BUNDLES) and taken into camera memory like the films. The INFO button
  then switches between the owner's own layouts. An on-camera check-list page (a copy of the movie "Info Settings"
  pages, our own setting ids through the facade hooks as for the films) is possible later: more menu work and rounds.
- **Risks:** live view speed: none measurable (a few byte writes per update, the updater itself reads ~200 settings);
  start-up: untouched (no work before the first half-press); code space: small. Unknowns for the camera test: items
  om-emu never drew (battery, warnings), EVF styles 1 / 2, HDMI, whether a hidden touch icon still allows touch.
- **Rough effort:** firmware hook + LookLab panel: 1 build, 1-2 camera rounds. On-camera menu page: +2-4 rounds.
- Waiting for the owner's choice; no test firmware built.
