# Follow-ups (#301)

- **Faster grain tile, same bytes:** `tg_str` (`firmware/src/grain.s`) makes tile rows 128 to 767 on the CPU from blocks
  of rows 0 to 127. Only the joins are blended. The image processor's copy (`ENG_CP`) might take the plain rows, as it
  already takes rows 768 to 1535 in `tg_dup` (1.5 ms against 23 ms). Not measured: its cost for many small blocks.
- **Dropped:** one tile for a whole bracket. Each photo would get the same pattern, and 4.7 MB of image memory would be
  held between photos.
- **Open:** one freeze at power-off after 10 brackets (fix3 build). Not seen again in 5 later power-offs (fix4). `CADDUMP.BIN`
  (`trace.s`, `caddump.py`) records what each task waits for.
- **Open:** WB mode and Kelvin per frame (`settings.md`, Limits). It needs the gains made again for each frame.

- **Open:** a RAW Data Edit copy's XMP look is that of the profile that is on (`jp_save`), not of the profile picked in the edit.
  Same on `main`.

## Film Hue and Luminance missing from photos

Fixed on this branch, still on `main`.
`slot_any` looked at the four COLOR slots and not at the film's (slot 4, since #298). `hl_go` asks it first, so a film's Hue
and Luminance reached a photo only when some COLOR 1 to 4 also had Hue or Luminance set. Emulator only:
`photo-takes-its-own-profiles-look`, case `film`. Not checked on a camera.

## RAW Data Edit on a film that is not on

Fixed on this branch, still on `main`. The development took the Extras of the profile that is on. `fe_evr` now gives the film picked
in the edit its own slot, as an ART BKT shot does. Emulator only: `art-bkt-film-that-is-not-on-takes-its-own-look`, case
`RAW edit`. It assumes that the edit's job goes through `xb_cap`, as a photo's. From reading the code, not checked on a camera.
