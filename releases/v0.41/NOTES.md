# Caduceus for OM-3 v0.41

**New Picture Mode pages, Film ISO, peaking from the menu, the Fn lever keeping Drive and Subject Detection, Dial
Swap, dial control of ISO-A Lowest S/S and Upper Limit, Channel Swap, one films file, and many fixes.** Everything from
the v0.41 test versions (alpha, beta to beta9), each camera-tested, plus the Border band preview, one films file and
Channel Swap. This package is the camera-tested v0.41-rc1 build under its release name (2026-12-11).

**New since v0.40.3**
- **Picture Mode pages** (alpha, beta): the colour wheel has an H / S / L bar for the selected colour ("Sat. All" moves
  all 12); Highlight & Shadow is a five-point tone curve with Blacks and Whites as its ends; Split toning is its own row
  with Shadows, Balance and Highlights (Tone Balance on Balance). INFO hints show on the bars.
- **Photo code om3.2** (beta): each film photo's code also carries the RGB curves, Color Mix, Film Grain's exact
  strength and Grain Size. LookLab and the developer kit read it and the old code.
- **Grain and radius from LookLab** (beta6): `CURVES.BIN` carries each film's Film Grain, Grain Size and Halation
  Radius.
- **Swapping cards swaps films** (beta7): a card's films are taken at the first half-press whenever they differ from
  the camera's.
- **Film ISO** (beta8): a film can carry its own ISO (L80, L100, 200 to 102400), held while that film is the Picture
  Mode in the photo modes. Set each film's ISO in LookLab. Needs this version's `CODE.BIN` in `OM3MOD`.
- **Peaking from the menu** (beta8): two rows at the bottom of AF › MF › MF Assist for the peaking a button switches
  on: **Peaking at half-press** (Off, Keep on, Half-press only) and **Peaking stays on** (Off, On); **PEAK** shows on
  the shooting screen while it is on.
- **The Fn lever keeps Drive and Subject Detection**
  ([#31](https://github.com/androidfanman/caduceus-om3/issues/31), beta8): each lever position remembers its own in
  the photo modes.
- **Dial Swap** (beta9): a Button Function that gives the dials their Fn lever position-2 jobs, and back.
- **ISO-A Lowest S/S and ISO-A Upper Limit on a dial in A** (beta9 / b9.1): the camera's own Auto ISO minimum shutter
  speed and upper ISO limit, stepped with a dial, shown lit with the dial's mark.
- **The whole Border band in live view** ([#127](https://github.com/androidfanman/caduceus-om3/issues/127), by
  crombach): the band shows in live view, in the viewfinder at every EVF Style, and on the COLOR / FILM pages.
- **Cross and Ticks** in Displayed Grid ([#104](https://github.com/androidfanman/caduceus-om3/issues/104), beta4).
- **Remaining Movie Time** is its own screen-info row (beta2).
- **Channel Swap** (new in v0.41): a new last row in COLOR 1-4 › Picture Mode with Off, R-G, G-B, R-B, GBR and BRG. It
  swaps the camera's colour channels before the film's colour mix, for false-colour looks such as infrared film (with
  R-G, green leaves turn red). Photos only. A film from LookLab can carry its own swap (under Color Mix).
- **One films file** (new in v0.41): the films and everything that goes with them (`LOOKS.BIN`, `NAMES.BIN`,
  `CURVES.BIN`, `FILMISO.BIN`) are in one card file, `OM3MOD/FILMS.BIN`, and Film ISO's code is `CODE.BIN` (was
  `ISOLOCK.BIN`). A card with the separate files still works. LookLab writes `FILMS.BIN` with "v0.41 or later" under
  Export › Firmware on the camera.

**Fixed since v0.40.3**
- C5 brings back its own films at a dial turn, follows Save Settings: Hold, and gets Color Mix and the RGB curves
  ([#116](https://github.com/androidfanman/caduceus-om3/issues/116),
  [#117](https://github.com/androidfanman/caduceus-om3/issues/117)).
- XPan kept after a half-press at start-up ([#105](https://github.com/androidfanman/caduceus-om3/issues/105)).
- No restart with Film Grain and ART BKT: ART BKT no longer offers COLOR 1-4
  ([#114](https://github.com/androidfanman/caduceus-om3/issues/114)).
- No restart loop when switched on at the viewfinder
  ([#124](https://github.com/androidfanman/caduceus-om3/issues/124)).
- A card's `CURVES.BIN` that fits none of your films no longer flattens their curves
  ([#125](https://github.com/androidfanman/caduceus-om3/issues/125)).

**Different from v0.40.3**
- A card's films (`FILMS.BIN`, or `LOOKS.BIN`) replace the camera's whenever they differ: keep films only on cards
  whose films you want.
- With both, a part in `FILMS.BIN` wins over the separate file of the same name.
- Film ISO's code file is `CODE.BIN`: a card with only `ISOLOCK.BIN` has no Film ISO on this firmware. The launcher's
  copy to the card takes off the old separate files and `ISOLOCK.BIN` once `FILMS.BIN` and `CODE.BIN` are there.
- A `CURVES.BIN` (or `FILMS.BIN`) with a Channel Swap set is refused whole by firmware up to v0.41-beta9.
- Picture Mode has the Channel Swap row at its end; the Blacks / Whites and Tone Balance rows live on the new pages.

**Film Rolls is not in this version:** it is being reworked.

**Known:** with the viewfinder set to EVF Style 1 the view is shifted off centre. RAW Data Edit of a film's RAW came
out without its Film Grain once on the camera: shoot JPEG or RAW+JPEG for the full film look.

**Firmware Version screen:** shows "Caduceus : 0.41".

**Make it and copy it:** download this version's install zip, run the launcher and press Return (or
`python3 firmware/patch.py --release v0.41`). Copy `DCOLYMP` and `OM3MOD` to the top of the card and flash it (hold
OK, then switch the camera on; it can take up to about five minutes). `OM3MOD` holds the 20 films (`FILMS.BIN`) and
Film ISO's code (`CODE.BIN`). **Updating with your own films on the card:** the launcher asks before replacing them
(Enter keeps yours); copying by hand, copy only `DCOLYMP` and `OM3MOD/CODE.BIN`, or Save to card from LookLab
afterwards. Your changes, custom modes, button settings and screen-info choices stay in the camera.

Going back: make v0.40.3 (or a v0.41 test version) and copy its `DCOLYMP`.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
