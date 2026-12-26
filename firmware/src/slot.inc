/* A COLOR profile's look slot: 64 bytes at P + SLOT_BASE + 64 k. Included by editor.s and xblock.s.
 * LOOKS.BIN and EDITS.BIN records use other offsets (pf_bt maps them). One exception: fw_two reads a record's WB shift
 * through SLOT_WB_FLAGS, SLOT_WB_AB and SLOT_WB_GM, so keep those three adjacent and in that order. */
 .set SLOT_BASE, 32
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
