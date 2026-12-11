---
date: 2026-11-19
status: record
areas: [releases]
seq: 171
---

## v0.40.1 release (2026-11-19; owner: "release! The! Kracken! (aka, release 40.1")
- `release/v0.40.1` from `try/fix88-grain4` (4b0c363). Firmware: only `firmware/VERSION` changes ("v0.40.1").
  E1479999.BIN 0df560d2…fd41; `patch.py --release v0.40.1` rebuilds it byte for byte. Camera-tested as the combined
  test build (4f7393a5…3ecd, 2026-11-19); the release name alone is new.
- LookLab: the grain preview's tile uses g4's round filters (`preview.ts` `G4_TAPS`; at preview size the averaged grain
  is about 7 % (Coarse) to 14 % (Medium) stronger than with the box, as the camera's now is); the WB Compensation help
  text says the film sets the camera's own compensation. vitest 76 pass.
