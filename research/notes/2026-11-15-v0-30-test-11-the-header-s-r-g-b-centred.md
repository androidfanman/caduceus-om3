---
date: 2026-11-15
status: camera-tested
areas: [tone-colour, releases]
seq: 85
---

## v0.30 test 11: the header's R / G / B centred (2026-11-15; camera-tested)
- Owner after test 10 (camera, 6c8e8b25…, log clean): "can we please please please!!!! center the r,g,b on the
  curves and color mix. its off center".
- om-emu: the middle label's box (the "Mid" layout record, 0x61466580) is x 655..704 on the Mix and RGB pages; the
  page's middle is x 693.5 (the panel 542..845; also the midpoint of the left and right values). The letter was
  centred in its box, at x 679.5: 14 px left (the words "Red" / "Green" / "Blue" of test 7 hid it). The box is the
  layout record's, the same code on the camera.
- rgbpics `name_label`: the letter centred at the box's column 38.5 (MID_CX), ink inside the box (cols 29..48 of 50).
  om-emu: R / G / B at x 693..693.5 on both pages; the 16 Picture Mode rows otherwise identical to test 10.
- Test 11 = test 10 + this (333523c): E1479999.BIN 0f690519…4951, `test-builds/2026-11-15-v030-test11/`; suite 16 / 16.
- **Camera (owner, 2026-11-15; E1479999.BIN 0f690519…4951):** "It looks amazing". CADLOG clean ("Look at: nothing
  unusual"; CURVES.BIN the same, 20 films match; saves 1; copy kept privately). Test 11 is the v0.30 candidate.
