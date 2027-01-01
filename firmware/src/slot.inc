/* A COLOR profile's look slot: 64 bytes at P + SLOT_BASE + 64 k. Included by editor.s and xblock.s.
 * LOOKS.BIN and EDITS.BIN records use other offsets (pf_bt maps them). One exception: fw_two reads a record's WB shift
 * through SLOT_WB_FLAGS, SLOT_WB_AB and SLOT_WB_GM, so keep those three adjacent and in that order. */
 .set SLOT_BASE, 32
 .set SLOT_FILM, 5                /* slots 0..3 COLOR 1..4, 4 the film that is on; 5 + j film j's own (bktfilms.s, slot_at) */
 .set SLOT_END, SLOT_FILM + 20    /* this and up: no photo's slot (BS_SHOT, BS_LEFT are bs_put's own) */
 .set SLOT_WB_FLAGS, 25           /* shift on: bit 0 set and bit 7 clear */
 .set SLOT_WB_AB, 26              /* -7..+7 */
 .set SLOT_WB_GM, 27              /* -7..+7 */
 .set SLOT_HALATION, 30           /* 0..5 */
 .set SLOT_FLAGS, 31              /* bit 1: Hue / Light on */
 .set SLOT_TONE_BALANCE, 33       /* -5..+5 */
 .set SLOT_WB_KELVIN, 34          /* two bytes (FWENC), then the WB mode's two */
 .set SLOT_BLACKS, 47             /* -7..+7 */
 .set SLOT_WHITES, 48             /* -7..+7 */
 .set SLOT_GLOW, 49               /* -5 Glow..+5 Clarity */
 .set SLOT_BORDER, 50             /* -5 black..+5 white */
 .set SLOT_NOISE_FILTER, 51       /* 0 Camera, 1 Standard, 2 Low, 3 Off, 4 High */
 .set SLOT_VIGFIX, 52             /* 0 Camera, 1 Off */
 .set SLOT_GRAIN, 53              /* the level, 0..3 */
 .set SLOT_SHARP, 54              /* -5..+2 */
 .set SLOT_SHADOW_COLOR, 55       /* 0..11 */
 .set SLOT_SHADOW_STRENGTH, 56
 .set SLOT_HIGHLIGHT_COLOR, 57    /* 0..11 */
 .set SLOT_HIGHLIGHT_STRENGTH, 58
/* A film's own slot (bktfilms.s, bs_tab): the slot's 64 bytes, then */
 .set BS_RECORD, 64               /* its record (LOOKS.BIN's layout) */
 .set BS_CURVES, 128              /* its curves, as live[k] (CV_ESZ bytes) */
 .set BS_IN, 156                  /* a word, 1 once the entry is whole */
 .set BS_ENTRY, 160
 .set BS_SHOT, SLOT_END           /* two more entries, to make one in: for a shot, and for a film that leaves slot 4 */
 .set BS_LEFT, BS_SHOT + 1
 .set BS_ALL, BS_LEFT + 1 - SLOT_FILM
