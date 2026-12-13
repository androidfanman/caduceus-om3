---
date: 2026-12-13
status: camera-tested
areas: [films, debug-log]
branch: feature/incamera-editor
---

## In-camera editor e1, camera test 1: the edit's COLOR reaches the film code; paused (camera-tested, SD card build)
Build b184163 as the SD card build (CADUCEUS.BIN c420cabf, CODE.BIN 336543b9; SDLOAD start 16 = a7b197d3). Follows
[e1](2026-12-13-in-camera-editor-e1-raw-edit-follows-its-color.md).
- Debug log e1 line after the owner's RAW Data Edit: last photo made picture mode 11, COLOR 1, camera's COLOR 2;
  photos on another COLOR 2; film code on the photo's COLOR 10, other passes 0; grain path 21 (COLOR look found, no
  Grain on it); job key 11. So on the camera CP+37689 / +37719 carry the edit's choice, `xb_cap` runs for an edit,
  and the edit's stage passes have R+14 = 0x1000.
- No film look came out because COLOR 1-4 were all on their own settings by then (before the test: COLOR 1 FILM 1,
  Grain 1; COLOR 2 FILM 6, Grain 4). The edited JPEG (5184 x 3888, the RAW's whole frame) has no film text: right
  for a COLOR without a film. Grain in an edit of a COLOR with a film and Grain is still not shown on the camera.
- Owner: RAW Data Edit's Picture Mode list shows **only COLOR 1-4, no FILM 1-20**. So the editor's list is not
  setting 901's value list (where our films are), and picking COLOR 1 there did not run our `fl_set`; the films were
  most likely taken off by picking plain COLOR 1 / COLOR 2 in the shooting Picture Mode (as that list does).
- FILM 1-20 in the editor would need a hook on the editor's own list (one of the other {value, id} tables:
  0x605dfe04, 0x6153013c, 0x61645af0), and then a way to develop with a film that is not on a COLOR. Not started.
- Owner (2026-12-13): "I'm going to put this on pause for now". Next when resumed: test 1 again with films on COLOR 1
  and 2 (picked as FILM n), to see the film's look and grain in the edit.
- Space note: the built-in GUIDES / LABELS / TONES end at 0x60f82ff0 of 0x60f83000 on this branch; ext13 full.
