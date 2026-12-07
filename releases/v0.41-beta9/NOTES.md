# Caduceus for OM-3 v0.41-beta9 (test version)

**Dial Swap, and a minimum shutter speed in A on a dial.** A test version (a GitHub pre-release): v0.40.3 stays the
current version. v0.41-beta8 plus these two, camera-tested on an OM-3 (2026-12-07).

**New: Dial Swap**
A new choice in every **Button Function** list (Custom Menu › Button Settings › Button Function), just after Off.
- A press gives the front and rear dials the jobs you set for the Fn lever's **position 2** in Custom Menu › Dial
  Settings › Dial Function (each mode has its own). Another press gives position 1's back. The dial marks on the
  shooting screen move at once, as when you flip the lever.
- The lever wins: flipping the Fn lever ends a swap, so after a flip the dials always do what the lever says.
- With Fn Lever Function mode1 the button swaps whatever the lever chose; with mode2 or Off the button alone switches.
- Every power-on starts unswapped. A camera with no button set to Dial Swap works as in beta8.

**New: a minimum shutter speed on a dial in A**
A new choice for A mode in Custom Menu › Dial Settings › Dial Function: **ISO-A Lowest S/S**, the camera's own setting
(Shooting Menu 1 › 3. ISO/Noise Reduction) for the slowest shutter speed Auto ISO lets A use. Put it on either dial,
on either lever position; it moves with the lever and with Dial Swap like any other choice.
- Turn that dial to step the minimum in 1/3 steps from 60" to 1/8000. **Off** (the camera's "Auto", as it came) is one
  step below 60". From Off, a step toward faster speeds switches it on at the speed it last had (1/250 the first time);
  toward slower speeds, Off stays.
- While you turn, and for about 2 s after, the minimum shows lit in the shutter speed's place with the dial's mark (as
  S mode shows its speed). Then the shooting screen is the camera's own again.
- The exposure is the camera's own: with ISO **Auto** the camera keeps the shutter at or faster than the minimum and
  raises the ISO; at the ISO upper limit the shutter goes slower. With a fixed ISO, or a film with its own ISO (Film
  ISO), the minimum has no effect, as on a camera without Caduceus.
- P, S, M and video are unchanged.

**Film Rolls is not in this version** (as in beta5): it is being reworked.

**Known: EVF Style 1 does not work correctly.** With the viewfinder set to Style 1, the view is misaligned
(shifted off centre). We are looking for a fix.

**Known, being looked into:** RAW Data Edit of a RAW taken with a film came out without its Film Grain once on the
camera. Shoot JPEG or RAW+JPEG for the full film look.

Everything else is as in [v0.41-beta8](../v0.41-beta8/NOTES.md).

**Firmware Version screen:** shows "Caduceus : 0.41-b9".

**Start-up:** nothing of ours is read or written while the camera starts. At the end of start-up, in a photo mode, the
Fn lever's position is checked once. Video is unchanged.

**Make it and copy it:** run the launcher from this version's download and press Return (or
`python3 firmware/patch.py --release v0.41-beta9`). Copy `DCOLYMP` and `OM3MOD` to the card and flash it (hold OK, then
switch the camera on; it can take up to about five minutes). Your films, changes, custom modes, button settings and
screen-info choices stay in the camera. Film ISO: use this version's `ISOLOCK.BIN` (it is made for this firmware).

Going back: make v0.41-beta8 or v0.40.3 and copy its `DCOLYMP`.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
