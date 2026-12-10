---
date: 2026-11-30
status: camera-tested
areas: [releases]
seq: 263
---

## 2026-11-30: v0.41-beta5 test build, camera-tested (PASS)
`try/v0.41-beta5` = `try/evfboot2-f125` (#124 start-up copy halved, #125 CURVES.BIN matching no film not taken) under the
release name, shipped **without** `OM3MOD/FILMROLL/FILMROLL.BIN` (owner, 2026-11-30: Film Rolls out of beta5 while it
is reworked; its stubs stay and do nothing without the card file). E1479999 `8e027b0a…2b27`, GUIDES `7f1c1d58…9948`.
Emulator: 212 / 214 pass (the 2 FAILs are beta4's own static:changed-bytes / static:hook-list).
Camera (owner: "beta5 works, no bootloop"): log Build v0.41-b5; Film Roll card file 2 (no file); CURVES.BIN the same,
20 films; three Halation photos with Radius Wide on COLOR 4 (the moved scratch area), longest 476 ms, no pauses.
