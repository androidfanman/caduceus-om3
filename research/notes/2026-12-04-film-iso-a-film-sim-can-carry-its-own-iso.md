---
date: 2026-12-04
status: camera-tested
areas: [films]
branch: feature/film-iso
seq: 268
---

## Film ISO: a film sim can carry its own ISO (2026-12-04; camera-tested 2026-12-01 and 2026-12-04, see below; branch feature/film-iso on v0.41-beta7)
A film sim (FILM 1-20) may have an ISO of its own, chosen in LookLab and saved as `OM3MOD/FILMISO.BIN` (format:
docs/FORMATS.md). While that film is on, in a photo mode, the camera holds that ISO; a film without one, video / S&Q,
no file or no card: ISO as before, and the ISO from before the hold comes back. Code: `firmware/src/isocard.s`
(flashed), `firmware/src/isoblock.s` (the card file `OM3MOD/ISOLOCK.BIN`), `card/mkfilmiso.py`.
- **Camera:** camera-tested on an OM-3 on 2026-12-01 (a film's ISO held: "It works!!"; no restart or lag reported)
  and 2026-12-04 (films set to ISO L80 and L100: "the iso 80/100 works as well!"), in test builds whose Film ISO code
  is this branch's byte for byte apart from the debug log line's wording (the camera's builds also carried other test
  code). Not said which steps were tried (Bulb / High Res / Live ND / HDR, custom modes, card out, off and on).
- **ISO values (firmware table, decoded main image 0x5f418e, the stills list as the camera steps it):** Auto 0,
  L80 1194, L100 1280, then ISO 200..102400 in 1/3 steps = 1536 + floor(256 n / 3) (800 = 2048, 1600 = 2304,
  102400 = 3840). The 1 EV table after it also holds 1194 and 1280 (the manual: L80 / L100 "available at all exposure
  step values"). Settings 6 and 1701 live in M at image +0x7CE / +0x7D0. 1195 is not a camera value.
- **Where ISO is written (om-emu, memory watch on M +0x7CE):** the super control panel's ISO cell (front and rear
  dial) and its ISO screen go through the ISO step functions (0x603ffb53 and the one before it; next value
  0x60405049, check 0x603fc320) into the settings core's **Set(d0 id, d1 value) at 0x603f1ea1** with id 1701; the
  core then makes 6 from it. None of them passes our `.hook_set` (sx_set) or the manager 0x60bb528f (the main dial
  goes through the facade's SetValue-by-pointer 0x60bb5473, the rear dial not even that), so Film Rolls' sx_set
  hold (rl_lk) never sees them either. A mode-dial turn writes neither through Set (the camera's block swap).
- **Hook (put in by ISOLOCK.BIN at its load, never flashed):** a 5-byte jump at 0x603f1ea1 (stock `f1 e6 83 1f 8c` =
  mov d1,a2; mov d0,d3; exthu d3; mov d3,d0; all in the 16-byte line 0x603f1ea0) written as Film Rolls' fb_hook
  (uncached view, LOCK, the stock bytes checked first, the opcode last) -> flashed `pi_cs`: id 1701 only -> the
  block's `pb_cs` (d1 = the film's ISO while held, in a photo mode, not refused), the 5 bytes replayed, back to
  0x603f1ea6; every other id goes straight back. Set is not hot in om-emu (about 60 calls in a run of panel work,
  mode turns and half-presses). Guard: 4 rewrites inside 20 ms (the camera itself re-writing) stop the hold until
  the value or the mode changes.
- **Put-back points (flashed calls):** lg_pr, every shutter event (`pi_fchp` in fc_hp's place: fc_hp, then pi_hp;
  .ext13 has no room for a call more); rc_go after fc_fix (a mode change: the timing class of Film Rolls' rl_fix,
  camera-tested); gx_map after cm_hp (a picture-mode change, once its screen closes). Each writes 6, then 1701,
  through the manager when they differ (as Film Rolls' rl_iset); 1701 read back: not taken = refused (the camera's
  limit) -> not written again until the value or the mode code changes. Video / S&Q: nothing at all.
- **Earlier ISO:** kept at the first held write (6 + 1, 1701) in M + 0x3CC00 ('OMPL', check word = the word at +4 ^
  0xa5a55a5a; the free tail before 'OM3S' at + 0x3D000; Film Rolls' old 'OM3F' at + 0x3C800 not touched), written as
  cm_wr (LOCK, UB_BUSY, both aliases, UB_DIRTY); given back (6, then 1701) when the film has none, the file is gone or
  no card is in; without ISOLOCK.BIN the flashed `pi_rst` does it (only if such a record is there: a camera that never
  had a film ISO keeps none, so nothing is written).
- **Card files:** ISOLOCK.BIN (2,880 B; tag 'I' + 3 bytes of the image's SHA-256 at pi_tagref, after FILMROLL.BIN's;
  linked as FILMROLL.BIN by build.py's `link_block`, now shared by both) is loaded at the first shutter event with the
  films in, once a power-on (the loader takes 64..8,192 B, one malloc block); FILMISO.BIN (176 B) is read then and
  again when a card comes back after none. The block keeps room for other card features to join it later (its
  entries and the marked places in pb_hp / pb_txt).
- **Flashed space (free bytes, beta7 -> this branch):** .ext11 704 -> 112, .ext12 184 -> 8, .ext15 40 -> 32; the
  other sections unchanged; nothing in sections 2 / 4's gaps. Heap: one block of 2,880 B for ISOLOCK.BIN.
- **Static checks:** no new `.hook_` section and no new changed run outside our sections (every new call is inside
  our own code); `static:hook-list` / `static:changed-bytes` list the same lines as on a build of v0.41-beta7.
- **om-emu (tools/test/emu_test.py, 16 film-iso-* tests):** a film's ISO set at once as the panel closes (Auto -> 800);
  a film without one, and no FILMISO.BIN, leave ISO alone; FILM 2 (800) -> FILM 3 (1600) -> FILM 4 (none) each at
  once, Auto back; the panel's ISO cell (both dials) and ISO screen held; kept over a power-off, then no file -> the
  earlier ISO back; no code file -> the flashed fallback gives it back; no card at switch-on -> the same; a video boot
  does nothing; nothing before the first look (pi_open after cm_go, Set's bytes stock until then); a code file of
  another firmware refused; L80 / L100 are the panel's own values, set film to film, held at the panel, the user's own
  L100 kept and given back; a file holding 1195 refused whole.
- **Camera only:** the dials / ISO button / menus on the shooting screen and in the viewfinder (om-emu drives only
  the panel), custom-mode recall and mode turns with real photos, Bulb / High Res / Live ND / HDR limits (the
  refusal rule), the photo's ISO tag, a card swapped between two half-presses, Film Rolls together with a film's ISO
  (both would write ISO at a half-press: not handled; not decided).
- **Suite on the build of 236ceda (E1479999 `5ac274a2…5367`, GUIDES `288d5650…e933`, ISOLOCK.BIN `6fea6d75…bdbc`):**
  233 tests, 231 pass, 0 known, 2 FAIL (`static:changed-bytes`, `static:hook-list`), the same two lines a build of
  v0.41-beta7 gave then; the 16 new tests pass. **After merging try/v0.41-beta7 3d879ca (the v0.41 betas' sites in
  `tools/test/hooks.json`, #129):** the same three files, and 233 tests, 233 pass, 0 known, 0 FAIL (exit 0).
