---
date: 2026-12-06
status: camera-tested
areas: [releases]
seq: 271
---

## 2026-12-06: v0.41-beta8 (`try/v0.41-beta8`) camera-tested

v0.41-beta7 + Film ISO (#130) + the Fn lever (#131) + peaking from the menu (#132), VERSION v0.41-b8. Test build
beta8-1 (E1479999 f1602018…aafd, ISOLOCK.BIN ea9bd9ca…d237): **camera-tested** (owner, 2026-12-06: "it all works!";
flashed over the maintainer's own build with the same three features, so the rows, the lever's settings and the films'
ISOs were already set; no debug log read after this flash). This is the first camera run of the public peaking code
(until then emulator only as a public build). Emulator: 268 pass, 0 known, 0 FAIL on this build. Released as
v0.41-beta8 (a GitHub pre-release); `firmware/patch.py --release v0.41-beta8` rebuilds the tested package byte for
byte. Not seen on the camera: Film ISO with a `FILMISO.BIN` made by `card/mkfilmiso.py` (the tested card's file came
from the maintainer's own tool, the same format); LookLab does not write the file yet.

**2026-12-06, later:** LookLab sets each film's ISO and writes `FILMISO.BIN` (#133 on `main`, live): its file equals
`card/mkfilmiso.py`'s byte for byte on a made-up list (LookLab's test, and a second run by hand). Not camera-tested: a
card written by LookLab. The release notes, changelog and guide on this branch say so.
