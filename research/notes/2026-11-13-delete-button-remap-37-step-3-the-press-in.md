---
date: 2026-11-13
dated: from the entry's text
status: camera-tested
areas: [buttons-dials, bugs]
issues: [37]
seq: 74
---

## Delete button remap (#37), step 3: the press in live view
- 2026-11-13. Camera result for d1, then static analysis and emulator for d2. d2 has no camera test.
- **Camera (user, d1):** the Delete rows, the icon and the diagrams show. The chosen function is kept after a restart.
  A Delete press in shooting does nothing, whatever the function. In playback Delete still deletes.
- **The cause (static + emulator):** a key event runs the handler in the current state's block (`0x610b9fdb`,
  called at `0x610bed29`). If the block has no entry, the global block `0x61339080` (156 entries) runs. Blocks hold
  16 B entries `{event, UI code, 1, handler}`. The second word is the event's code from the event table
  `0x612f3100` (Delete press 39, release 41), or 1 for none. In om-emu, stills live view is state 0x5100 (block
  `0x6131bd50`, 173 entries, referrer `0x6131e7f0`). Movie live view is 0x5300 (`0x6131eecc`, 146, `0x61321b2c`).
  - 0x5100: Delete press runs `0x610b8397`. It deletes a Multiple Exposure frame when `0x610865c5()` is non-zero
    (strings `deleteMultiExposure`), else it does nothing. Nothing else points at `0x610b8397`.
  - 0x5300: Delete press is `{1, 1, 0}`, no handler.
  - AF-ON press in both states runs `0x610a2407`, which calls the dispatcher `0x61083022` and runs the action. Its
    release runs `0x610a2dec`. Neither state lists a Delete release.
- **d1's emulator run was misleading:** the dispatcher call seen on a Delete press came from `0x61084d48`, a
  touch / key exclusivity check (strings `EXCLUSIVE_STATE_KEY_PRESS`), not from a handler that runs the function.
- **Other finds (static):** the states 0x58xx / 0x59xx pass Delete on as UI code 39 / 41. om-emu reads none of
  those entries in live view or movie. `0x612f45c8` lists 15 full-button press events (◉, AF-ON, Fn, |●|...), not
  Delete. Its readers are `0x61084654` and `0x61084a70`, and a caller at `0x61090402` fills a 13-slot buffer from
  it. The global block maps events 0x0100002a..2d to the Delete events (`0x61084ac9`).
- **Fix (d2):** `dl_lv` in `firmware/src/editor.s` replaces 0x5100's handler. With a Multiple Exposure frame it
  jumps to the stock `0x610b8397`. Otherwise it jumps to AF-ON's `0x610a2407`. 0x5300's entry gets `0x610a2407`.
  Delete still has no release entry, so a hold-type function may not stop on release.
- **Emulator (d2):** stills P, Delete = Magnify: `dl_lv`, then `0x610a2407`, then action 26. The screen drops its
  side indicators. With d1 the screen stayed the same. Movie: `0x610a2407` runs and returns action 26, but nothing
  shows, as with movie Magnify on ▲ in v0.27. Playback: the Erase dialog opens and `dl_lv` does not run.
- d2: E1479999.BIN 1df0410a….
- **d3 (review fixes, emulator only):** the three live-view blocks move to copies in `dl_blk`, each with one more
  entry: Delete release `{0x01000027, 1, 1, 0x610a2dec}`, AF-ON's release handler. State 0x5400 (block
  `0x61321b98`, 89 entries) also gets `0x610a2407` for the Delete press. It sends AF-ON and the arrows to
  `0x610a2407` and has extra 0x02000xxx events, so it is probably video recording (analysis / guess: om-emu does not
  record). om-emu: stills and movie Delete run `0x610a2407` (action 26) on press and `0x610a2dec` on release.
  Playback still opens Erase. ▶ still dispatches action 15. d3: E1479999.BIN b42c2146….
- **Camera (user, d3):** Digital Teleconverter on Delete works in photo mode. High Res and Start/Stop Recording do
  nothing, and nothing works in video mode. After a Delete press, Menu and Info do nothing until playback is opened
  and closed.
- **Full-button list (static):** `0x612f45c8` holds 15 press events (◉, AF-ON, Fn, |●|...). `0x61084a70` tests an
  event against it, and `0x610b4976`, `0x610b4a61`, `0x610b4b03` and `0x610b5b94` dispatch only for a listed event.
  d4 copies the list into `dl_full` with 0x01000026 added and points its readers (`0x61084654` imm32 + `mov 15`,
  `0x61084a77` imm32 + `cmp 15`) at it. om-emu never calls `0x61084a70` for Delete, so this needs the camera.
- **Menu lock (emulator, reproduced on d3 / d4):** with Delete = Magnify, Menu (event 0x0100001e) after a Delete press
  is looked up in state 0x5a02 (block `0x61332288`, 85 entries), not 0x5100. AF-ON's press enters 0x5a02 and AF-ON's
  release `{0x01000033, 1, 1, 0x610b038a}` leaves it. 0x5a02 lists no Delete release and ignores Menu `{1, 1, 0}`.
  67 shooting states have an AF-ON release handler and no Delete release. Copies of all of them need 57 KB, and ext12
  has about 28 KB free.
- **The state lookup (static):** `0x610bece0..` walks the current state's block (`call 0x610b9fdb` at `0x610becf5`),
  then its parent's (`0x610bed29`), then the global block (`0x610bed63`). `0x610b9fdb` walks d1 entries from a1 for
  d0. It returns a3 = found, and a2 = the handler, which it calls with a1 = the state machine. The state machine's
  (188) is the current state.
- **Fix (d5):** `.hook_dl` at `0x610ba015` (the walk's end) jumps to `dl_look`. If no entry matches a Delete press or
  release and the current state is 0x5100..0x56ff or 0x5800..0x5bff, the walk runs again for AF-ON's event (+12). The
  handler still gets the Delete event, so the dispatcher reads Delete's setting. Playback (0x57xx) is unchanged. d5
  drops d3's block copies (`dl_blk`). 0x5100 keeps `dl_lv`, and 0x5300 / 0x5400 keep AF-ON's press handler in place.
- **Emulator (d5):** Delete = Magnify in photo and video: press `0x610a2407` (action 26), release `0x610b038a`, then
  Menu opens. Playback opens Erase. ▶ dispatches action 15. d5: E1479999.BIN 5172b3fe….
- **Camera (d5, 2026-11-13):** Photo mode: Delete runs High Res, Magnify and Subject Detection on/off. Menu
  opens after each Delete press. Video mode: Delete runs Subject Detection on/off, Digital Teleconverter, Magnify and
  Start/Stop Recording. Info opens after a Delete press. Playback Delete still erases. With Delete at Off,
  Multiple Exposure's frame delete works as stock.
- **Bracketing states (static, then camera, 2026-11-13):** the 42 states 0x5900..0x593e (bracketing, trace strings
  `...BktSubAppState...`) list an AF-ON release and no AF-ON press or Delete entry. A Delete press there falls to the
  parent, where `dl_look` takes AF-ON's press. About 37 of their 41 release handlers pass the event to `0x61083022`,
  directly or through `0x610a6ecc`, so Delete's own setting decides. Camera, AE bracketing: Delete = Magnify works
  and Menu opens after it. Delete = Off does nothing.
- **Camera (2026-11-14):** the Delete setting survives a power-off.
- **Display off (static, then camera, 2026-11-14):** stock `0x610b8397` first returns if `0x610894f0()` is 1, which
  it is when `getDisplayDeviceState` (`0x61087e84`) reads DISPLAY_OFF. The same guard blocks Menu. `dl_lv` skips it,
  as AF-ON's `0x610a2407` does. Camera: Delete runs its function with the screen folded shut and with the EVF on.
- **Fallback states (static + emulator, 2026-11-14):** the global block `0x61339080` has no Delete or AF-ON entry.
  In om-emu 0x5100 has no parent block. Of the 69 states `dl_look` sends to AF-ON's entries, every handler dispatches
  through `0x61083022` with Delete's setting, or only consumes the press (`0x610b74f4`) as it does for AF-ON. Not
  proven: a sub-state of 0x5100 with an AF-ON entry would skip `dl_lv`, so a Multiple Exposure frame delete there
  would not run.
- **Arrows next (analysis, 2026-11-13):** d5's route may fix the five functions that fail on the arrows (Magnify,
  Multi Function, HDR, High Res, Live ND, `research/BUTTONS.md` "Up key, camera test 2"). On Delete, High Res and
  Magnify failed until Delete got a full-button list entry and AF-ON's press and release entries, and now they work.
  The arrows need a different hook, because their state blocks already have entries (navigation codes) and d5's
  fallback runs only when nothing matches. Send only those five codes down AF-ON's entries and leave every other
  arrow press on the stock path. HDR, High Res and Live ND are the likely wins. Magnify and Multi Function may still
  fail, because inside them the arrows move the frame or select. The other arrow functions already work, so the route
  is no faster or simpler for them. Try it on its own branch, after #37.

### Delete button (#37, PR #40 by crombach) on top of v0.29.2, and v0.29.3 (2026-11-14; camera-tested)
- PR #40 merged into a local branch at v0.29.2: the firmware merged without conflicts; builds (ext12 230240 of 262144 B);
  its hook 0x610ba015 and the key / full-button table copies are apart from the custom-mode hooks; its sids 570 / 1276
  are free (the Creative Dial memory uses 1275 / 1277 / 1284 / 1958). om-emu: the custom modes as in v0.29.2; the
  Delete row (the camera's trash picture) in Button Function after ▼, its picker opens. Test build d1 (VERSION
  "v0.29.3-dev (Delete button, d1)"): E1479999.BIN 7cab0a88….
- **Camera (owner, 2026-11-14, d1): "it all works"**: Delete takes a function in shooting, playback erase and text entry
  as stock, custom modes as v0.29.2.
- The contributor then rebased the PR onto v0.29.2 (head e406258): its firmware equals d1's but for VERSION.
  **Released as v0.29.3** (owner): the PR's commits as they are, then the release commit; VERSION "v0.29.3 (Delete
  button, tested)" (same length as d1's; byte diff: only the name, the code-block tag, the built-in GUIDES CRC).
  `releases/v0.29.3`: patch.json (175 runs, 327,667 bytes), extras as v0.29.2. `patch.py` makes 1eeb8976….
