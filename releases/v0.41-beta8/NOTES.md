# Caduceus for OM-3 v0.41-beta8 (test version)

**Peaking from the menu, the Fn lever keeps Drive and Subject Detection, and Film ISO.** A test version (a GitHub
pre-release): v0.40.3 stays the current version. v0.41-beta7 plus these three, camera-tested on an OM-3 (2026-12-06).

**New: peaking from the menu**
Two rows at the bottom of the camera's own **MF Assist** page (AF tab › 7. MF › MF Assist). They change how the peaking
you switch on with a button (a button set to **Peaking**) behaves:
- **Peaking at half-press:** **Off** (as the camera came: peaking goes off when you half-press), **Keep on** (peaking
  stays on while you half-press; it goes off for the shot and comes back after), or **Half-press only** (after the
  button, peaking shows only while you half-press).
- **Peaking stays on:** **On** brings the button's peaking back by itself after the menu, the control panel, the mode
  dial, playback or a lens change. Pressing the button again switches it off. With a manual lens (no contacts) it
  comes on at the first half-press after you switch the camera on. Photo modes only.
- **PEAK** shows in the top row of the shooting screen while the first row is not Off and the button's peaking is on.
- Press **OK** on a row to step to its next choice. Both rows start Off, and the camera keeps your choices.
- **Known:** the rows work on the **button's** peaking only. With the camera's own MF Assist › **Peaking** On, the
  focus ring's peaking comes on by itself in manual focus and the Peaking button switches it off. Set it to Off if
  you want the button and these rows to decide.

**New: the Fn lever keeps Drive and Subject Detection ([#31](https://github.com/androidfanman/caduceus-om3/issues/31))**
- Each position of the Fn lever remembers its own **Drive** mode and **Subject Detection**, as the camera already does
  for the AF settings in mode2. Set them any way you like while the lever is on a position; flip the lever and the
  other position's come back. Moving the lever while the camera is off works too.
- Photo modes only (P, A, S, M, B and the custom modes): in video and S&Q the lever does what the camera does. Nothing
  happens with Fn Lever Function set to Off, or with the lever used as a power lever.
- **Different from before:** it is always on, there is no switch. Until you set them apart, both positions have the
  same Drive and Subject Detection.

**New: Film ISO**
- A film sim can have an ISO of its own, like a roll of film (L80, L100, 200 to 102400): while that film is the Picture
  Mode, the camera holds its ISO in the photo modes, and gives your own ISO back with a film that has none.
- It needs two files in `OM3MOD` on the card: `ISOLOCK.BIN` (its code, made with this version: the launcher puts it in
  `OM3MOD`) and `FILMISO.BIN` (each film's ISO). Without the files the camera works as before.
- **Set each film's ISO in [LookLab](https://androidfanman.github.io/caduceus-om3/looklab/)** (since 2026-12-06): the
  **Film ISO** row under the film's name. Choose **"v0.41-beta8 or later"** under Export › Firmware on the camera, then
  Save to card: LookLab writes `FILMISO.BIN` with your films. LookLab's file is made the same way, byte for byte, as
  `card/mkfilmiso.py` makes it; a card written by LookLab itself has not been tried on a camera yet, so please report
  anything odd.

**Film Rolls is not in this version** (as in beta5): it is being reworked.

**Known: EVF Style 1 does not work correctly.** With the viewfinder set to Style 1, the view is misaligned
(shifted off centre). We are looking for a fix.

**Known, being looked into:** RAW Data Edit of a RAW taken with a film came out without its Film Grain once on the
camera. Shoot JPEG or RAW+JPEG for the full film look.

Everything else is as in [v0.41-beta7](../v0.41-beta7/NOTES.md).

**Firmware Version screen:** shows "Caduceus : 0.41-b8".

**Start-up:** nothing of ours is read or written while the camera starts. At the end of start-up, in a photo mode, the
Fn lever's position is checked once. Video is unchanged.

**Make it and copy it:** run the launcher from this version's download and press Return (or
`python3 firmware/patch.py --release v0.41-beta8`). Copy `DCOLYMP` and `OM3MOD` to the card and flash it (hold OK, then
switch the camera on; it can take up to about five minutes). Your films, changes, custom modes, button settings and
screen-info choices stay in the camera.

Going back: make v0.41-beta7 or v0.40.3 and copy its `DCOLYMP`.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
