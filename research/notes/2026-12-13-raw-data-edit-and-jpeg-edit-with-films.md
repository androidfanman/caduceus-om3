---
date: 2026-12-13
status: analysis
areas: [films, grain, code-space]
branch: feature/incamera-editor
issues: [42]
---

## RAW Data Edit and JPEG Edit with our films: what works, what could be added (analysis, on v0.41.1 main 1cd88a1)
Disassembly of the stock 1.1 main block plus our source; nothing built, nothing on the camera. om-emu cannot help
with the edit itself: its playback shows no photo, so RAW Data Edit / JPEG Edit cannot be reached there.

**What is known from earlier camera tests**
- v0.29 (2026-11-14, camera): RAW Data Edit with its Picture Mode set to a COLOR that holds a film developed that
  film: colour, tone, split toning, Halation, grain, the film's WB shift. WB mode, Kelvin, Noise Filter and exposure
  came from the edit's Custom set ([2026-11-14 note](2026-11-14-film-wb-custom-wb-kelvin-lost-on-ok-in-the.md)).
- v0.41-beta3 / fix114-1 (2026-11-27, camera): one RAW developed into Natural, COLOR 1-3 and an Art filter, all
  saved, no restart; the COLOR 1 result (FILM 1, Film Grain 5) had **no grain** ("grain tiles made 0", "photos with
  our passes 0" in the debug log). The camera itself was on picture mode 1, not a COLOR, during the edits. Open since
  then ([#114 note](2026-11-27-114-film-grain-art-bkt-restarts-the-camera.md)).

**How the camera hands a picture mode to the development (disassembly)**
- The settings getter 0x60063380 (d0 key, d1 index, a0 table): a0 = 0 looks the key up in the camera's one live
  settings store (0x600624d3 -> (4,a0)); a non-zero a0 reads that table instead.
- Only two code sites load key 63153 (the COLOR profile number): the capture population 0x603e7e1a (called from
  0x603e762c, 9 call sites in the 0x603d.. capture sequencer) and a record builder at 0x604875d1. The population copies
  the live settings into the capture block CP: picture mode 38017 (6 -> 40209) -> CP+37689, COLOR number 63153 (or
  MONO's 63281) -> CP+37719, 17601 -> CP+38224, Art Effect -> CP+38225.
- ART BKT fills the same fields from its own per-mode records instead (0x605499b9: CP+37689, 0x60549a03: CP+37719,
  records of 44 B at CP+38252, 48 modes). So the development's own idea of "which COLOR" is CP+37719, not the
  live setting.
- Where RAW Data Edit fills CP was not found (no other writer of CP+37689 / +37719; it may copy a whole block, or
  run the population with its Custom values in the store). Not settled.

**What our code reads (source)**
- Every film extra picks its COLOR from the live getter 63153 (a0 = 0), not from CP: `xb_slot` (xblock.s: grain,
  Halation, Border, Glow, Shading, the texture route), `hl_pp` (hue / lightness, editor.s), `tone` (Blacks / Whites),
  the curves / Color Mix / split-tone tables (editor.s, `mov 63153,d0` before `st_run`'s set-up), `fw_wbg` (film WB
  shift, also checks live 38017), and `ex_fill` (the photo code / ImageDescription "FILM n Name", which #93's playback
  label reads).
- The job checks (`xb_cap` key 0x000b0000, `xb_tex` job+5352 = 11, the stage gates' request key 11) do follow the
  development: they come from the job, not the settings.
- So (analysis): the camera's part of a film (the COLOR's own 18 settings: saturation, contrast, sharpness, the
  colour wheel ...) follows the edit's COLOR, and our extras follow the COLOR the camera was last set to. They match
  when the edit's Picture Mode is the camera's current COLOR (RAW Data Edit "Current", or Custom on the same COLOR).
  An edit on another COLOR mixes the two films; the edited JPEG is also labelled with the camera's film.
- `xb_cap` has CP in a3 (it already reads CP+38225 and CP+38249), so CP+37719 / +37689 are at hand where each still's
  extras are first decided.
- The fix114-1 grain miss is not explained by this: getter 63153 should still have read 1 (FILM 1 on COLOR 1, the last
  COLOR used) with the camera on picture mode 1. Guess: the v0.41 grain route (texture tile, #91 Detail processing)
  needs something the edit's job lacks. Needs a debug-log build or a USB read during an edit.

**FILM 1-20 in RAW Data Edit**: the films live on COLOR 1-4 (a film is loaded by writing its 18 settings into a COLOR
through the settings manager, newfilms.s / rc_go). The edit's Picture Mode can only name COLOR 1-4, so only the four
films loaded now. Any other film means loading it onto a COLOR first (Picture Mode list in shooting), then editing.

**JPEG Edit** (analysis): it works on the finished picture (crop, aspect, shadow adjust, B&W / sepia, saturation,
resize, red-eye). The film is already baked in, so it stays; our stage gates need a COLOR still job (key 11), so our
passes should not run on it. Whether its new file keeps the ImageDescription "FILM n" (playback label) is camera-only.

**What could be added (analysis; effort / camera risk)**
1. Extras follow the edit's COLOR: `xb_cap` notes CP+37719 (when CP+37689 = 11) for the still being developed, and
   the readers above ask one helper (live 63153 outside a still development) in place of their 13-byte getter call,
   so the change saves flash bytes. Shooting is unchanged: there CP+37719 is copied from 63153. Small; low risk, but
   live view shares `hl_pp` and the stage tables, so the helper must answer from the noted value only for still jobs
   (request +14 = 0x1000, the split-tone gate). Also labels the edited JPEG with the right film (`ex_fill`).
2. Find and fix the missing grain in RAW Data Edit (above). Small once found; needs a camera log first.
3. Picking any FILM 1-20 inside RAW Data Edit: load the film onto a COLOR during playback, or a second list in the
   edit's Picture Mode picker. Big (settings-manager writes from playback, a new hook on the picker); medium risk.
4. A film applied by JPEG Edit: no stock route develops a JPEG through the picture-mode pipeline. Very big; not advised.

**Emulator**: the helper and the noted value can be tested by direct calls (`ncall`, as `art-filter-job-takes-no-film-grain`
and `playback-labels-a-photo-by-its-own-film` do). The edit itself, the JPEG it makes and its EXIF stay camera-only.
