---
date: 2026-12-23
status: camera-tested
areas: [screen-info, performance]
branch: claude/project-thread-8nunui
issues: [206, 167]
---

## Level line lv20 / lv21: green when level side to side, and refreshed every 50 ms (camera-tested)
Follows [lv1 to lv19](2026-12-14-level-gauge-lv1-the-horizon-line.md). Two changes from #206, `firmware/src/level.s`.

### Colour
- With Level Line Shows on Both, the line has the level colour when the side tilt is within 0.2 degree, whatever the
  forward / back tilt. The end marks have it only when both are (owner, 2026-12-23: "Yes, marks when fully level").
- Unchanged: Horizontal and Vertical.
- lv20 kept the old rule (both ways) for pointing up or down (`hz_kd` 2 / 3). The owner's camera test (2026-12-23):
  "it mostly works, the exception is if the lens is pointed straight downwards. that does not work the same". lv21
  uses the same rule there too (up as well as down; up was our choice, to match).
- `hz_cm` is the marks' colour, `hz_cs` the one `hz_seg` draws with (in portrait both go through it).

### Why the line trailed the camera
- The level is read only when the shooting screen's updater runs, and a camera timer sets that pace (om-emu, traced).
- Software timer 11, periodic, is made at 0x6109ff56 when live view starts (`mov 200,d1; mov 0x610a0184,a0`, then
  0x60b3938c makes it and 0x60b39420 starts it). 0x6109ffb1 stops it for the menu, the panel, playback and the eye
  sensor's switch. The flag 0x6036e9a0 is 1 while it runs.
- Its callback 0x610a0184 posts application event 0x3000065, which becomes GUI event 0xf001, then the updater
  0x6122fb93. In om-emu that is one level update each 200 ms.
- This fits the camera's logs (lv6, lv7: most gaps 100 to 400 ms). That it is the whole cause there is analysis.

### lv20
- `.hook_lvt` at 0x6109ff66 (9 B) makes the same timer at 50 ms with our callback `hz_tcb`. Every fourth tick runs the
  camera's callback, so its own 200 ms pace stays.
- The other ticks run it only while the line is on the screen (`hz_on`), the switch is at photo, and the refresh asked
  for before has reached `hz_upd0` (`hz_tp`). A busy GUI task gets no more than the camera's own.
- The extra refreshes update the whole shooting screen. Memory compared over idle refreshes (om-emu): the only stock
  counter that steps with them is the GUI's message log index 0x62cef388, so nothing seen there blinks faster.
- The 0.2 degree step before a new picture is unchanged.
- The log: `level-shown` has `marks=` (palette index), `level-intervals` has `extra=` (refreshes added).
- om-emu, line on: 191 of 198 gaps between 50 and 100 ms, 147 extra. Standard gauge: `extra=0`.
- SD card build: the timer made at power-on, before the card's code is in, stays at 200 ms until live view starts
  again (menu, playback, eye sensor). Analysis.

### Tests
- `level-line-green-when-level-side-to-side` and `level-line-refreshed-faster` are new, both caught on the build before.
  The first takes over lv10's `level-line-moves-with-forward-back-tilt` (the line moved, off its level rows).
- The second also boots on the video switch (`extra=0`): caught on a build without `hz_tcb`'s `UI_PSW` check.
- lv21: `level-line-pointing-down` and `level-line-pointing-up-and-upside-down` check the line 10 degrees short of
  straight down and up (green, marks white); both caught on lv20's build.

### Camera
- lv20, the owner's OM-3 (2026-12-23): mostly works, except pointing down (above). The log just after a start:
  12 gaps, 7 of them 50 to 100 ms and 2 shorter, 7 extra refreshes, so the faster timer runs on the camera.
- lv21, the owner's OM-3 (2026-12-23): "that test build works".
- lv20's log also said `level-before: restarted=yes stage=0 last_us=68992277`: the owner saw no
  restarts on either build, so a quick off / on with the memory kept whole: `restarted=yes` alone is not proof of one.

### Not measured
- How smooth it looks, the real refresh rate (`level-intervals`), and any cost to live view or the battery.
