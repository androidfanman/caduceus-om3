# Caduceus for OM-3 v0.41-beta6 (test version)

**Your films' Film Grain, Grain Size and Halation Radius now come with them from LookLab.** A test version (a GitHub
pre-release): v0.40.3 stays the current version. v0.41-beta5 plus this change, camera-tested on an OM-3 (2026-12-01).

**New: grain and radius in the card files**
- Until now the looks file had no place for Film Grain 1 and 4, Grain Size or Halation Radius, so you set them on the
  camera after loading your films. Now `CURVES.BIN` carries all three for each film.
- In [LookLab](https://androidfanman.github.io/caduceus-om3/looklab/), choose **"v0.41-beta6 or later"** under
  Export › Firmware on the camera, then save to the card. At the first half-press the camera takes them with the films.
- A film's grain and radius from the file stay in step with the file until you change them on the camera; after that
  they're yours, as with the curves and Color Mix.
- **Different from before:** resetting a whole film gives back the film's own Halation Radius (not always Bloom), and
  the `*` marks on Film Grain, Grain Size and Halation Radius compare against the film's own values.
- Firmware up to v0.41-beta5 refuses the new `CURVES.BIN`. For older firmware keep choosing "v0.28 or later" in
  LookLab, which writes the old file.

**Film Rolls is not in this version** (as in beta5): it is being reworked.

**Known: EVF Style 1 does not work correctly.** With the viewfinder set to Style 1, the view is misaligned
(shifted off centre). We are looking for a fix.

**Known, being looked into:** RAW Data Edit of a RAW taken with a film came out without its Film Grain once on the
camera. Shoot JPEG or RAW+JPEG for the full film look.

Everything else is as in [v0.41-beta5](../v0.41-beta5/NOTES.md).

**Firmware Version screen:** shows "Caduceus : 0.41-b6".

**Start-up:** nothing of ours runs while the camera starts, and it copies as much at switch-on as v0.41-beta5. Video
is unchanged.

**Make it and copy it:** run the launcher from this version's download and press Return (or
`python3 firmware/patch.py --release v0.41-beta6`). Copy `DCOLYMP` and flash it (hold OK, then switch the camera on;
it can take up to about five minutes). Your films, changes, custom modes, button settings and screen-info choices
stay in the camera.

Going back: make v0.41-beta5 or v0.40.3 and copy its `DCOLYMP`. A `CURVES.BIN` saved for beta6 is refused there:
save it again from LookLab with "v0.28 or later".

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
