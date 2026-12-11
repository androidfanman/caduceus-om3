# Caduceus for OM-3 v0.41-beta7 (test version)

**Swapping cards now swaps films.** A test version (a GitHub pre-release): v0.40.3 stays the current version.
v0.41-beta6 plus this change, camera-tested on an OM-3 (2026-12-01).

**Changed: the camera takes a card's films whenever they differ from its own**
- Since v0.29 the camera took a card's `LOOKS.BIN` only if it had never had that set. Going back to an earlier set (for
  example a second card with other films, or your own films after trying others) did nothing.
- Now it takes the card's films at the first half-press whenever they differ from the films it has. Keep 20 films on
  one card and 20 others on another, and swapping cards swaps them. The same card again changes nothing, so a card left
  in the camera doesn't reload its films each time.
- **Different from before:** a `LOOKS.BIN` left on any card (an old one, or the release's standard films) replaces your
  films when its films differ. Keep a `LOOKS.BIN` only on cards whose films you want. Films that are the same in both
  sets keep the changes you made on the camera.

**Film Rolls is not in this version** (as in beta5): it is being reworked.

**Known: EVF Style 1 does not work correctly.** With the viewfinder set to Style 1, the view is misaligned
(shifted off centre). We are looking for a fix.

**Known, being looked into:** RAW Data Edit of a RAW taken with a film came out without its Film Grain once on the
camera. Shoot JPEG or RAW+JPEG for the full film look.

Everything else is as in [v0.41-beta6](../v0.41-beta6/NOTES.md), including Film Grain, Grain Size and Halation Radius
from LookLab ("v0.41-beta6 or later" under Export › Firmware on the camera).

**Firmware Version screen:** shows "Caduceus : 0.41-b7".

**Start-up:** nothing of ours runs while the camera starts, and it copies as much at switch-on as v0.41-beta6. Video
is unchanged.

**Make it and copy it:** run the launcher from this version's download and press Return (or
`python3 firmware/patch.py --release v0.41-beta7`). Copy `DCOLYMP` and flash it (hold OK, then switch the camera on;
it can take up to about five minutes). Your films, changes, custom modes, button settings and screen-info choices
stay in the camera.

Going back: make v0.41-beta6 or v0.40.3 and copy its `DCOLYMP`.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
