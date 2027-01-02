# Sending a debug log

If something goes wrong with Caduceus for OM-3 (v0.27 or later), a debug log tells us what the camera loaded and what
it was doing.

1. **Download [`DEBUG.TXT`](https://github.com/androidfanman/caduceus-om3/releases/latest/download/DEBUG.TXT)**
   (or the [`DEBUG.TXT`](DEBUG.TXT) in this folder: open it, then *Download raw file*).
2. Put it in the card's **`OM3MOD`** folder (at the top of the card; make the folder if it isn't there).
3. Put the card in the camera, switch on, and use it until the problem happens. Half-press the shutter a few times.
4. Put the card back in your computer. Attach **`OM3MOD/CADLOG.TXT`** to your report in
   [Issues](https://github.com/androidfanman/caduceus-om3/issues), and **`OM3MOD/CADPREV.TXT`** too if it is there.
   Say what you did and what went wrong.
5. **Delete `DEBUG.TXT` from the card** afterwards, so the camera stops writing the log.

The contents of `DEBUG.TXT` don't matter: the camera only checks that it's there. The log is plain text you can read
yourself. It holds no photos. The two files show your camera settings and the names of your films for the last two times
you used the camera, so read them first if you'd rather not share those.

**The camera froze or restarted?** Switch it on again and half-press once, then copy both files before you use the
camera further. `CADLOG.TXT` is the log since you switched on. `CADPREV.TXT` is the log from the time before, which is
the one that led up to the freeze. Each restart that writes a log replaces it, so a second restart loses it. Versions up
to v0.42-beta do not write `CADPREV.TXT`.

**No `CADLOG.TXT` after switching on and half-pressing?** Then the camera isn't running Caduceus v0.27 or later: the
update didn't install. See [Install, step 4](https://androidfanman.github.io/caduceus-om3/pages/install/#step-4-update-the-camera).
If Caduceus's own features do work, the camera had no memory left for the log: switch it off and on, and try again.

## What's in the log

The camera notes every half-press and every release of the shutter button. Each counts as one event. It rewrites
`CADLOG.TXT` in the background a moment after you let go of the button, so the log ends at the last release and saving
it never holds up a shot. It only reads the camera's settings and never changes them.

The first lines give the version, how long the camera has been on (`uptime_s`, which may leave out time asleep), and a
`WARN` line for each problem the camera found. `OK no warnings` means it found none. The first log of a power-on may say
`OK no warnings yet, card files not checked`. The sections follow:

| Section | What it says |
|---|---|
| `[NOW]` | The shooting mode, the picture mode, the film on each COLOR, the films with changes (the `*` in the camera), and the curves and color mix in use. |
| `[STARTUP]` | What loaded when the camera switched on, and whether each card file matches this firmware. |
| `[CAMERA]` | The camera's own settings: exposure, white balance, drive, AF, metering, flash, stabilizer, aspect, quality, the Fn lever, and the screen it was on. |
| `[SAVES]` | Whether edits are waiting, the last save result, how often films and modes were saved, and anything held back. |
| `[CUSTOM MODES]` | Save Settings, films, and picture mode for P / A / S / M / B and each custom mode, then the last mode changes. |
| `[BUTTONS]` | What each button, each dial, and our Creative Dial rows are set to. |
| `[EVENTS]` | The last 32 shutter button events, newest first, with the time since switch-on in seconds. `half` is a press and `rel` a release. A photo shows two of each, for the half-press and the full press. `Ed` is edits waiting, `Sv` the save result (1 is saved), and `Photos` the photos so far. |
| `[DIAG]` | Counters for developers, one line per feature. |
| `[END]` | The end of the log. `truncated=yes` means the log was full and the last `[DIAG]` lines were left out. |

## Reading a line

In the sections other than `[EVENTS]`, every line is a topic and its values:

```
white-balance: mode="Auto" code=0 kelvin=- video_code=0
```

- `-` means there is no value: it is not known yet, or it does not apply. The camera reads a few settings at each event,
  and all of them within 16 events.
- `card-files: match=-` means the card files are not checked yet. The camera checks them when it is idle, after the
  first log of a power-on.
- A key ends in its unit, such as `last_ms` or `uptime_s`.
- A number in `[ ]`, or after a key such as `code`, is the camera's own code.

These numbers have a meaning of their own:

| Line | Values |
|---|---|
| `fn-lever` lines | `255` is not set |
| `controls` | `fn_lever=8` is lever position 2 |
| `peaking` | `half_press` 0 Off, 1 Keep on, 2 Half-press only. `hooks` and `peak_sign` 1 in place, 2 the camera's bytes differ, 0 none |
| `photo-passes` | `max_at_photo` is the photo that took `max_ms`. `cpu_grain` counts the photos whose grain the slower fallback drew. `no_aspect` counts the Border and Halation passes that could not find the photo's aspect: such a photo has no border |
| `graphics-memory` | The largest free block of the graphics engine's memory, seen as the color wheel's pages are drawn: `block_kb` the last time, `low_kb` the lowest since power-on |
| `halation-photos` | `waited` counts the photos that waited for the glow of another photo. `no_glow` counts the photos left without a glow: they waited 3 seconds, or they are High Res Shot photos |
| `film-iso` | `code` 0 not looked for yet, 1 loaded, 2 no file, 3 to 5 could not be loaded, 6 made for another firmware. `file` 1 valid, 2 bad, 0 none |

Versions before this format write the same facts in sentences. Versions v0.27 to v0.29.5 write a shorter log about
Caduceus's own state only.
