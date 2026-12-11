---
date: 2026-11-23
status: emulator
areas: [split-tone]
seq: 222
---

## The Split toning panel, w6: the camera's layout object has no parent pointer; the widgets found in the heap (2026-11-23; emulator only)
- **w5 camera result (owner, 2026-11-23, photo in test-builds/2026-11-23-split-tone-panel-5/camera-results):** the
  readout showed instead of the panel. Line 1: 62C5A140 00000000 00000000 00000000 00000000 00000000 00000000, the rest
  EEEEEEEE. **Camera-tested:** (0x608546f8) = 0x62C5A140, om-emu's own address (so the GUI heap is laid out as om-emu's
  at least to there), and that object's +0xdc (om-emu: the widgets' parent 0x62c5a578), +0xd0, +0xd4, +0xd8, +0xe0,
  +0x130 are 0 on the camera. om-emu fills fields there that the camera does not (or not at that moment).
- **w6 (fb34439):** st_w1 looks for each widget in the heap from (0x608546f8) - 0x4000 to + 0xc000 (om-emu has the ten
  at + 0x7f8..+ 0x1838): st_wck = method table, id word, one of its two known places in its rectangle copies, and for
  all but the picture widget the picture widget's parent word (+0x14; other screens' layouts have the same Reset,
  marks and labels at the same places: the first try moved another screen's Reset, caught by the test). Remembered in
  st_wp (1 = not there), checked again before every use; a newly found picture widget clears the others.
  The readout's lines 2 / 3 now: picture-widget method tables in that range, those with the guide picture's id word,
  the last one's address and words.
- om-emu: panel, bar, labels as w4, also after leaving Picture Mode and coming back (a new search finds the same
  objects).
- **Package:** `test-builds/2026-11-23-split-tone-panel-6` (E1479999.BIN 342d0bc3…97cc, GUIDES.BIN 0ffad2c6…08c9).
- **Suite (w6, fb34439, built twice the same):** 141 pass, 0 known, 1 FAIL static:changed-bytes, the same 26 runs as w5.
  On the owner's card 2026-11-23 (owner: "Yes, put it on"); checksums verified.
- **w6 camera result (owner, 2026-11-23):** "the issue still persists": no panel. The debug log was written before the
  row was opened (status 0), so it has no readout. Asked the owner whether the readout showed (a photo of its lines 2 /
  3 says whether any guide-picture widget is in (0x608546f8) +- the searched range on the camera).
- **Where this stands:** static rectangle changes work on the camera (w2 / w3: the 400 x 200 place); moving the
  widgets at run time (w4..w6) has not, because the camera's GUI heap does not match om-emu's past (0x608546f8) =
  0x62C5A140: that object's fields om-emu fills are 0 on the camera. Unexplained; guesses: the camera's live layout
  object is elsewhere and that pointer is stale, or a cache / other-CPU effect (om-emu has no cache).
- **w6 readout (camera, owner's photo):** in (0x608546f8) - 0x4000 .. + 0xc000 the camera has 100 picture widgets
  (method table 0x6135993c; om-emu 130 in the same range) and none with the id word 0x03c78003 (om-emu 2). So the GUI
  heap is in the same area on the camera, but the wheel screen's widgets are not where om-emu has them. om-emu: all 834
  picture widgets in 0x62bef478..0x62cc23b8 (within +- 1 MB of 0x62C5A140). Next try, if the owner wants it: search
  +- 1 MB once per arrival on the row, by method table + id high half 0x03c7 + the record back-pointer (+0x18 =
  0x61451c0c), and report what it finds.
