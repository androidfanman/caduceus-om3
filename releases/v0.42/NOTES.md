# Caduceus for OM-3 v0.42

> **The SD card build is a beta (since 2026-12-29).** Some SD card test builds restart the camera right after
> switch-on, and the cause is not known yet ([#277](https://github.com/androidfanman/caduceus-om3/issues/277)).
> This version's SD card build may do it too. The firmware build does not use that start-up step and is not a beta.
> For everyday use, take the firmware build.

**Picture Mode in the camera's own look, black and white films, crop modes built in, faster photos, and one release
for both builds.** Everything merged since v0.41.1, the v0.42-beta test version included. Camera-tested on an OM-3
(2026-12-24).

**New in Picture Mode**
- **New pages and a new order** ([#152](https://github.com/androidfanman/caduceus-om3/pull/152), [#163](https://github.com/androidfanman/caduceus-om3/pull/163), [#169](https://github.com/androidfanman/caduceus-om3/pull/169), [#180](https://github.com/androidfanman/caduceus-om3/pull/180), by crombach): one Tone Curve row (Tone, Red,
  Green and Blue on one page; INFO steps through them), a Color Mix page, and Halation, Film Grain, Corrections
  (Noise Filter and Vignette) and Glow / Clarity each on one page, drawn in the camera's own style.
- **Color Channels and Color Filter** ([#158](https://github.com/androidfanman/caduceus-om3/pull/158), [#233](https://github.com/androidfanman/caduceus-om3/issues/233), [#237](https://github.com/androidfanman/caduceus-om3/pull/237) by crombach): Channel Swap is now called Color Channels.
  Its new B&W choice makes a black and white film, and the camera's own Color Filter page appears under it: eight
  filters, each with a level. Every COLOR and film keeps its own.
- **A Color Mix wheel** ([#234](https://github.com/androidfanman/caduceus-om3/issues/234), [#238](https://github.com/androidfanman/caduceus-om3/pull/238), by crombach): Color Mix has a wheel of its own that shows each mix's hue and
  strength. INFO steps red, blue, green.
- **Even Hue steps** ([#172](https://github.com/androidfanman/caduceus-om3/issues/172), [#189](https://github.com/androidfanman/caduceus-om3/pull/189), [#195](https://github.com/androidfanman/caduceus-om3/pull/195), [#200](https://github.com/androidfanman/caduceus-om3/pull/200)): each Hue step on the color wheel turns every color by about the
  same amount, and the H / S / L bars show the camera's real colors.
- **Clarity in live view** ([#216](https://github.com/androidfanman/caduceus-om3/issues/216), [#222](https://github.com/androidfanman/caduceus-om3/pull/222), by crombach), and quicker live view changes.
- **Picture Mode on a button** ([#137](https://github.com/androidfanman/caduceus-om3/issues/137)): a new choice in every stills Button Function list.

**New elsewhere**
- **Crop modes built in** ([#204](https://github.com/androidfanman/caduceus-om3/issues/204), [#210](https://github.com/androidfanman/caduceus-om3/pull/210)): 5:4, XPan and 21:9 work as if the camera had always had them. They stay
  set after switching off and in custom modes, and focus targets, subject frames (by feffef, [#197](https://github.com/androidfanman/caduceus-om3/pull/197)), Magnify,
  focus stacking and playback follow the crop. RAW Data Edit and JPEG Edit offer them too.
- **Faster photos** ([#217](https://github.com/androidfanman/caduceus-om3/issues/217), [#227](https://github.com/androidfanman/caduceus-om3/pull/227), by crombach): photos with Halation and Film Grain save sooner, above all in bursts.
- **A Caduceus level line** ([#167](https://github.com/androidfanman/caduceus-om3/issues/167), [#178](https://github.com/androidfanman/caduceus-om3/pull/178), [#186](https://github.com/androidfanman/caduceus-om3/pull/186), [#206](https://github.com/androidfanman/caduceus-om3/issues/206), [#235](https://github.com/androidfanman/caduceus-om3/pull/235)): a Level Gauge choice, Standard (the camera's own) or
  Caduceus, a horizon line that turns and moves with the camera. It turns green as soon as you are level side to
  side, and moves smoothly.
- **The look in each photo** ([#115](https://github.com/androidfanman/caduceus-om3/issues/115), [#192](https://github.com/androidfanman/caduceus-om3/pull/192), iancw's work): JPEGs shot on COLOR 1–4 carry the whole look as readable
  fields in the photo's XMP.
- **A clearer debug log** ([#230](https://github.com/androidfanman/caduceus-om3/pull/230), by crombach): one line format, warnings at the top, and the log from the time before
  kept as `CADPREV.TXT`.
- **Films:** Pro 400H and NPS 160 are regraded ([#205](https://github.com/androidfanman/caduceus-om3/issues/205), [#231](https://github.com/androidfanman/caduceus-om3/pull/231)), and the Hue numbers of
  Portra 400 and Gold 200 follow the new steps.

**Fixes**
- Long press and a second press work on the arrow buttons ([#213](https://github.com/androidfanman/caduceus-om3/issues/213), [#215](https://github.com/androidfanman/caduceus-om3/pull/215), by crombach).
- A film's WB shows a `*` only when you changed its shift ([#208](https://github.com/androidfanman/caduceus-om3/issues/208), [#218](https://github.com/androidfanman/caduceus-om3/pull/218), by crombach).
- A COLOR's `*` and Reset count Color Mix, the curves, Color Channels, Film Grain and Halation Radius ([#201](https://github.com/androidfanman/caduceus-om3/issues/201), [#211](https://github.com/androidfanman/caduceus-om3/pull/211),
  by crombach). No false `*` on a film after its mix or curves were set back ([#161](https://github.com/androidfanman/caduceus-om3/pull/161)).
- The Border band stays off Device Connection and other screens without a live picture ([#207](https://github.com/androidfanman/caduceus-om3/issues/207), [#212](https://github.com/androidfanman/caduceus-om3/pull/212), by crombach).
- Lowest S/S and ISO-A Upper Limit are marked on their dial at viewfinder Styles 1 and 2 ([#198](https://github.com/androidfanman/caduceus-om3/issues/198), [#199](https://github.com/androidfanman/caduceus-om3/pull/199), by feffef).
- The AF area in bursts, the position guide and Magnify are right in the crop modes ([#220](https://github.com/androidfanman/caduceus-om3/issues/220), [#228](https://github.com/androidfanman/caduceus-om3/pull/228)), and the full Super
  Control Panel names them ([#184](https://github.com/androidfanman/caduceus-om3/issues/184)).
- Custom modes saved on stock firmware keep the films' settings and WB ([#173](https://github.com/androidfanman/caduceus-om3/issues/173), [#174](https://github.com/androidfanman/caduceus-om3/issues/174)).
- SD card build: the ▲ and ◀ Button Function lists no longer open blank, and live view starts in the saved crop.

**Different from v0.41.1**
- The Picture Mode rows are in a new order and look different.
- **Glow / Clarity:** plus is now Clarity and minus is Glow. Your saved settings keep their look.
- **Halation Radius** no longer has Bloom. A film set to Bloom uses Medium.
- Hue settings in looks you made yourself turn by the new, even amount, usually a few degrees different per step.
- The H / S / L row opens on Hue, not Saturation.
- A second press of an arrow button turns Focus Stacking, Multiple Exposure and the brackets off. Keystone Comp.,
  Flicker Scan and REC can no longer be set on an arrow; the other buttons keep them.
- If you had 5:4, XPan or 21:9 set, the camera starts once in 16:9: set it again.
- In a custom mode saved on stock firmware, a film uses its own WB, not the one saved in the mode.

**One release, both builds.** The launcher asks which you want: the firmware build (Caduceus written into the camera's
firmware) or the SD card build (beta; only a small loader is flashed; Caduceus is read from the card at each switch-on,
about a second and a half later). **SD card build (beta): the loader is new, so flash it once**, also from v0.42-beta.

**Firmware Version screen:** shows "Caduceus : 0.42".

**Make it and copy it:** download `caduceus-om3-v0.42-install.zip`, run the launcher and choose the build (or
`python3 firmware/patch.py --release v0.42`, with `--sd` for the SD card build). Copy `DCOLYMP` and `OM3MOD` to the top
of the card and flash it: hold OK, then switch the camera on. **Updating with your own films on the card:** the
launcher asks before replacing them (Enter keeps yours). Copying by hand, copy `DCOLYMP` and `OM3MOD/CODE.BIN`, and for
the SD card build also `OM3MOD/CORE.BIN`, `CADUCEUS.BIN` and `SDFULL.BIN`. Your films, changes, custom modes and settings
stay in the camera. After flashing, delete `DCOLYMP/E1479999.BIN` from the card.

**Going back:** first set Image Aspect to 4:3 if it is 5:4, XPan or 21:9, in each custom mode too. Then make v0.41.1 (or
v0.41.1-sd) and copy its `DCOLYMP` and card files.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
