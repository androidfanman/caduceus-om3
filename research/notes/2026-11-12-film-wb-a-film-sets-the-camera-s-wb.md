---
date: 2026-11-12
status: emulator
areas: [films, tone-colour]
seq: 51
---

## Film WB: a film sets the camera's WB (2026-11-12; emulator, probe w1)
- Owner: films carry a Kelvin; set on the camera (a new WB row) and later in the Control Panel; values as the
  camera's own Custom WB (2000..14000 K, 100 K steps); a film or COLOR without one sets **Auto WB**.
- Settings (om-emu, confirmed by the camera's own super control panel): **1578 = stills WB mode** (the 13-entry table
  0x615d1944 {mode, stills A-B id, movie id}: 0 Auto, 6 Sunny, 8 Shade, 7 Cloudy, 1 Incandescent, 3 Fluorescent,
  18 Underwater, 17 Flash, 13..16 one-touch 1..4, **9 = CWB**), **107 = Custom WB Kelvin** (sget 5400 = its default;
  519 / 520 also read 5400: probably the RAW-edit pair, as the E-P7's 520 / 521). 1579 = movie WB mode.
- In om-emu the stock getter / facade setter hang for 1578 when called from the debugger (as 901), and the WB screen's
  reads do not pass sl_get after it opens; writing through the settings manager from our code works.
- Probe w1 (branch experiment/film-wb-w1): fl_set -> fw_probe (ext12): film on COLOR k -> manager(107, 3000 + 1000 k),
  manager(1578, 9); COLOR k itself -> manager(1578, 0). om-emu: after picking FILM 3 on COLOR 1 the super control
  panel reads **CWB 3000K**; scrolling the Picture Mode list applies each entry live (fw_probe runs per step).
  Package E1479999.BIN d5bd54cf…, GUIDES.BIN 0267380d….
- **w1 camera (owner, 2026-11-12):** picking FILM 1 sets **CWB 3000K** on the camera (camera-tested), but changing the
  WB afterwards **snaps back to 3000K**: fw_probe ran on every setting-901 write, not only when the selection changed.
  Owner: the list is COLOR 1-4 then FILM 1-20 (describe tests by FILM number; FILM 1-5 = COLOR 1's looks internally).
- **Probe w2** (experiment/film-wb-w1): fl_set keeps the look before in its (24,sp) (unused on the COLOR path) and
  passes it to fw_probe, which returns when the look is the same and sget(111) is already COLOR k's picture mode (the
  camera writes 901 again at each half-press: caller 0x60ae741e). om-emu: FILM 3 -> CWB 3000K; WB changed by hand
  stays after two half-presses; FILM 20 -> 6000K; COLOR 4 -> Auto. Package E1479999.BIN b7923634…, GUIDES.BIN a3412046….
- **w2 camera (owner, 2026-11-12):** a WB set by hand now stays (camera-tested), until another film is picked.
  Owner: "Ideally it will keep its balance when changed so you can go back to it. like it does for hsl": **each film
  (and COLOR) remembers the WB last used on it**. New design (w3): no WB row; the camera's own WB controls are the UI.
  When the look or picture mode changes (fl_set), the camera's WB (1578 mode, 107 Kelvin for CWB) is first kept in the
  slot of the COLOR being left, then the new look's stored WB is set (none / Auto -> Auto). Stored as balanced base-11
  digits (v = lo + 11 hi, lo / hi -5..5, so zero bytes = none and every firmware's range check passes): slot
  +34 / +35 Kelvin v = (K - 2000) / 100 - 60 (CWB only, else 0), +36 / +37 mode code = index in the 13-mode table
  (0 = Auto / none); LOOKS / EDITS record +59..+62 (pf_bt pairs, so EDITS, the film's '*' and the hold-OK reset follow).
- **w3 (feature branch; VERSION "v0.28-dev (film WB w3)"):** fl_set at its COLOR path: fw_keep (frame 48) sees a change
  (look, or picture mode via sget(111) vs fl_cvt[k]) and first keeps the camera's WB in the slot of the COLOR being
  left (sget(1578) -> its index in table 0x615d1944, Auto -> 0; CWB also sget(107) -> v), P+DIRTY; fl_sw then saves a
  film being left with it; at label 4 fw_apply (frame 32) sets the new look's stored WB through the manager (Kelvin
  first for CWB; none -> Auto). pf_bt + (59,10) (60,11) (61,12) (62,13), loops to pf_bt+42, fl_live 21 pairs, fl_fch
  bytes 0..62, pf_lo -5 for +59..+62. Bugs met on the way (om-emu): `sget` does not keep a2 (fw_keep saves P in a
  local); a frame's locals must stay below the saved registers (`call f,[d2,d3,a2,a3],N` keeps them in the top 16 B
  of N: fw_keep 28 -> 48, fw_apply 20 -> 32; the w1 / w2 probes had the same fault, harmless there by luck).
  om-emu: FILM 3 Auto -> Sunny by hand -> FILM 7 Auto -> FILM 3 again **Sunny 5300K and FILM 3***; FILM 3 CWB 5400K
  -> FILM 7 Auto -> FILM 3 **CWB 5400K**. Package E1479999.BIN 9b73b5a0…, GUIDES.BIN 8d8d8c4b… (LABELS / TONES as t2).
  Not done: the Control Panel's WB fields (with its v0.28 work), the photo code (EXIF) does not carry it.
- **w3 camera (owner, 2026-11-12):** the film the camera is left on keeps its WB over a power cycle; **the others come
  back on Auto**. Cause: tw_san (the EDITS.BIN clean-up at load) cleared record +57..+62 as "unused", so every film
  saved in EDITS.BIN lost its **film WB, Halation and Tone Balance** at each power-on (the current look lives in the
  BUNDLES slot, which sd_san checks by range instead). **w4:** tw_san clears each of +57..+62 only when outside -5..5
  (+63 as before). om-emu (two sessions, the card saved between them: FILM 1 Sunny -> FILM 2 -> save -> restart ->
  FILM 1): w3 Auto, **w4 Sunny 5300K**. Package E1479999.BIN e9820df4…, GUIDES.BIN f76e06be….
- **w4 camera (owner, 2026-11-12): "that worked perfectly!"** Each film keeps its WB (Custom WB Kelvin and presets)
  over film switches and power cycles, and a film without one gets Auto (camera-tested). Film WB is done on the camera
  side; the Control Panel part (WB per film in the editor, export of +59..+62 for v0.28) remains, and per-film exposure
  compensation / ISO are not started.
