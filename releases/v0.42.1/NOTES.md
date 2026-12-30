# Caduceus for OM-3 v0.42.1

> **The SD card build is a beta (since 2026-12-29).** Some SD card test builds restart the camera right after
> switch-on, and the cause is not known yet ([#277](https://github.com/androidfanman/caduceus-om3/issues/277)).
> This version's SD card build may do it too. The firmware build does not use that start-up step and is not a beta.
> For everyday use, take the firmware build.

**A small update to v0.42: the Shading Effect slider moves again, and Dial Swap and Picture Mode come before Off in
the button lists.** The firmware build is camera-tested on an OM-3 (2026-12-24); the SD card build of this version is
tested in the emulator only.

**Fixes**
- **Shading Effect** ([#252](https://github.com/androidfanman/caduceus-om3/issues/252), [#254](https://github.com/androidfanman/caduceus-om3/pull/254)): on COLOR 1–4 the slider's dot and the number in the left column
  stood still in v0.42 while the dial changed the setting. Both follow it again. Only the display was wrong.

**Changed**
- **Button Function lists** ([#250](https://github.com/androidfanman/caduceus-om3/issues/250), [#253](https://github.com/androidfanman/caduceus-om3/pull/253)): Dial Swap and Picture Mode now come just before Off, not after it, and their
  labels stand on two lines, so the letters are no longer squeezed.

Everything else is as in [v0.42](../v0.42/NOTES.md), the films included.

**One release, both builds.** The launcher asks which you want: the firmware build (Caduceus written into the camera's
firmware) or the SD card build (beta; only a small loader is flashed; Caduceus is read from the card at each switch-on).

**Firmware Version screen:** shows "Caduceus : 0.42.1".

**Make it and copy it:** download `caduceus-om3-v0.42.1-install.zip`, run the launcher and choose the build (or
`python3 firmware/patch.py --release v0.42.1`, with `--sd` for the SD card build).
- **Firmware build:** copy `DCOLYMP` and `OM3MOD` to the top of the card and flash it: hold OK, then switch the camera
  on. After flashing, delete `DCOLYMP/E1479999.BIN` from the card. Copying by hand and keeping your own films, copy
  `DCOLYMP` and `OM3MOD/CODE.BIN`.
- **SD card build (beta), updating from v0.42:** no flash needed, the loader is the same. Copy `CORE.BIN`, `CADUCEUS.BIN`,
  `SDFULL.BIN` and `CODE.BIN` into the card's `OM3MOD`. From any older version, flash the loader once.

The launcher asks before replacing films of your own on the card (Enter keeps yours). Your films, changes, custom modes
and settings stay in the camera. Updating from v0.41.1 or older: read [v0.42's notes](../v0.42/NOTES.md) too.

**Going back:** make v0.42 and copy its `DCOLYMP` and card files.

If something looks wrong, please open an issue with a [debug log](../../debug-log/README.md).
