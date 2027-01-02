---
date: 2027-01-01
status: camera-tested
areas: [films, grain, stock-reuse]
branch: experiment/art-bkt-restart-301
issues: [301, 114, 134]
---

## COLOR 1 to 4 and the films in ART BKT

ART BKT takes COLOR 1 to 4 and the 20 films again, each photo with its own look. The first bracket hung the camera before the
grain fix, and no bracket has since. Camera results are on the SD card build. Settings, one by one: `research/art-bkt/settings.md`.
Open points: `research/art-bkt/followups.md`.

**Why it hung (#114)**
- ART BKT queues several COLOR photos with no exposure between them. Our grain code kept one set of variables (texture,
  request, tile) for all of them. With two photos in work, one took the other's texture, and the other ran Grainy Film's
  blend with none.
- Emulator: two made-up jobs in 4 orders show the swap. `grain-photos-made-together-keep-their-own-texture` fails on the old
  code.
- Camera, COLOR 1 to 4 (grain 5) and 5 Art Filters: the old code hung on the first bracket, with its 9 photos saved. With the
  state in each photo's job, 26 brackets had no hang. Strong evidence, not proof: the trace of the hung bracket was
  cut short.

**What changed**
- The grain state is in the photo's own job (S), 16 bytes added at its end (`JOB_GRAIN`, malloc size at 0x604b3751).
- The job carries its photo's profile number. `jobprofile.s` is the one lookup for every development step, in place of 8 copies
  that read the profile that is on.
- A film that is not on has its own look entry (`bs_tab` in `bktfilms.s`), made when the shot's list is made. A change after
  the shot does not touch it.
- The films follow the camera's 48 rows in ART BKT Setting. A film's tick is in its `EDITS.BIN` record. The camera's limit of
  48 frames holds.
- `.hook_bktx` gives each later frame its own Sharpness, Noise Filter, WB shift, film name and photo code.
- `abkt.s` and the four list patches that took COLOR 1 to 4 out are gone.

**Also fixed, all also on `main`**
- A film's Hue and Luminance reached a photo only when some COLOR also had Hue or Luminance.
- RAW Data Edit on a film that is not on took the Extras of the profile that is on, and its copy's XMP named that profile.

**Camera**

| Build | Shot | Result |
|---|---|---|
| film7 | 11 brackets, 7 other saves: films with films, with COLOR and with Art Filters, RAW+JPEG | No restart. Every look right. XMP look wrong in 4 quickly taken grain frames |
| film8 (`CADUCEUS.BIN` sha256 `2941764a0cfc`) | 9 brackets in quick sets: 7, 4 and 3 frames. One RAW developed on a film that was not on | No restart. Look, name and XMP right in all 43 photos |
| rel2, without the trace code (`CADUCEUS.BIN` sha256 `e574a90e5087`) | 6 brackets, JPEG: 3 of 4, 2 of 24 (COLOR 1 to 4 and all films), 1 of 29 (5 of the camera's own too). Glow / Clarity, Border with Halation, Color Mix with grain on COLOR 2 to 4 | No restart. Look, name and XMP right in all 89 photos |

**Limits**
- Shading Comp. and WB mode / Kelvin are one value for the whole bracket. WB shift is per frame.
- One freeze at power-off after 10 brackets (fix3 build), not explained, not seen in 8 later power-offs.
- Not on a camera yet: 48 frames (29 is the most), the firmware build.
