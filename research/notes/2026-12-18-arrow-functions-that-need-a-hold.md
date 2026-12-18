---
date: 2026-12-18
status: camera-tested
areas: [buttons-dials, menus]
branch: feature/arrow-hold-functions
issues: [213]
---

## Functions that do not work on an arrow: Keystone Comp., Flicker Scan and REC leave the arrow list (camera, 2026-12-18)
- **Problem (#101, #213):** Keystone Comp. on an arrow turns on and does not turn off (camera-tested, #101). The camera's
  help text: "Press to start keystone compensation. Quit by holding button down." On Delete (camera, 2026-12-18) a press
  opened it, another press closed it and a hold reset its values, which differs from the help text and from om-emu (a
  hold closes the screen); not explained. Flicker Scan (3428) uses the same handler (`0x610a4327` and relatives), static
  only. Live view has a handler for an arrow's long press (`0x61085377`, `setDirectionKeyEventLong`), and Touch Lock
  works on an arrow, so the issue's "never reports a long press" is too broad.
- **Codes, read from the Fn picker in om-emu (title and help text):** 1356 Focus Stacking, 266 Multiple Exposure, 2136
  Digital Tele-converter, 682 Keystone Comp., 1468 Fisheye Compensation, 475 AE BKT, 90 WB BKT, 140 FL BKT, 216 ISO BKT,
  404 ART BKT, 856 Focus BKT, 69 AF-ON. For Focus Stacking, Multiple Exposure, ART BKT and Focus BKT the help says a
  press switches On / Off and a hold opens the detailed settings. AE / WB / FL / ISO BKT: a press switches, hold + dial
  changes the setting.
- **Camera result, REC:** on up, REC (44) does nothing. Static reason: record start accepts only the full-button list
  `0x612f45c8`, which arrows are not on (Delete failed the same way, #37).
- **Camera result, ISO on up:** works. A Keystone mode left on from testing made it look as if the up button opened
  Keystone: the camera kept Keystone on with no card too; Delete = Keystone, one press, turned it off.
- **Change:** `ar_list` 48 to 45 entries without 682, 3428 and 44 (`firmware/src/editor.s`, `firmware/build.py` asserts
  45 codes and that none is in them). `sl_get` sends ids 50..53 to new `ar_rd` (`.ext12`, built like `dl_get`): a stored
  one of the three reads as Off (3200), the stored value is not rewritten. The key press reads through `ar_get`
  (`hook_ag`), not checked for a stored removed value. Two validator size bytes (0x6061a344, 0x6061a380) now equal the
  stock bytes, so they left `hooks.json`'s patch sites.
- **Kept on purpose:** WB / ART / Focus BKT, Focus Stacking, Multiple Exposure and every hold + dial function. Fn,
  Delete, REC, |o|, CP, AF-ON, L-Fn lists and the movie arrow lists are untouched. Fn (47) and Delete (570) keep all three.
- **Camera result, CP:** works on up: held with a dial turned, the CP mode changes. CP stays.
- **Camera result, Touch Lock:** works on an arrow, so it stays.
- **Camera result, Multiple Exposure:** a press on an arrow turns it on (its icon shows). The next shot is shown for
  a second or two, then laid over live view, and the next shot stacks as expected.
- **Open:** whether a second press turns Multiple Exposure, Focus Stacking, ART BKT and Focus BKT off on an arrow.
- **Not checked:** Flicker Scan on an arrow. It is out on static grounds only (same handler as Keystone Comp.), and the
  camera test cannot be run once it is out of the list. Put it back if a test on a build that still offers it shows it works.
- **Tests:** `arrow-with-a-removed-function-reads-off` and `static:arrow-lists`: pass on the fix, `caught` on the base.
