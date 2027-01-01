# Follow-ups (#301)

- **Faster grain tile, same bytes:** `tg_str` (`firmware/src/grain.s`) makes tile rows 128 to 767 on the CPU from blocks
  of rows 0 to 127. Only the joins are blended. The image processor's copy (`ENG_CP`) might take the plain rows, as it
  already takes rows 768 to 1535 in `tg_dup` (1.5 ms against 23 ms). Not measured: its cost for many small blocks.
- **Dropped:** one tile for a whole bracket. Each photo would get the same pattern, and 4.7 MB of image memory would be
  held between photos.
- **Open:** one freeze at power-off after 10 brackets (fix3 build). Not seen again in 5 later power-offs (fix4). `CADDUMP.BIN`
  (`trace.s`, `caddump.py`) records what each task waits for.
- **Open:** WB mode and Kelvin per frame (`settings.md`, Limits). It needs the gains made again for each frame.

## XMP look of a frame saved after the next shot starts

Fixed on this branch. Camera (film7): in the first bracket of two sets, shot fast, both grain frames (COLOR 2 and COLOR 4) had
the XMP look of the profile that was on. The photos themselves were right. `jp_save` went by one flag (`bk_on`), which the next
shot cleared while the grain frames still waited. It now reads each photo's own record. Only an edit is told apart (`en_save`),
and its copy gets the look of the profile picked in the edit, not of the one that is on (also wrong on `main`).
Emulator: `art-bkt-later-frames-get-their-own-look`. Not checked on a camera.
Not traced: the save at 0x6191eff6 also gets the look of its record now, and no look when the record has no COLOR or film.

## Film Hue and Luminance missing from photos

Fixed on this branch, still on `main`.
`slot_any` looked at the four COLOR slots and not at the film's (slot 4, since #298). `hl_go` asks it first, so a film's Hue
and Luminance reached a photo only when some COLOR 1 to 4 also had Hue or Luminance set. Emulator only:
`photo-takes-its-own-profiles-look`, case `film`. Not checked on a camera.

## RAW Data Edit on a film that is not on

Fixed on this branch, still on `main`. The development took the Extras of the profile that is on. `fe_evr` now gives the film picked
in the edit its own slot, as an ART BKT shot does. Emulator only: `art-bkt-film-that-is-not-on-takes-its-own-look`, case
`RAW edit`. It assumes that the edit's job goes through `xb_cap`, as a photo's. From reading the code. Camera (film7): a COLOR 4
photo developed on FILM 1 came out with that film's name and XMP look and with grain, but FILM 1 may have been on, so this does
not prove the fix.
