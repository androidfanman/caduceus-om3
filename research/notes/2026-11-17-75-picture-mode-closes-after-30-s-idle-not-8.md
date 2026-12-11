---
date: 2026-11-17
status: camera-tested
areas: [menus, bugs]
issues: [75]
seq: 127
---

## #75: Picture Mode closes after 30 s idle, not 8 s (2026-11-17; experiment/film-page-timeout; fix camera-tested)

- **Timer:** the camera's software timers sit in a table at `0x6036f984`, 10 entries of 28 B: +0 active, +4 start
  time, +20 event id, +24 duration in ms. `call 0x612970e8` starts one, with d0 = event id and d1 = ms. Menus share
  id 500 at 8000 ms, armed from 89 sites. The super control panel uses id 510, also 8000 ms.
- **Patch:** `PM_IDLE_SITES` in `firmware/build.py` changes `mov 8000,d1` (`2d 40 1f`) to `mov 30000,d1`
  (`2d 30 75`). The sites are all 9 id-500 arms in Picture Mode's code, `0x611c20ad..0x611c3cc2`. The immediate is
  signed 16-bit, so a byte patch gives 32767 ms at most. Nothing at start-up. A touch also needs `.hook_tch`, below.
- **Which code is which screen (emulator):** a factory table at `0x615025d8` pairs screen classes with screen ids.
  `0x611c20ad` (id 0x3d) builds Picture Mode. The next one, `0x611c3cc2` (id 0x3c, vtable `0x6153734c`), builds the
  white balance screen `ID_ST_DIRECT_WB`, opened from the super control panel with `right` then `ok`.
- **Picture Mode's 9 sites (emulator):** open `0x611c2243`, up `0x611c22ae`, down `0x611c232d`, left `0x611c2481`,
  right `0x611c25dc`, rear dial `0x611c274b`, front dial `0x611c28ac`, INFO `0x611c29ef`, and a touch `0x611c3b20`. A
  touch arrives as message 0x9755: `0x611c2a0b` looks it up in `0x61536e2c` and calls `0x611c33bd`, which re-arms
  the timer at `0x611c3b20`. A tap on a COLOR tab reaches it.
- **Touch gave 8 s (emulator; fixed by `.hook_tch` below):** after `0x611c3b20` arms 30 s, the shared touch code re-arms id 500 at
  8000 ms from `0x612a8db3`. It takes the id and time from a record at `0x62cf5e14`, which `0x612ae7a1` fills with
  500 and 8000. That function is the third entry of a vtable at `0x61639130` that all touch screens share, so
  patching it would change every screen's time after a touch. A Picture Mode-only fix would need a hook. Not done:
  the owner's call. The `0x611c3b20` patch stays, so a future fix only has to deal with the shared re-arm.
- **Camera (crombach, build f05229b, `E1479999.BIN` 18fe2e4e...):** passed. Picture Mode and its rows stay open about
  30 s after the last input, and each key or dial turn starts the 30 s again. The super control panel still closes
  after 8 s. Sleep, start-up, a photo with a film, and a short video work as before. Other menus were not checked.
- **Review of f05229b (2026-11-17, emulator):** that build patched 12 sites. It missed `up` and touch in Picture Mode,
  so Picture Mode still closed 8 s after either. Its other 5 sites, `0x611c3e79`, `0x611c3f2b`, `0x611c4001`,
  `0x611c40dd` and `0x611c41fb`, are the white balance screen's down, left, right and dial handlers, so that screen
  stayed open 30 s after them but 8 s after it opened or after `up`. The fix patches `0x611c22ae` and `0x611c3b20`
  and gives the white balance screen back all 7 of its stock 8000 ms arms. `up` now gives 30 s. A touch still gives
  8 s, as above. The camera test of f05229b did not try `up`, a touch, or the white balance screen. The fixed build
  is not camera-tested.
- **Camera (crombach, 2026-11-17, build f05229b): the white balance bug is confirmed.** With no key pressed, the white
  balance screen closed after 8 s. After `down`, it stayed open about 30 s.
- **Camera (crombach, 2026-11-17, build ed2523c5..., the fix without a touch hook): a touch gives 8 s.** A tap on a
  COLOR tab in Picture Mode closed it after 8 s, as the emulator showed. Wanted: 30 s.
- **Touch hook `.hook_tch` (2026-11-17; camera-tested, see below):** the hook replaces
  `call 0x612970e8,[d2,d3],12` at `0x612a8db3` (stock bytes `dd35e3feffc00c`). It calls `s_tch` in `.ext11`, 47 B, in
  the same frame. When d0 is 500, d1 is 8000 and the GUI state is 0x0418, d1 becomes 30000. The GUI state is the two
  bytes at the pointer `0x603713a4`, read as `fl_pm` does. Then it jumps to `0x612970e8`. Every other screen keeps
  the stock time, and nothing runs at start-up.
- **Touch hook in the emulator:** a tap on the COLOR 2 tab keeps Picture Mode open about 20 s, and it closes by about
  32 s. A tap on the super control panel goes through the hook with its time unchanged, since it is not id 500 at
  8000. The panel closes after 8 s. Taps on the white balance screen and on several panel sub-screens never reached
  the shared re-arm, so no other id-500 touch screen was tried.
- **Which touch screens re-arm id 500 (analysis, then emulator):** of the 35 touch layouts in the table at
  `0x6161e164`, only layout 28 (vtable `0x61639130`, so not shared by all touch screens as guessed above) re-arms
  id 500, through `0x612ae7a1`. Only Picture Mode opened it. A tap on the function screen (panel, `up`, `ok`)
  reaches `s_tch` with id 512 at 8000 ms, left as it is: test `function-screen-touch-keeps-8-s`.
- **Camera (crombach, 2026-11-17, build 9b8a861a...): passed.** A tap and every key, `up` included, give Picture
  Mode 30 s. Other touch menus and a screen opened from Picture Mode close after 8 s. The white balance screen closes
  8 s after `down`. Photo, video, sleep and start-up work as before.

### Film switch cost and pf_put's unchanged writes (#72; 2026-11-17; emulator only + analysis)
- Question (cad): a film switch in the Picture Mode list is "much slower" than a COLOR switch (#72). pf_put writes all
  18 of COLOR k's camera settings through the settings manager on every film switch. Can it skip a value the camera
  already has? Branch `experiment/pfput-skip-equal`.
- **Cost, om-emu (P, the Picture Mode list, `right` from COLOR 1; om-emu instructions in one run slice, GUI task):**

  | Part | COLOR k -> k+1 | FILM 1 -> FILM 2 (both COLOR 1) |
  |---|---|---|
  | fw_keep, fl_set | ~4k | ~4k |
  | fl_sw capture (pf_capto, cv_cap, sd_crc) | none | ~12k (~275k from COLOR 1's own: ed_pmod) |
  | pf_put: 18 manager writes, cv_rec | none | **6.75M** (each write ~375k; cv_rec <1k) |
  | fw_apply (WB 1578 write) | ~32k | ~32k |
  | stock work from the 901 write to the next gx_map | 2.72M (a real picture-mode change) | 0.96M (901 unchanged) |
  | cm_hp -> ss_hp -> ss_wr | ~25k (ss_wr returns at once) | ~355k (ss_wr copies: ~286k to LOCK, ~46k under it) |

  So a film switch on the active COLOR costs about 8M against about 2.8M for a COLOR switch, and pf_put is most of
  it. Each manager write to the active COLOR's settings costs ~375k whether the value changes or not. None of our
  code runs inside it (a trace of every symbol in p.elf: nothing between pf_put's calls), so it is the camera's own
  work. The first film from COLOR 4 to FILM 1 writes COLOR 1 while COLOR 4 is still active: ~22k a write, 0.40M.
- **What an unchanged write does** (code + om-emu, NOTES 2026-11-15 "RGB curves: live view refresh"): the manager
  and its writer tail 0x60aea1de run, the change notifier 0x60063519 does not. The picture-mode message goes out only
  for 111, 897..901 and 988, none of the 18. pf_put calls the manager directly, not through the facade, so none of our
  hooks (sl_set, sx_set, cv_sv, ed_set) run. The '*' (fl_fch, ed_pmod) compares values, which do not change.
- **ed_set's unchanged write is the only redraw** for a change of ours (our values are not camera settings).
  pf_put does not need its writes for that: s_look ends in s_dirty2 and fl_set in the 901 write, after it.
- Verdict, all 18 (Saturation x 12, Contrast, Sharpness, Shading, Shadows, Midtones, Highlights): skip when sget
  already reads the value, as rc_put does (camera-tested in k1). Analysis + emulator. One open point: sd2's
  automatic load (camera-tested 2026-11-09) got the live view to follow with unchanged writes, and why is not known.
- **Build pfse-1:** pf_put asks `pf_eq` (ext9: sget vs the value) before each write. om-emu, same script: FILM 1 ->
  FILM 2 writes 12 (6.75M -> 4.51M), FILM 2 -> FILM 3 11 (6.75M -> 4.13M), COLOR 4 -> FILM 1 8 (0.40M -> 0.19M).
  The change notifier fires for the same writes as before. The 18 values and the '*' of each COLOR after each step
  match the old build. A film switch stays at roughly 6M: the changed writes are most of what is left.
- Test `film-switch-writes-only-changed-settings` (driver tokens `wcount:` / `expect:wcount`: the manager's writes of
  COLOR k's 18 ids, from pf_ids, must equal the values that changed): passes on pfse-1, `caught` on main 78a809e
  (18 writes, 8 changed).
- Needs the camera: whether film scrolling feels faster, whether the live view follows a switch between two films with
  the same camera settings, and whether #72's reboot still comes. Not known if the reboot is tied to the cost.
- Camera result (2026-11-17, build cc44c55 on experiment/perf-looks, E1479999.BIN `06829c20…`, GUIDES.BIN
  `d253ea32…`): film scrolling feels a little faster. **#72's reboot still happens** when scrolling films fast, so
  pf_put's unchanged writes are not its cause on their own. Start-up is normal. The '*' marks behave. The live view
  follows a film switch. The owner did not say whether the two films had the same camera settings. Not yet checked:
  the stills (WB shift, Hue / Lightness, burst, self-timer, RAW+JPEG).
