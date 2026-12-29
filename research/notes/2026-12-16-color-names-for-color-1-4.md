---
date: 2026-12-16
status: emulator
areas: [menus]
branch: feature/color-names-main
---

## COLOR names: a name of your own for COLOR 1-4, typed on the camera (emulator only, camera test pending)

- **Request:** names of the user's own for COLOR 1-4, set on the camera. First built 2026-12-07 on v0.40.3 / v0.41-beta9
  (`feature/color-names-b9`), stacked on the "Classic COLOR" branch. Ported here to `main` without Classic COLOR: COLOR 1-4
  keep every row. Code: `firmware/src/colornames.s` (.ext16).
- **The Custom Mode Name keyboard** (stock): opens at 0x611f9f3a -> editor 0x611ae9e2 (d0 = what: 8..12 C1..C5 photo,
  13..17 movie). Each of the 12 characters is a setting of its own: ids 15335..15454 in ten lists of 12 at 0x61526f14,
  loaded at 0x611aee0d (facade GetValue / GetDefault), saved from 0x611af1df on (one function per name, facade SetValue).
  C1's name = 12 ASCII bytes at M + 8. The menus show names with the same loader.
- **The photo Custom Mode page** (0xfa): row list 0x61529764 (5214, 5221, 5228, 5235, 5401), OK records 0x6150befc (24 B:
  {u32 1, u16 id, u16 0, OK function or 0, next (8 = a screen, 15 = a page), its number, function or 0}; page entry
  0x6150f1ec), row records 0x6158cee8 (36 B; page entry 0x6158ee8c). An OK function must answer 4 to go on. Screen
  0x284 = C1's keyboard.
- **Ours:** four rows COLOR 1-4 after C5; their OK functions note which, `cn_open` takes it at the keyboard's opening; the
  load and save then use our ids 0x7c00 + 16 k + i, answered at the facade. Kept at M + 0x3CE00 (`OM3N`, FORMATS.md).
  Shown as the Picture Mode title (`fl_tt` -> `cn_tt`) and in the menu row ("COLOR 1 : name"). A film on the COLOR keeps
  its own name. Not changed: the "COLOR 1" pictures (list, quick menu, shooting screen) and the photo's Exif / XMP.
- **INFO on Picture Mode's COLOR row** (item 111, no film on the COLOR) opens the same keyboard. Picture Mode's screen is
  an object at (0x6037dfa0): 0x6124f4e5 makes one (d0 kind, d1 item: 18 / 111 Picture Mode, 8 / 0x284 C1's keyboard),
  0x6124f435 + 0x60dd92c2 take it away, 0x6124f6c7 gives it an event (-> 1 End, 2 MENU). `cn_ev` (from `cv_ev`) swaps the
  two; the GUI state stays 0x0418, whose own exit takes away whichever is there. OK's release and hold after End are
  swallowed (they would close Picture Mode / reset the profile).
- **The hint:** property 12 (screen +4754, 2 B) drives the "Reset [OK Hold]" scene: records 0x6146e304 (the plate) and
  0x6146e35c (the text). The plate's is 370 px wide now with five pictures of ours (`mkicons.name_hints`); `cn_pu` adds 3
  to its byte for "Name [INFO]". No box round "Name [INFO]"
  (owner, 0.42-nh1): see [the hint's look](2026-12-28-name-info-hint-and-the-reset-box.md).
- **The INFO keyboard sits on Picture Mode's state (found on the camera in the first build, 2026-12-17):** typing and
  showing a name worked; Delete did nothing, and the power switch and a half-press did not leave. Fixed, emulator only:
  - A state's keys come from its event table (Picture Mode's descriptor 0x615d17b4: 123 events x 24 sub-states, handler
    slots at 0x615d08d0, this screen is sub-state 24). Its events go to the handler 0x6125becc (slot 142), except
    Delete's press 0x9016: slot 165, 0x6125c7a7. That slot now holds `cn_del`. Delete's release 0x9017 is in no list
    there; with the press alone the keyboard repeats and clears the whole name, so `cn_del` gives it both at once (one
    letter per press, no repeat while held).
  - Half-press (0x9000), mode dial (0x9030) and power switch (0x9734; the Fn lever and a lens change send it too)
    do reach `cn_ev`, and Picture Mode's screen object answers "leave" to them; the keyboard object does not. `cn_ev` swaps back to Picture Mode's screen first (the name typed is
    dropped, as at MENU; the Custom Mode keyboard drops it at a half-press too).
  - Testing the power switch: om-emu's `poweroff` token calls the shutdown itself when the key's event makes none in
    time, and hangs with this keyboard up; `sw:power=1 wait end:gui:ID_ST_BLACK_SCREEN` checks the key's own path.
- **Against `main` (f281e75, 2026-12-16):** our facade words go in front of `hzc_w*` (level menu), the string chain in front of
  `hzc_str`, the picture ids in front of `ar_ic`. The "film on this COLOR" test is `fl_film` + `fl_has` (Classic COLOR's
  `cl_film` is not here).
- **Patch sites:** hooks 0x611f9f3a, 0x611aee2b, 0x611af1fb, 0x612040b9; data 0x6146e308, 0x6146e338, 0x6146e33c,
  0x6150bfc4, 0x6150f200, 0x61529ba8, 0x6157877a, 0x6158ee90, 0x615d0b64. All are menu or Picture Mode paths. The facade and string
  chains add two compares to every lookup, also at start-up.
- **Emulator:** the fifteen `color-name-*` tests pass; screenshots of the hint, keyboard, title and menu rows look right, also
  with Picture Mode opened from a button. Not checked: the real camera; languages other than English. Build sha256
  34a0eabaf8f7e98254b300ed99194c18d386c3261454b8b8ba7543b54bae6460.
- **Merged with `main` (v0.42.1, 2026-12-25):** with om-emu 22b0dc9 a `down` / `left` token holds the key long enough for
  the keyboard to repeat it, so one token could move two keys (the same on the 93057f4 build: the emulator, not the
  firmware). The keyboard tests press and release at once (`kd:down ku:down`, `KB_DOWN` / `KB_LEFT` in `emu_test.py`).
  On the merged build the fifteen tests pass; with the INFO fix taken out again, the four tests of it are `caught`.
