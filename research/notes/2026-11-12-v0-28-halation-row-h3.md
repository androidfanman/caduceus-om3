---
date: 2026-11-12
status: emulator
areas: [halation, menus, releases]
branch: feature/v0.28-halation
seq: 47
---

## v0.28 Halation row h3 (2026-11-12; emulator only; branch feature/v0.28-halation)
- Owner: halation gets its own Picture Mode row, 0..5, with or without Glow.
- Storage: BUNDLES slot **+30** (the shared layout's `vignette`, range -5..5 in every OM-3 firmware, unused on the OM-3:
  going back to v0.27.1 keeps BUNDLES valid); LOOKS / EDITS record **+57** (pf_lo -5: accepted -5..5 with no code
  change; firmware before v0.28 rejects a LOOKS.BIN with +57 != 0, so the Control Panel gates it by firmware).
  pf_bt + (57 -> slot 30), both loops to pf_bt+32 (film -> slot, slot -> EDITS record); fl_xr row 13 (HLB) = (57, 30),
  rows up to 13 with 12 (WGB) skipped. fl_live / fl_fch (the film list's FILM*) still compare only up to Sharp, as for
  split toning (not changed: old EDITS records could mark films changed).
- Row: HL_IT 5380 (key 5374), bars HLB 0x7ed0 + k, class 12 (value slot +30, count 6, lowest 0: 0..5), title
  ST_HAL "Halation", left icon IC_HL = IC_F0 ("Halo", mkicons PICTURES[12], Frame Off's old place; ic_list 10
  entries, the layout records' choice count 9 -> 10), it_tab 26 entries, the slider cases as Glow's (bar as
  Blacks / Whites, readout glyphs, rv_chk, stp). pm_list: ... Glow / Clarity, Halation, Film Grain.
- ext11 was full (96 B): ic_pay (the row pictures, now 16384 B) moved to ext12 -> ext11 51088 of 65536 B.
- Photo path (block): xb_cap: Halation > 0 with Glow 0 -> the Soft Focus passes (flag 0x80); xb_wt: our looks with
  Glow 0 -> w 1024 (the sharp image unchanged; was: only with Grain); xb_gs: the level from slot +30 (1..5).
- om-emu: the row shows ("Halo ±0" in the column; "Halation" title, slider, readout); dial steps 0..5 (below 0
  refused), "+1" shown and BUNDLES slot +30 = 1 saved at the half-press; a LOOKS.BIN with record 0 +57 = 3 is
  accepted (LPTR set, COLOR 1 = look 1) and the row shows '*' (slot 0 vs film 3). Not reachable in om-emu: the film
  -> slot copy through fl_set (setv 901 runs om-emu out of memory), the capture path (camera test). Static: pf_bt,
  pf_lo, fl_xr and the loop ends checked in the image. Cosmetic: the bar is the -5..+5 one (0 in the middle).
- **h3 camera (owner, 2026-11-12):** CADLOG "v0.28-dev (halation row h3)", 41 events; PB122268..273: Halation alone on
  the white lamp (268 / 269: a clear red-orange halo without the soft glow), with Glow (270), Glow alone (271: no
  red halo), with grain (272), daylight (273: none). No freeze. BUNDLES at the end: COLOR 1 Halation 5, Grain 3.
  Owner: (1) changing only Halation gives no '*' on the FILM 1 entry; (2) the halo "has too much of a sudden cut
  off": PB122269 Cr by distance from the shade peaks ~+35 at 120-140 px and falls +30 -> +7 between 180 and 300 px.
- **h4:** (1) fl_live compares all 16 pf_bt pairs (was 11) and fl_fch bytes 0..57 (was 0..52): the film list's '*'
  follows split toning and halation too. (2) Two layers: E blurred 3 times (tight) and a copy 10 times (broad, a
  third malloc), mixed 50/50 (MIX 128), K 900, gmax 43 / 78 / 113 / 156 / 208. On PB122271 (Glow only) at strength 5
  the half-strength distance moves from ~260 to ~400 px and the tail fades out past 600 px (a 3 + 14, 40/60, K 1200
  variant was softer still). `hl_blur` (one layer, frame 48) replaces the inline loops; hl_run frame 124.
  om-emu: the 8 frames bit-exact with the model; steps +25 % on night frames (29.7 M for 1.8 MP at strength 5).
- **h4 camera (owner, 2026-11-12):** "the fade looks good now"; saves "a little slow, but manageable"; bursts still
  work. FILM 1* now shows in the Picture Mode list, but not on the super control panel.
- **h5:** the quick menu (super control panel) cell is ours (fl_scp -> fl_pcp draws "FILM N"); its stock '*' variant
  ids (15750..15753) follow COLOR k's own settings (fl_pmod, film test 6) and were drawn without a star, so a changed
  film never showed one there. Now fl_pcp asks fl_fch (as the list cell) and draws "FILM* N" (layout fl_LS1, word
  picture mkicons.sp_star_word, the asterisk in the quick menu's lettering) when the film is changed; the drawn key
  is N | star << 8, so it redraws when that flips. The shooting screen's label (fl_lvp) stays without a star.
  om-emu: super control panel with FILM 1 on COLOR 1: "FILM*1" when the film differs from how it was built,
  "FILM 1" with a neutral record equal to the slot. New picture: "FILM*" (quick menu) - owner to approve.
- **h5b (owner: "it should look like FILM 1*"):** the star moves after the number. fl_sp gains an optional trailing
  picture (layout words +48..+60: picture, bytes a row, ink width, gap; 0 = none for fl_LS / fl_LVL), counted in the
  centring and drawn after the last digit; fl_LS1 = fl_LS's "FILM" + digits + the quick menu's '*' (mkicons.sp_star,
  gap SP_DGAP). Direct calls of fl_sp (om-emu, decoded): "FILM 1*", "FILM 12*" (centred), "FILM 7" (plain layout);
  the super control panel shows "FILM1*" / "FILM1" for a changed / unchanged film.
