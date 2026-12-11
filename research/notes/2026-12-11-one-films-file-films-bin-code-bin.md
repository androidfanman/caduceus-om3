---
date: 2026-12-11
status: emulator
areas: [films, code-space]
branch: feature/films-file
---

## One films file: OM3MOD/FILMS.BIN, and ISOLOCK.BIN renamed CODE.BIN (emulator only, camera test pending)

- Why: the card's `OM3MOD` had grown to a file per feature (`LOOKS.BIN`, `NAMES.BIN`, `CURVES.BIN`, `FILMISO.BIN`,
  `ISOLOCK.BIN`, ...). Now the films' files can travel as one `FILMS.BIN`, and Film ISO's code is `CODE.BIN` (it is
  the card's code file, not only the ISO lock's).
- Format (`docs/FORMATS.md` "FILMS.BIN v1", `card/mkfilms.py`): `'OMFS' | u16 1 | u16 n (1..16) | n x {name[12],
  u32 offset, u32 size} | parts`, each part from a 4-byte boundary.
- Firmware (`firmware/src/filmsfile.s`, .ext12): our `fopen` (ext12), after the built-in files and the early load's
  no-card rule, calls `fs_open` (`call fs_open,[d2,d3,a2,a3],64`): a read (`r`) of `C:\OM3MOD\<name>` whose name is a
  part gets one of the file layer's handle slots {offset (>= 28, never 1, a built-in file's mark), the card file's
  handle, size, position}; anything else goes to `OS_FOPEN` as before. `fread` jumps to `fs_read` for such a slot
  (seek to offset + position, read, clamp to the part; MDR cleared before `divu`). `fseek` / `ftell` work on the slot
  as for a built-in file. `fclose` moved from ext13 (full) to filmsfile.s and closes the part's card file. Every
  reader (LOOKS, CURVES, FILMISO, NAMES) is unchanged; a part wins over its own file; a card without FILMS.BIN, a name
  it does not hold, or a file that is not one reads the separate files as before. Nothing at start-up: the files are
  read where they were (the first half-press).
- Space: .ext11 is full on the beta line (65520 of 65536 B after the Border band), so the code is in .ext12:
  130760 of 131072 B (312 B left).
- `patch.py`: when the release has FILMS.BIN and the card already has the user's films (a LOOKS.BIN, or a FILMS.BIN
  with a LOOKS part), it asks before replacing them (no terminal: keeps them); kept, it writes a FILMS.BIN of the
  card's own LOOKS / NAMES / FILMISO with the release's CURVES (as before, when it kept LOOKS.BIN and copied the
  release's CURVES.BIN). Then it takes off the separate files FILMS.BIN holds and the old ISOLOCK.BIN.
- LookLab (`feature/looklab-films-file`, on `main`): firmware choice "v0.41-beta10 or later" writes FILMS.BIN at Save
  to card (and takes the four separate files off), in the card-folder zip and as a single file; Open… reads it.
- Emulator: six tests (`films-file-*`): the looks, the curves and the film ISO come from FILMS.BIN; a part wins over
  its own file; a FILMS.BIN without a part leaves that file to its own; a file that is not one is left alone.
