---
date: 2026-12-12
status: emulator
areas: [buttons-dials, custom-modes]
branch: feature/fn-lever-custom-modes
issues: [144, 31]
---

## #144 Fn lever: Drive / Subject Detection per custom mode, and an off file (lv1; emulator only, camera test pending)
Issue #144 (ThunderBearCN, v0.41): the Drive and Subject Detection each Fn lever position keeps (#31,
`2026-12-04-31-fn-lever-keeps-drive-and-subject.md`) were one set for P / A / S / M and C1..C5, so a change in one
mode showed in the others; and no way to turn the feature off but Fn Lever Function Off (which also ends the lever's
stock job). Owner's rule (2026-11-14): "Every setting in each custom mode should be independant of the other custom
modes and the apsm modes." Branch `feature/fn-lever-custom-modes` from `origin/main` (v0.41, be3c96a).
- **Six sets**, as the films' custom-mode record `OM3C` (`2026-11-14-every-setting-kept-per-custom-mode-plan.md`):
  P / A / S / M / B one, C1..C5 one each. Record `OM3L` **v2**, 52 B at M + 0x3C400 (same place as v1): +12 six sets of
  6 B {Drive pos 1 / 2, Subject Detection pos 1 / 2, the position last seen in that mode, 0}, C1..C5 then the P group;
  +48 flags (bit 0: switched off by the card file, as last seen). A v1 record (v0.41) is read and its one set copied
  into every mode (the custom modes' last position unknown, 0xff), so nothing changes at the update; it becomes v2 at
  the next write. A downgrade to v0.41 finds a v2 record and starts with nothing kept.
- **The set in use** (`fnl_rk`, 5 B, the tests' poke name as before) is the mode's (`fnl_grp`, from `cm_gnow`: the
  mode code, or the dial's position while the code reads 0 after a power-on), chosen at the first record read.
  `fnl_gc` (from `fnl_mv`: every GUI state change and release once live; and from a flip) follows a mode change: the
  new mode's set comes in, and when the lever is not where that set last saw it, it is handled as a flip in that mode
  (the camera has already brought the mode's own Drive / Subject Detection back: they are kept for that set's
  position, and the lever position's own put back; from a GUI state change both wait for the next release's check, as
  fl7). A live dial turn whose mode code is not in yet (`cm_code` 0xC0 | position) waits, as `rc_go`. A set that never
  saw the lever (0xff) only takes the position.
- **Save Settings** (`cm_hold`, as the films): `fnl_wr` keeps the set in use in its mode's slot and writes the record
  only when the mode keeps its changes (P group always, a custom mode on Hold, settings 1880..1883 / 2176). On Reset a
  custom mode's lever changes last while in it and are gone when the dial leaves it or at power-off, as the camera's
  own settings (fewer M writes, too).
- **Assign > Set** (`fnl_as` from `cm_rec`, .ext12, before the camera's own): the custom mode's set = the set in use,
  with the values now for the lever's position (what the camera's Assign stores) and that position as the one last
  seen. **Assign > Reset**: its set emptied. **Recall** (`fnl_rc` from `cm_rcl`, after the camera's own): the custom
  mode's set is taken into the mode now at the next look (`fnl_rq`, then `fnl_gc`), after the camera has applied its
  part. Photo only (the lever handler's movie check): movie custom modes are left alone.
- **Off file** (owner, 2026-12-12: a card file rather than a menu row): `OM3MOD/FNLEVOFF.BIN` on the card = the
  feature off (contents not read): nothing kept, put back, assigned or recalled; the flip notes stay in the debug log.
  The card can only be read from the HLS_EVENT task (`hl_ok`), so `fnl_cf` looks once a power-on at the first shutter
  event (photo only: not in movie), and keeps the answer in the record's flags for the next start-up (fl7's put back at
  the GUI's first state change comes before any shutter event). So the first power-on after the file is added may
  still put the lever position's values back at start-up (only if the lever was moved while off); from the first
  half-press it is off. No card: as last seen. Taking the file away: on again from the first release (a lever move in
  between is caught there, fl6).
- **Debug log:** `#31 off file FNLEVOFF.BIN: not looked yet | not on the card | on the card | no card, feature off
  yes|no`; `#31 modes: now M | C1 drive a / b, subject c / d, pos p | ... | P ...` (the sets as kept); events
  "to Cn", "to P/A/S/M/B", "assigned to Cn", "reset Cn", "recalled Cn".
- **Space:** .ext16 68224 B (+1536; section 4 loaded to 0x60aa0800, one 2 KiB page more, inside GX5's proven
  0x60ad8000); .ext12 +16 B (two calls). No new hook.
- **om-emu (88e6502):** new tests `fn-lever-custom-mode-keeps-its-own` (C1 on Reset: a Drive set on position 2 is
  C1's; back in P the flip puts P's back, and C1's set stays empty), `fn-lever-assign-copies-the-set-to-the-custom-mode`,
  `fn-lever-custom-mode-on-hold-keeps-its-changes` (C1 on Hold keeps its own position-2 Drive, P keeps its),
  `fn-lever-off-file-stops-it`, `fn-lever-off-switch-kept-over-power-off` (four boots: the switch held over a
  power-on, a lever move while off left alone with the file, caught at the first release once the file is gone). The
  11 earlier fn-lever tests and `dial-swap-ended-by-the-lever` pass unchanged. om-emu's quick panel opens on the cell it
  was left on, so a second Drive change in one boot is `ok main+1` (FN_DRIVE_AGAIN).
- **Not in om-emu / camera-only:** Recall (no test: the menu path not scripted), Assign > Reset, Subject Detection
  per mode (om-emu's panel writes it another way), whether the camera's own custom-mode recall of Drive / Subject
  Detection is complete when the mode code changes (the learn at a mode change relies on it), a power-on in a custom
  mode, the off file on the camera's card.
- Full suite on 0225823: 342 pass, 0 FAIL, 0 known. VERSION "v0.41-lv1 (#144 Fn lever per custom mode + off file)". Package `fn-lever-144-1` (not in the repo): E1479999.BIN 56fce84f…aebd, GUIDES.BIN 73763833…465e, CODE.BIN 7a05b702…65cc (rebuilt from the commit: same).

### lv2: no off file (2026-12-12; emulator only)
Owner, 2026-12-12 (before step 7 of lv1's test): "actually no. I don't want an off file. We can fix the bug, but an off
file goes against what we have been building". FNLEVOFF.BIN had just been put on the card and was taken off before the
camera read it. Commit 90701f9: the off switch (`fnl_cf`, its record flag, its debug-log line, the tests
`fn-lever-off-file-stops-it` and `fn-lever-off-switch-kept-over-power-off`) taken out; the record keeps its 52 B (+48
reserved, 0), so lv1's v2 record on the owner's camera stays valid. VERSION "v0.41-lv2". .ext16 67840 B, .ext12
130432 B. Full suite 340 pass, 0 FAIL. Package `fn-lever-144-2` (not in the repo): E1479999.BIN 8a1abb97…3183,
GUIDES.BIN 19a53889…b989, CODE.BIN b770add2…b62e (rebuilt from the commit: same). Per-mode sets camera-tested on lv1
(`2026-12-12-144-lv1-camera-log-1.md`); lv2 not on a camera yet.

### lv2 on the camera (2026-12-12; camera-tested)
Owner: "it works well". The log (written once, at shutter event 2, in A: the flips are not in it): start-up normal,
"nothing unusual". Every set held drive 0 / 0, subject 0 / 5, C1..C5 at position 255: a v1 record carried into every
mode. Between lv1 and lv2 the camera ran the SD-card loader test, plain v0.41 loaded from the card (its SDLOAD.TXT:
"v0.41 hooks in"); v0.41 rejects the v2 record, starts with nothing kept and writes v1 at the same M + 0x3C400, so lv2
read v1 and copied it into every mode (the update path). C1's own set from lv1 was lost that way. Expected for a
downgrade (above); worth knowing while v0.41 and per-mode builds alternate on one camera.
