---
date: 2026-12-01
status: camera-tested
areas: [films]
seq: 266
---

## 2026-12-01: card swap (swap1) camera-tested (PASS)
`ub_kn` now calls a card's set known only when it equals the films in use (the block's LOOKS image), instead of any
set in the ring of the last 16 (owner: "lets change the rule"; beta6 had ignored the owner's own earlier set).
swap1 (E1479999 `40f27f28…4223`, GUIDES `5eff99a2…554c`). Emulator: 215 / 217, the 2 static FAILs as beta5 / beta6;
new test `card-swap-takes-a-set-seen-before` caught on beta6. Camera: same card again -> "New film sets taken: 0"
(no reload at each switch-on); the set from before the owner's one-letter rename, which beta6 refused, -> taken
("New film sets taken: 1, films changed 0 of 20": only a name differed); CURVES.BIN "the same, 20". Owner: "it looks
good". Still to do before a release: the log's wording "takes only films it never had" and docs/FAQ.md, docs/USING.md.
