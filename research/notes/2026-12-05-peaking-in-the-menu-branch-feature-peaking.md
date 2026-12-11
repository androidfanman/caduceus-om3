---
date: 2026-12-05
status: emulator
areas: [buttons-dials, menus]
branch: feature/peaking-menu
seq: 270
---

## 2026-12-05: Peaking in the menu (branch `feature/peaking-menu`, on `experiment/fn-lever-31` 0508254)

Two rows added to the camera's own **MF Assist** page (AF tab › 7. MF › MF Assist, after Magnify, Peaking and Focus
Indicator), for the peaking a button switches on (a button set to Peaking):
- **Peaking at half-press:** Off (stock) / **Keep on** (peaking stays on while the shutter is half-pressed; off during
  the exposure, back after the shot) / **Half-press only** (after the button, peaking is drawn only while the shutter is
  half-pressed).
- **Peaking stays on:** Off / **On** (button peaking that was on comes back by itself after the menu, the super control
  panel, the mode dial, playback, a lens change; the button's own off stays off until it is pressed again or the power
  goes off; with a lens without contacts it comes on at the first half-press after power-on; photo modes only, not B).
- **PEAK** in the shooting screen's top row, in the [HDMI] indicator's place (the remaining movie time's spot), while
  the first row is not Off and the button's peaking is on (drawn or hidden). Our own lettering (`mkicons.peak_picture`),
  74 x 34 as the [HDMI] picture, swapped into that picture's descriptor; the camera's back with the row Off.

Status: **emulator only as a public build.** The same feature was camera-tested on the maintainer's own build on
2026-12-04 / 05 (OK on the rows, both kept over a real power-off, Keep on, Half-press only, Stays on, PEAK; together
with the Fn lever fl7 in one build). This branch's build: its camera test comes before the merge.

**The camera (stock 1.1):** the shooting sequence's entryREADY (0x60cc3a21, the half-press) calls
setPeakingInfo(this, 16, operation) at 0x60cc3c75; for operation 1 (peaking from a button) that sets restrict bit 16
and peaking is not drawn until startPeaking(16) clears it at the return to STANDBY. entryREADY_TRIG2 (the full press)
skips its own restrict for operation 1 with two branches (0x60cc49b1, 0x60cc505a). The GUI's MF Assist kind
(u32 0x62b7f7e8): 0 none, 1 / 2 the focus ring's own peaking, 3 the button's. The Peaking button's toggle: 0x610aae0f
(its OFF call, 0x6108dda6), start 0x6108dcc7 (d0 kind). The GUI task's message loop calls its first handler at
0x61081b5f; message 0x0300006d is the last one when the shooting screen is back.

**The code** (`firmware/src/peakmenu.s`, `peakhp.s`, `peakhooks.s`, `peakmenu.inc`; all in .ext16, section 4's gap,
loaded since v0.41-beta7; here .ext16 9,152 B, section 4 loaded to 0x60a92000; GX5 proved the room to 0x60ad8000):
- The rows: setting ids 0x7d80 / 0x7d81, answered by pk_w* in front of the facade's GetValue / SetValue / count /
  value by index / selectable / default words (`build.py` WORDS: every other id on to cv_get, si_sv, sl_cnt, sl_vbi,
  sl_sel, si_dfl as before). Strings 0x7f75..0x7f78 through st_stk -> pk_str -> fv_chk. `build.py peak_menu_rows`
  copies the page's item list (0x6158ddf4), row list (0x6152982a) and OK table (0x6150c5bc) into .ext16 with our two
  rows added and points the page's entries at the copies (menu table 0x6158f15c, row table 0x61529d24, OK descriptor
  0x6150f6a4); each stock table is checked first. Row 1 has its own three choices; row 2 the camera's Off / On list.
  OK on our rows calls pk_ok0 / pk_ok1 (the OK table's func), which step the value in place: no choice screen of its
  own; the page redraws the value (om-emu).
- Kept in the camera's settings store M at +0x3FF00 (16 B 'OMPM' + version + CRC-32 + the two values; after 'OM3S',
  apart from the Fn lever's 'OM3L' +0x3C400 and Film ISO's 'OMPL' +0x3CC00), written only while the camera is not
  saving M, with M's changed byte set: the camera saves it at the return to shooting and at power-off. No record or a
  bad one: both Off.
- `isocard.s pi_fchp` (lg_pr, every shutter event) calls pk_hp: the record read once a power-on; only once a row is
  not Off are the hooks put in (the start-up rule: nothing of ours before the first shutter event): seven call targets /
  branch bytes in the camera's RAM (pk_tab: 0x60cc3c75 -> pk_r1b, 0x60cc49ae / 0x60cc5057 one byte each, 0x60cc6399 ->
  pk_r3, 0x60ced7d5 -> pk_r2; pa_tab: 0x610aae0f -> pa_off, 0x61081b5f -> pa_pre), through the uncached view, under
  LOCK, every site's stock bytes checked before any write. The hooked routines read the rows each time they run
  (pk_on / pk_mode / pk_aon, uncached), so a change counts from the next half-press; with row 1 Off pk_r1 is the
  camera's own setPeakingInfo, with row 2 Off pa_chk wants nothing.
- PEAK: si_upd's last jump goes to pk_si (then fc_upd), which sets the [HDMI] indicator's field and clears the movie
  time's while the button's peaking is on (the updater's +2156); pk_pic swaps our picture into the [HDMI] descriptor
  at a shutter event and puts the camera's back with row 1 Off.
- The debug log: "Peaking: at half-press (0 Off, 1 Keep on, 2 Half-press only) N, stays on (0 Off, 1 On) N, hooks ...,
  half-presses that kept it ...; half-press only ..., half-presses that showed it ...; PEAK on the screen ...; always
  on: hooks, wanted, kind (3 on), brought back, refused, button offs", before Film ISO's line.

**Known (camera, 2026-12-05):** the rows govern the **button's** peaking only. In manual focus with an electronic lens
and the camera's own MF Assist > Peaking On, the camera's focus-ring peaking is on (MF Assist kind 1): the Peaking
button then ends it instead of starting the button's peaking, and our rows do not act on it. With MF Assist > Peaking
Off, Half-press only works in MF (owner: "that works!!"). Whether the ring's peaking should follow the rows too is open
(a behaviour change).

**om-emu tests (`tools/test/emu_test.py`, 24, `peaking-*`; CAMAPP=3 for the shooting sequence):** rows Off = stock
(sites stock, stopPeaking at the half-press); OK steps a row and both are kept over a power-off; OK after the last value
= Off; hooks only after the first half-press; Keep on keeps peaking while held and the full press stops it; the
camera's MF Assist > Peaking is not our switch; Half-press only (hidden at the button, shown at the half-press, hidden
at the release, stopped at the full press); PEAK with row 1 on, not with it Off, and while hidden; Stays on (back after
the menu, the panel, the mode dial, a lens change; the button's off stays off; not in video, not in B; on at power-on
with a manual lens, not with an AF lens; row 2 Off: the menu ends it; on with row 1 Off). The driver
(`session_ed1.mjs`) gained `CAMAPP=3`, `lenslock` and `KEY:down` / `KEY:up`.
**Camera-only:** peaking on the live view, the rows' look on the camera, M saved over a real power-off.
