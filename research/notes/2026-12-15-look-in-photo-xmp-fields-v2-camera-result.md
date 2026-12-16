---
date: 2026-12-15
status: camera-tested
areas: [looklab]
branch: feature/look-in-photo-xmp-fields-v2
issues: [115]
---

## XMP fields v2 on the camera: every new field seen, each film shot matching its photo code

Build: `2026-12-15-look-in-photo-xmp-fields-v2.md`'s a740536 (package sha256 042a04c4..., GUIDES.BIN 54740a19...), on
iancw's OM-3, 17 JPEGs (photos not in the repo). Read with exiftool and `docs/caduceus-xmp.config`; for each film shot
the XMP was compared with the om3.2 code in its UserComment, decoded by `firmware/photocode.py` (32 settings: the
record's fields, split toning in half steps, curves, mix, grain strength and size, swap).

- Every packet 2301 bytes. COLOR 1..4: `Version="2"`, `Body="OM-3"`, all 37 fields. Monochrome Profile 3 / 4: no
  `cad:` fields (as designed: COLOR only).
- Own settings (COLOR 1, COLOR 3): `Film="0"`, no `Look`, no ImageDescription or photo code.
- Films: Velvia RVP50 (FILM 3), Velvia 50 (FILM 4, non-flat curves and mix), Kodachrome 64 (FILM 8), Ektachrome E100
  (FILM 7, curves and mix): XMP = photo code in every compared setting, on all 8 film shots.
- Grain: off (0, 2); Low (level 1 -> strength 2, Medium); Film Grain 4 and Coarse (`GrainStrength="4"`,
  `GrainSize="3"`, `Grain="3"`).
- Channel Swap: R-G 1, G-B 2, B&W 6, B&W Orange 8, B&W Green 10. With a B&W choice the red curve's spare value
  holds the filter; `RgbR` stayed the same across the four Ektachrome shots, so it is not read.

Not checked: LookLab loading these photos, bursts, RAW+JPEG. No stalls or other trouble while saving were reported.
