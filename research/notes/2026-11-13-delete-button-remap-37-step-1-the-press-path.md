---
date: 2026-11-13
dated: from the entry's text
status: emulator
areas: [buttons-dials, bugs]
issues: [37]
seq: 72
---

## Delete button remap (#37), step 1: the press path
- 2026-11-13. Static analysis and emulator, no camera test.
- Issue #37: in shooting mode the Delete (trash) button does nothing. Let it take the Fn button's functions.
- **The key (static):** Delete is keycode 14. The debug string list at `0x60e2f763..` names `API_DEL_KEY 14` after
  `API_INFO_KEY 12` and `API_EVFSW_KEY 13`. In the event -> keycode table `0x612f3100` keycode 14 has press
  0x01000026, release ..27, long press ..28 and repeat ..29 (group mask 0x800). The event name table at `0x61345410`
  pairs `OLY_PRESS_DEL_KEY` with 0x01000026.
- **The drop point (emulator only):** om-emu has a wired `delete` control. In P live view, a press posts 0x01000026
  and 0x01000027 to the dispatcher `0x61083022` (caller `0x61084dbf`). The key-table walker `0x610830c9` converts the
  event to its keycode (`call 0x61084631`), finds no record for 14 in the key table `0x612f1ee8` (28 records) and
  returns 3200, so the dispatcher returns 0. The function-table walk `0x610831e6` never runs.
- **Only three readers of the key table (static):** `0x610830c9`, `0x61083148` and `0x610831c2` each load
  `0x612f1ee8` as an imm32 (at `0x610830d4`, `0x6108314f`, `0x610831c6`) and stop at `cmp 28,d2`. No other code holds
  the address. The 128 B after the table are another 8-record table, so the table cannot grow in place.
- **A free button setting (static + emulator):** sid 570 (stills) and 1276 (movie) are Button Function settings of a
  body with a button the OM-3 lacks. Both have validators (570: 38 codes at `0x606157fc`, 1276: 24 codes at
  `0x60615d86`) and stored values (om-emu `get:` 3333 for both, a code the function table does not hold). Neither is in
  the key table, either row list (modes 365 / 366) or the item-info trees. In om-emu nothing read either one through
  the getter `0x61085dbb` during boot, live view, the arrows, menu, playback and Delete in playback. The `mov 570,d0`
  run at `0x6088d857..` is trace logging (`0x6083a8ed(570, n)`), not a setting read. 570 is also in the u16 list at
  `0x61540a14` next to the other button sids (still unresolved).
- **Route:** copy the key table into our space with a 29th record `{14, 570, 1276, 1}` (`full` = 1, as Fn) and point
  the three readers at the copy (imm32 and `cmp 29`). No new code. Then point the validators of 570 / 1276 at the Fn
  lists (47: 50 codes at `0x60615432`, 1272: 32 codes at `0x60615b0e`) and add a Delete row to Button Function. The
  default 3333 has no function, so Delete does nothing until a function is chosen, as stock.
- **Build environment (macOS, 2026-11-13):** `research/setup.sh` needs `mcopy` (Homebrew `mtools`) and `nproc`
  (missing on macOS). binutils 2.42's bundled zlib does not compile against the current macOS SDK (`fdopen` macro).
  `--with-system-zlib` fixes it. `firmware/mkicons.py` reads DejaVu Sans Condensed from `/usr/share/fonts`. With the
  Homebrew DejaVu fonts and Pillow 12 (FreeType 2.14.3) the build differs from v0.29.1 (`54dea9bc…`). In an
  `ubuntu:24.04` container (`python3-pil` 10.2.0, `libfreetype6` 2.13.2, `fonts-dejavu-core` and `fonts-dejavu-extra`
  2.37) it rebuilds v0.29.1 `8bb07ccc…` byte for byte.
