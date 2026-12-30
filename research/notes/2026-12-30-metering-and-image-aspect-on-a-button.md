---
date: 2026-12-30
status: camera-tested
areas: [buttons-dials, menus, crop, stock-reuse]
branch: claude/project-thread-lz98wd
issues: [289]
---

## Metering and Image Aspect on a button: Drive's strip for another setting (camera-tested)
#289 asks for Metering on a custom button; the owner added the ratio (crop mode). Both are now Button Function choices for
the photo buttons (`firmware/src/quickpick.s`), and a press opens the strip of choices at the bottom of the screen that a
stock Drive button opens.

### What the camera has
- **A Drive button:** function code 3265 gives action 62 (SELECT_MODE_TAKE_DRIVE). The camera application opens SS_REC /
  ID_ST_SETVAL with number 5 in 0x62cef334.
- **The strip's setting:** the loop at 0x6127c323..0x6127c34d looks the number up in the table 0x615dd818 (12 B a row:
  number, setting at +4, a routine or 0 at +8). With a routine it takes the routine's answer (`calls (a0)` at 0x6127c339,
  the setting in d0), else the word at +4, and keeps it in 0x6037e06c. Rows seen: 3 WB (routine 0x6127c7de), 4 ISO
  (0x6127c81d), 5 Drive (0x615dd848 = {5, 3265, 0}). The routine was asked once per opening in every run.
- **The strip works for settings 1 (Metering) and 269 (Image Aspect)** with their pictures and names, 5:4, XPan and 21:9
  included. Tried first by writing the setting into Drive's row.
- **No stock button action does this.** No function code exists for Metering. Action 58 (MULTI_ASPECT) opens Lens Info
  Settings.
- **Metering in the camera's settings image** (M = 0x62920700): M + 0x7bc is 2 at ESP and 1 at both spot modes tried,
  M + 0x33c0c is 0, 1 at Spot Hilight, 2 at Spot Shadow.

### What was built
- Codes 3993 (Metering) and 3994 (Image Aspect), first of our choices before Off, in the photo lists only: video keeps to
  the owner's rule of #281. The names and help lines are stock strings 169, 450, 70 and 396, so they follow the camera's
  language. The names as text were cut off in the rows, so the first builds had drawn pictures of the words. The owner
  asked for icons: now stock pictures 663 (ESP metering, 52 x 40, also in the metering lists 0x6151cb74 / 0x61583240) and
  12246 (a crop symbol, two overlapping corners, 40 x 40; no stock list seen that uses it), by id like the picker's other icons.
- `qp_val` (from `ds_val`) notes the setting and answers action 62. `qp_pick`, in the routine word of Drive's row, hands it
  to the strip and goes back to Drive. The patch site is the 4 bytes at 0x615dd850 (stock 0).
- The debug log: `quick-picker: metering=N image_aspect=N`, the strips opened.
- `ds_buf` grew from 20480 to 24576 B for the longer lists.

### Dead end
- The first build put the routine one row off (ISO's neighbour), so both buttons opened Drive. The row is found by its
  number 5, and `build.py` now stops unless it reads {5, 3265, 0}.

### Seen in om-emu
- Metering on Delete: the strip opens on ESP, dial and arrows pick, OK or a half-press ends it, kept over a power-off.
- Image Aspect on Delete: 4:3 to 21:9 and on to XPan, saved as the crop.
- Up on Drive, after Delete's Metering strip: Drive's own strip; Metering and the ratio stay.
- A second press while the strip is open leaves it open, as with Drive.
- Tests: `metering-button-picks-a-metering-mode`, `image-aspect-button-picks-a-crop`, `drive-button-still-opens-drive`,
  and `video-buttons-offer-no-picture-mode` now covers both codes. The two new entries move Off two places on, so the
  tests that count from Off in the photo picker (Magnify, Keystone Comp., Peaking, |o| on Picture Mode) were changed.

### Camera (owner, 2026-12-30), SD card build 0.42-mb1
- "that works great", after the steps for Delete on Metering and on Image Aspect. That build is d55e876 with the drawn
  words, before the icons. The arrows were tried in the emulator only.
- SD card build 0.42-mb2 (a48bb114 with its own version name) has the stock icons: "it looks great!". The flashed build was
  not on a camera.
