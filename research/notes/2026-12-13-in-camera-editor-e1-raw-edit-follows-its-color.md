---
date: 2026-12-13
status: emulator
areas: [films, grain, debug-log, code-space]
branch: feature/incamera-editor
---

## In-camera editor e1: our film code follows the RAW Data Edit's own COLOR (emulator only, camera test pending)
Owner (2026-12-13): "open a raw photo and apply one of the film sims (1-20 or color 1-4)"; stage 1 first (the edit's
COLOR fully, the missing grain), plus research on listing FILM 1-20 in the editor. Builds on
[the analysis](2026-12-13-raw-data-edit-and-jpeg-edit-with-films.md).

**Change (firmware/src/rawedit.s, ext11; code block xblock.s)**
- `dv_note` (called first thing in `xb_cap`, a0 = the capture block CP): `dv_k` = CP+37719 when CP+37689 = 11 and
  that COLOR is not the camera's (getter 63153); else 0. While shooting CP is the population's copy of the settings,
  so `dv_k` stays 0 and nothing changes there.
- `dv_col` (a0 = request R): `dv_k` for a still development (R+14 = 0x1000, the gate split toning and live look
  already use), else the getter 63153. Now asked by `hl_pp` (R = d3: the builder's call site 0x60518615 passes the
  request there), `tone` (R = a1), `st_run` (C at (12,sp), R = C+4) and `mx_go` (R at (96 + MXF,sp)). Each site
  shrank: `mov R,a0; call dv_col` in place of the 13-byte getter call.
- Code block: `xb_slotc` = `xb_slot` through `dv_cst` (`dv_k` when set, else the getter), for the still-only paths:
  `xb_cap`, `xb_gs`, `xb_tex`, `xb_wl`, and `xb_wt` for combiner 11 (stills; combiner 12, live view, keeps
  `xb_slot`). `xb_lv` (live view) and `xb_nr` (the capture population's property reads, which run before `xb_cap`)
  keep the camera's COLOR.
- `ex_fill` (EXIF ImageDescription / photo code): CP's own picture mode and COLOR first (`dv_cp`), the settings as
  before when CP is not on COLOR 1..4. The block at the EXIF fill's (8,sp) is taken to be CP: the same function family
  reads its +37689 / +37719 for the EXIF picture-mode codes (0x6045687f, 0x604568fd) (analysis).
- `lg_pr` clears `dv_k` at every shutter event (`dv_hp`): a later photo that skips `xb_cap` never sees an old edit's
  COLOR.
- Not changed: `fw_wbg` (the film's WB shift) still reads the camera's picture mode and COLOR; whether RAW Data Edit
  even reads those WB keys (or its Custom set's) is not known.
- Debug log: a new line "In-camera editor (e1): last photo made: picture mode, COLOR (camera's COLOR); photos on
  another COLOR, film code on the photo's COLOR, other passes (last type R+14); grain path, still type, job key". Grain
  path marks (`RTR` -> `re_mk`): 1 `xb_cap` COLOR look, 2 Grain on it, 4 `xb_wl` COLOR job, 8 `xb_wl` asked for the
  texture, 16 `xb_su` COLOR job, 32 `xb_tex` Grain, 64 past the still-type checks, 128 texture made. Still type =
  `xb_tex`'s S+4+40 word (its checks skip 0x10 / 0x20 / 0x40 / 0x100 / 0x30-0x31 types: a guess for the 2026-11-27 miss).

**Space**: GUIDES.BIN 14808 -> 14976 B; the built-in GUIDES / LABELS / TONES now end at 0x60f82ff0 of 0x60f83000
(16 B left there: any code-block growth on another branch collides with this one). ext13 81920 of 81920 (+14 B: the two
calls in `lg_pr` / `lg_sum`). ext11 +768 B (34672 of 65536). ext1, ext5 smaller.

**Emulator**: test `raw-edit-film-code-follows-the-photos-color` (camera on COLOR 1, H/L look on COLOR 2 only):
`dv_note` on a CP of COLOR 2 sets `dv_k` 2, of COLOR 1 or MONO 0; `hl_pp` with R+14 0x1000 applies COLOR 2's look,
with 0x0030 (live view) does not, nor on a COLOR 1 photo; `dv_cp` 3 / 0 / 0 for COLOR 3, MONO, COLOR 5; `dv_hp`
clears. `hue-lightness-follows-the-look` still passes.

**FILM 1-20 in the editor (research, analysis)**: the Picture Mode list's films are extra records on setting 901's
value list (COLOR 1-4 = values 54 / 55 / 56 / 64, availability ids 1072..1075, records at 0x6152f850; table
0x6152f8a0). Other {picture-mode value, id} tables hold COLOR 1-4 too: 0x605dfe04.. (all modes, read from 0x603ff045 /
0x60400b7d), 0x6153013c.. (from 0x611b504f / 0x611b5200, next to the list builder 0x611b3250), 0x61645af0.. (from
0x612ccc13). Which one the edit's Custom Picture Mode uses is not settled; if it is 901's own list, the films already
show there (asked of the owner in the camera test).
