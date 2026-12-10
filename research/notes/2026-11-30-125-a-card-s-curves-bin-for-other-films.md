---
date: 2026-11-30
status: camera-tested
areas: [films, tone-colour, bugs]
branch: fix/125-curves-match-none
issues: [125]
seq: 262
---

## #125: a card's CURVES.BIN for other films wiped the films' built-in curves and mix (2026-11-30; camera-tested PASS; branch fix/125-curves-match-none on v0.41-beta4)
- **Report (#125, v0.41-beta3):** card A = the user's own films + CURVES.BIN; card B = the release's standard pair.
  With card B the camera kept the user's films (LOOKS.BIN: it takes only a set it never had) but took card B's
  CURVES.BIN. Their log ("the same; films it matches: 0") is from a power-on after card B's file was already the copy;
  every film's built-in curves and mix were flat (om3.2 codes all zero). Card A again restored them.
- **Cause (analysis, then om-emu):** `ck_card` (curvesfile.inc, test 9 since v0.30) took any valid CURVES.BIN that
  differed from the copy in M (ck_st 1, ck_wr), without looking at how many films it matched. ck_mk then gave every
  film a zero built-in, and ck_fixall put those zeros into every following part. Parts the user edited (ck_own) stay.
- **Fix (owner's choice, via cad):** a valid, new file is first matched (ck_mk on ck_buf, after el_card's new films:
  lg_pr calls el_card, then ck_card). ck_nm 0 -> not taken: ck_st **4**, the copy in M and its ck_bi stay (the `6:`
  path redoes ck_mk from M, so "films it matches" is the copy's count). Otherwise taken as before (ck_bi already from
  the new file, so ck_mk is not run twice). START-UP's word for 4: "not taken (it matches none of the films), the copy
  kept" (lg_qst). No new hook or patch site. .ext11 65,440 / 65,536, .ext12 262,096 / 262,144.
- **Difference from v0.41-beta4 (owner's call):** with no copy in M yet, a file matching no film is also not stored
  (before: stored, with no effect on any film).
- **Tests:** `curves-file-matching-no-film-not-taken` (fixture CURVES_NONE: each LOOKS record's last byte changed
  before its check, so it matches none; then CURVES_A "the same", then CURVES_B taken): pass; `--without` v0.41-beta4
  **caught** (boot 2: card word and COLOR 1's line "none" = curves / mix lost). `curves-file-of-a-new-film-set-taken`
  (LOOKS_WB + its CURVES_WB, films 1-4 new records: taken, 20 match, i.e. matched after el_card): pass on both.
- Test build `v0.41-f125` (VERSION): `test-builds/2026-11-30-fix125-1` (private), E1479999.BIN 79103ea2…d80b,
  GUIDES.BIN eefc8f3f…068d, FILMROLL.BIN 19aed966…54d7; go-back v0.41-beta4 (rebuilt from 66c4167, = the release's
  d4f08c43…8b52).
- **Owner, 2026-11-30 ("Don't keep it"):** with no curves copy in the camera yet, a valid CURVES.BIN that matches none of the films is not stored either (fix125-1's behaviour, a change from v0.41-beta4, kept).
- **Camera test (2026-11-30, owner): PASS** on v0.41-f125. Own card: "the same; films it matches: 20". The
  release's standard CURVES.BIN (4c009f9c…): "not taken (it matches none of the films), the copy kept; films it
  matches: 20", and the film looks the same (owner). The owner's CURVES.BIN went back on the card afterwards.
