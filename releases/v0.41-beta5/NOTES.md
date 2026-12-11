# Caduceus for OM-3 v0.41-beta5 (test version)

**No more restart loop when you switch on at the viewfinder (#124), your films keep their curves with another card
(#125), and Film Rolls is left out for now.** A test version (a GitHub pre-release): v0.40.3 stays the current version.
v0.41-beta4 plus these changes, camera-tested on an OM-3 (2026-11-30).

**Fixed: the camera could restart over and over when switched on at the viewfinder (#124)**
- At switch-on the camera copies its firmware into memory before the viewfinder starts. Caduceus made that copy about
  980 KB bigger, so the viewfinder stayed black for up to about a second. Switching off during that black moment
  could make the next switch-on at the viewfinder restart over and over.
- The copy is now about half as big: the black moment is shorter, and the loop no longer happens on the test camera.

**Fixed: a card's CURVES.BIN could wipe your films' curves and mix (#125)**
- The camera now takes a new `CURVES.BIN` from the card only when it fits at least one of the films in the camera.
  A card carrying curves for other films (for example the release's standard set) no longer flattens your own films'
  built-in curves and Color Mix. Curves and mix you changed on the camera were never affected.
- **Different from before:** a `CURVES.BIN` that fits none of the films is not stored at all.

**Film Rolls is not in this version.** It is being reworked. This version has no `FILMROLL.BIN`, and without it the
camera behaves as if Film Rolls were not there. If you used Film Rolls, take `OM3MOD/FILMROLL/FILMROLL.BIN` off your
card (beta4's is not loaded by this firmware anyway); your roll files can stay.

**Known: EVF Style 1 does not work correctly.** With the viewfinder set to Style 1, the view is misaligned
(shifted off centre). We are looking for a fix.

**Known, being looked into:** RAW Data Edit of a RAW taken with a film came out without its Film Grain once on the
camera. Shoot JPEG or RAW+JPEG for the full film look.

Everything else is as in [v0.41-beta4](../v0.41-beta4/NOTES.md).

**Firmware Version screen:** shows "Caduceus : 0.41-b5".

**Start-up:** nothing of ours runs while the camera starts. The camera now copies less of its update file at switch-on
than in v0.41-beta4. Video is unchanged.

**Make it and copy it:** run the launcher from this version's download and press Return (or
`python3 firmware/patch.py --release v0.41-beta5`). Copy `DCOLYMP` and flash it (hold OK, then switch the camera on;
it can take up to about five minutes). Your films, changes, custom modes, button settings and screen-info choices
stay in the camera.

Going back: make v0.41-beta4 (and put its `FILMROLL.BIN` back for Film Rolls) or v0.40.3 and copy its `DCOLYMP`.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
