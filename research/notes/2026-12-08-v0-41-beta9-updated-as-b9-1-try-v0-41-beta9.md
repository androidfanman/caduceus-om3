---
date: 2026-12-08
status: camera-tested
areas: [releases]
seq: 276
---

## 2026-12-08: v0.41-beta9 updated as b9.1 (`try/v0.41-beta9`)

Owner: "can we just update the beta 9?", then "Beta 9, shown as b9.1". The published beta 9 (71f9d8b) +
`feature/min-shutter-mark` (the lit Lowest S/S speed and ISO-A Upper Limit on a dial, camera-tested PASS as
iso-limit-1) + VERSION v0.41-b9.1; the release folder `releases/v0.41-beta9/` updated in place (patch.json,
ISOLOCK.BIN, SHA256SUMS, NOTES). `firmware/patch.py --release v0.41-beta9` rebuilds test build beta9.1-1 byte for byte
(E1479999 faefae27…, ISOLOCK.BIN 614ef71e…); suite 287 pass, 0 FAIL. **Camera-tested 2026-12-08** (owner: "it works";
the card's log was not rewritten that power-on). The tag `v0.41-beta9` stays on 71f9d8b (the first beta 9);
`v0.41-beta9.1` marks this update.
