# Follow-ups (#301)

- **Faster grain tile, same bytes:** `tg_str` (`firmware/src/grain.s`) makes tile rows 128 to 767 on the CPU from blocks
  of rows 0 to 127. Only the joins are blended. The image processor's copy (`ENG_CP`) might take the plain rows, as it
  already takes rows 768 to 1535 in `tg_dup` (1.5 ms against 23 ms). Not measured: its cost for many small blocks.
- **Dropped:** one tile for a whole bracket. Each photo would get the same pattern, and 4.7 MB of image memory would be
  held between photos.
- **Open:** one freeze at power-off after 10 brackets (fix3 build). Not seen again in 7 later power-offs (fix4 to film8). The trace
  code that recorded what each task waited for is out again (last in commit `dcc4dba1`).
- **Open:** WB mode and Kelvin per frame (`settings.md`, Limits). It needs the gains made again for each frame.

## XMP look of a frame saved after the next shot starts

Fixed on this branch. Camera (film7): in the first bracket of two sets, shot fast, both grain frames (COLOR 2 and COLOR 4) had
the XMP look of the profile that was on. The photos themselves were right. `jp_save` went by one flag (`bk_on`), which the next
shot cleared while the grain frames still waited. It now reads each photo's own record. Only an edit is told apart (`en_save`),
and its copy gets the look of the profile picked in the edit, not of the one that is on (also wrong on `main`).
Emulator: `art-bkt-later-frames-get-their-own-look`. Camera (film8): right in all 42 frames of 9 quick brackets, and in the RAW edit's copy.
The third save, 0x6191eff6, is the movies' (`move_if_exif.c`, from the strings): a movie has no COLOR or film, so it gets no look.

## Film Hue and Luminance missing from photos

Fixed on this branch, still on `main`.
`slot_any` looked at the four COLOR slots and not at the film's (slot 4, since #298). `hl_go` asks it first, so a film's Hue
and Luminance reached a photo only when some COLOR 1 to 4 also had Hue or Luminance set. Emulator only:
`photo-takes-its-own-profiles-look`, case `film`. Not checked on a camera.

## RAW Data Edit on a film that is not on

Fixed on this branch, still on `main`. The development took the Extras of the profile that is on. `fe_evr` now gives the film picked
in the edit its own slot, as an ART BKT shot does. Emulator: `art-bkt-film-that-is-not-on-takes-its-own-look`, case
`RAW edit`. Camera (film8): with FILM 2 on (no grain), a RAW developed on FILM 1 (grain 5) came out with FILM 1's name, XMP look
and grain.

## Single photos at the start of the film7 run

Five shots with COLOR 1 on, where brackets of 4 were planned, each gave one photo. Not seen again: film8 took all 6 brackets with
COLOR 1 on. The settings in film7 are not known, so ART BKT was most likely off. No cause found in the code.
