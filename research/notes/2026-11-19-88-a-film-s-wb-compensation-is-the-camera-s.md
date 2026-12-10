---
date: 2026-11-19
status: emulator
areas: [films, tone-colour, bugs]
issues: [88]
seq: 168
---

## #88: a film's WB Compensation is the camera's own WB fine-tune (2026-11-19; emulator only, fix88-1, camera test pending)

Branch `fix/88-film-wb` (from main b4b3161 = v0.40 firmware), worktree `caduceus-fix88`. Issue #88 (novaldemar,
v0.40-beta): a film's WB Compensation does not show in the super control panel's WB screen, and the look seems wrong
until the same compensation is set there by hand.

**Reproduction (om-emu 0819080, v0.40 1e039ee2… and v0.40-beta f5771793…, both rebuilt byte for byte).** Films from
the release's 20 with FILM 1 Custom WB 3200 K A3 M2, FILM 2 Shade G4, FILM 3 Auto B5, FILM 4 Sunny none; a second set
with FILM 1 at 5000 K B3 G1.
- Picking a film sets its WB mode and Kelvin in the camera (1578, 107 = 1632), on both builds.
- The film's A-B / G-M never reaches the camera's own fine-tune: the stills ids 1580..1605 stay 0 after every pick.
  It lives in slot +25..+27 and was added at the capture reads (`wb_get`, v0.21): by design, invisible in the panel.
- **Bug, v0.40:** a new `LOOKS.BIN` that changes the film on screen gives the slot the new film (5000 K, B3 G1), but
  the camera stays on 3200 K. Picking another film then stores the camera's 3200 K into it (fw_keep): a '*', and the
  new film's Kelvin is lost. (#86's remake, nf_post, writes the slot and the 18 settings, not the WB.)
- **v0.40-beta (the reporter's):** the new set leaves the old film's rows in the slot, WB included, with a '*' = #86
  (fixed in beta3). Likely part of the report. Whether `wb_get`'s addition reached live view is unknown (analysis
  said "most likely at once"); the reporter's "the look doesn't seem correct" may be live view. Camera-only.
- The camera's own fine-tune per WB mode: table 0x615d1944 {mode, stills A-B id, movie id}: Auto 1580, Underwater
  1581, Fluorescent 1582, Incandescent 1583, Sunny 1584, Flash 1585, Cloudy 1586, Shade 1587, one-touch 1588..1591,
  Custom WB 1592; stills G-M = A-B + 13 (1593..1605); movie 1606..1618 (G-M + 13). Same directions as the slot (the
  WB screen shows slot A3 M2 as "A3, M2"). om-emu: the WB screen's fine-tune writes only 1592 through the manager
  (handle 0x6242c3d0, mode 0), as our writes do; the capture read (getter, key 34041 / 38521) follows the setting at once.
  Setting 1578 itself hangs om-emu's getter from the driver (as noted 2026-11-12): the WB mode comes from the debug log.

**Owner's decisions (2026-11-19, this session):** (1) the film's compensation becomes the camera's own fine-tune,
set when the film is picked ("if we shift it in the film sim it should shift on the super control panel"); (2) a
change made in the panel goes back into the film, as its WB mode does; (3) only the film's own WB mode gets it; (4)
the camera's own picture modes keep what the film left; (5) video left alone.

**Built (fix88-1, `firmware/src/editor.s`, ".. #88 film WB Compensation" block in `.ext13`):**
- `fw_apply` (pick) -> `fw_ft`: slot's shift (0 / 0 when off) -> the fine-tune of the slot's own WB mode.
- `fw_keep` (leaving) -> `fw_kft`: the camera's fine-tune of its WB mode now -> the slot left (+26, +27; +25 bit 0
  on when either is not 0, bit 7 off; off when both 0).
- `gx_map` (Picture Mode 0x0418 opens) -> `fw_pm`, and `ex_live` (each half-press) -> `fw_sync`: the COLOR on screen's
  shift <- the camera's (P+DIRTY on a change), so the row, the '*' and the photo code (ex_rec) follow the panel.
- The first `ex_live` of a power-on (`fw_done` 0) puts the slot's shift into the camera instead (`fw_put`, handle
  rc_in): a v0.40 film keeps its shift after the update, and **om-emu: a fine-tune written at a half-press or in
  rc_go (not from the camera's menus) came back with its old value after a power-off once** (107 written in the same
  call stayed; fix88's first try, out-f88-1). Not understood; the later build kept it. Before `fw_done`, nothing is
  taken from the camera (`fw_kft` returns at once): the early load (films from memory, no `nm_ex`) gives a valid P
  before the first half-press. Writes only where the camera's value differs (`fw_wr`).
- The Picture Mode row's A-B / G-M (`sl_set`'s ABB / GMB path, also the fine-tune screen it opens) -> `fw_row`: the
  camera's fine-tune of its WB mode too, when the camera is on that COLOR.
- `nf_post` -> `fw_nf`: the film on screen made from a new set gets its WB (fw_apply).
- `wb_get` = `jmp getter` (the 21 patched read sites stay pointing at it; no addition, no double shift).
- A film reset (hold OK) goes through fl_set -> fl_sw -> fw_apply, so the camera gets the built shift back (om-emu: A5
  -> A3, no '*').
- No new hooks, no start-up work: fl_set (a pick), the half-press (HLS task), gx_map after the films are in, rc_go;
  none while a mode-dial switch waits (rc_pend). Stills ids only.
- Sizes: .ext1 1536 / 1744 (wb_get's body gone), .ext11 65376, .ext12 262048, .ext13 74304 / 81920.

**Tests (emu_test.py):** `film-wb-mode-and-kelvin-set-on-pick`, `film-wb-shift-set-in-the-camera-fine-tune`,
`film-wb-shift-counts-once`, `wb-reads-add-no-film-shift` (replaces `wb-shift-reads-follow-the-look`),
`film-keeps-a-wb-shift-changed-in-the-panel`, `picture-mode-row-shows-the-panel-wb-shift`,
`picture-mode-row-wb-shift-sets-the-camera`, `new-film-set-sets-the-film-wb`. Full suite on 1ab6f1b's firmware: 119 of
119 pass (exit 0). `--without` v0.40: six caught; the
mode-on-pick and counts-once guards pass on v0.40 too (v0.40 had both right). Driver: `expect:cap:FN:KEY=V`
(a capture WB read), `getv:IDS`, `pbytes:OFF:LEN`, `a1` in TRACE lines.

**Behaviour that differs from v0.40 (told to the owner):** Natural / Vivid / ... now shoot with the compensation
the last film left (before: none of the film's shift); a WB mode changed by hand no longer carries the film's shift
(that mode's own applies); RAW Data Edit may now use the camera's compensation rather than the film's (analysis,
not checked).

Package fix88-1 (VERSION "v0.40-dev fix88-1 (#88: film WB shift in the camera)", commit 1ab6f1b): E1479999.BIN
59147a14…6c4b, GUIDES.BIN 7f14900f…dca2; go-back v0.40 1e039ee2…1c37. Optional film sets for the camera test: the owner's
current set with FILM 14 Custom WB 3200 K A3 M2 and FILM 15 Shade G3, and the same set back (om-emu: FILM 14 on
screen gets 3200 K A3 M2 at the half-press that takes the set; FILM 15 Shade G3; back: Auto A1 G1; no '*').
