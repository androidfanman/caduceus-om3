---
date: 2026-11-17
status: emulator
areas: [crop]
seq: 120
---

## Crop round 8: the playback label, a diagnosis (2026-11-17; emulator + analysis, camera run pending)
- **Where the label comes from (analysis):** the playback screen (0x61150638.., item 197's copy at (32,sp) =
  screen + 1024, its photo info at (24,sp) = + 180) sets the label (item 34) at 0x611509bc..c2 to index code - 1
  of 4:3, 3:2, 3:4, 16:9, 1:1 from (24,sp) + 78; 0x6128abe0 ignores an index past the widget's count. The photo's
  file holds the crop: maker note (ImageProcessing) AspectRatio 0x1112 = **6 6** for the owner's XPan PB173203
  (AspectFrame 0 0 5183 1919, ExifImageWidth / Height 5184 x 1920). The play module reads it at 0x618dfcde (tag
  4370, its first byte stored at 0x618dfd0f), called from 0x618de947 (the photo's sizes by id from the WH4
  tables, crop.py patches their rows 5..7) and 0x618dfb14 (the 160 x 120 thumbnail). 0x618e2e66 turns id 1 into 3
  for three sizes (0x603865c8). No id -> code table (u8 / u16 / u32, indexed by id or id - 1) and no id switch found
  on the way to the play app's p + 132 + 22 (copies 0x6057ef01, 0x60565096; 0x60570883 clears it).
- **om-emu cannot show it:** in its playback (an XPan photo it took) neither 0x6057f9ed (the play app's info fill),
  0x618dfcde, 0x618de947 nor 0x618e2e66 runs; item 197 is zeros but for the shutter, aperture, date and file number
  strings (UTF-16 at +184, +198, +262, +276, +322..); the code is 0, so 0x611509bc is not reached (0x6115099d
  hides the label).
- **Round 8 (diagnosis only, nothing on screen changes):** `.hook_crl` 0x611509bc (section 7) -> cr_pbl, and
  `.hook_crm` 0x618dfd0f (section 9) -> cr_pmr, both in sections loaded after section 6. From the first half-press:
  the last four AspectRatio reads (seq, id, the call's d0, its caller) and label updates (seq, code); the first
  label update with a code keeps item 197 (416 B) as A, the next with a different item 197 as B, each with the reads
  then. The log line "CROP PLAYBACK (round 8 diagnosis)" prints A's non-zero words and B's words not as A's. The
  next build can then pick the crop up where it is (item 197, or the last read for the photo shown).
- **Start-up:** sections 1..5 are byte-identical to round 7b (camera: normal start-ups); the changes are .ext12,
  6 B in section 7 and 10 B in section 9. static:section-order passes.
- **Suite** (out-cr8, E1479999.BIN 37a0a294…bba2, commit 64c989c): **50 pass**, among them the new
  crop-playback-info-kept (direct calls: info X kept as A, X again not kept, a different Y kept as B; cr_pmr's
  stock instructions, d1 / a1 kept, the read kept), and **2 FAIL** as before: static:hook-list (now crs, crb, crg,
  crh, crl, crm) and static:changed-bytes. Package `test-builds/2026-11-17-crop-round-8`.
- **Camera, round 8 (owner, 2026-11-17, 37a0a294…): "No dice. Still says 16:9. Interestingly enough, the lsf+raw
  also disappears".** Phone photos (main chat): 100-3207 (16:9) shows "16:9" and "LSF+RAW"; 100-3208 (XPan) shows
  the strip, "16:9" and no quality label. Card (card-backups/2026-11-17-crop-round-8-tested): PB173207..210 =
  16:9 5184 x 2920 (AspectRatio 3 3), XPan 5184 x 1920 (6 6), 5:4 4864 x 3888 (5 5), 21:9 5184 x 2224 (7 7).
  **The diagnosis line: events 0, no read, no label update, none kept, but no data either:** the log was last
  written at shutter event 28, before the playback viewing (none of the 28 events is a playback screen; main chat),
  so it says nothing about whether 0x611509bc or 0x618dfd0f ran. Round 9 does not depend on it.
- **Camera, round 8, playback done after a half-press (owner, 2026-11-17; card-backups/2026-11-17-crop-round-8-
  playback3, PB173211 XPan 5184 x 1920 shown, label "16:9"):** "events 2; maker-note AspectRatio reads 0 ...; label
  updates 2, last 4 (seq code): 1 4 2 4"; photo info A: code 4; item 197's non-zero words are UTF-16 strings
  (shutter "1/40" at +180, aperture at +196.., the date / time at +260.., the file number at +320..) and the code
  (+258 = (24,sp) + 78), **no width or height**. **Camera-tested:** the label is set at 0x611509bc from code 4 for an
  XPan photo; the maker-note AspectRatio read 0x618dfd0f is not on playback's path; the photo info holds no size, so
  the code is made upstream from the size (the GUI's shape classifier 0x61101381, round 9's analysis). Earlier tries:
  playback3's order was shoot, shoot, play, shoot; playback2 viewed before the first half-press (cr_on 0: the hooks
  wait for it), round 8's first log was written before the viewing.
