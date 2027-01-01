/* #203 native films: films are COLOR 5 to 24, picture modes FE_PM0 to FE_PM_LAST (filmearly.s, filmlist.s). */
 .set FE_PM0, 66                  /* film 1's picture mode */
 .set FE_COLOR0, 5                /* and its COLOR number */
 .set FE_N, 20                    /* films */
 .set FE_PM_LAST, FE_PM0 + FE_N - 1
 .set FE_LAST_STOCK_PM, 65
 .set FE_ENGINE_COLOR, 11         /* a stored row's first word on a COLOR */
 .set FE_NATURAL, 1               /* the picture mode stock falls back to, always shown */
 .set FE_SHOWN_N, 3200            /* the shown-id lookup's operand at its site */
 .set FE_LIST_KEY, -8             /* the shooting mode of the settings list being loaded, from a2 */
 .set FE_VIDEO_1, 76              /* stock's video shooting modes, as its own tests have them (0x60456d17): */
 .set FE_VIDEO_3, 89              /* FE_VIDEO_1, + 1, FE_VIDEO_3, + 1 (fe_load) */
 .set FE_KIND_111, 116             /* setting ids stock lacks, read at the kind reads (build.py FE_KIND_READS): the picture */
 .set FE_KIND, 0x2800             /* mode, and FE_KIND + 504 / 505 / 901 / 903, with a film's read as COLOR 1's */
 .set FLT, 0x2c00                 /* FLT + j: film j's tick in Picture Mode Settings, a setting id stock lacks */
 .set FLK, 0x2c20                 /* FLK + j: and its tick in ART BKT Setting */
 .set FO_HIDDEN, 63               /* a film's EDITS record: bit 0 = not ticked, so out of the lists, bit 1 = ART BKT takes it */
 .set FO_HIDDEN_BIT, 1
 .set FO_BKT_BIT, 2
 .set FE_ALIAS_PM, 54             /* COLOR 1's picture mode, which stock code that knows COLOR 1 to 4 takes a film for */
 .set FO_ID_LO, 904               /* COLOR 1's 18 settings' ids lie in FO_ID_LO..FO_ID_HI (pf_ids) */
 .set FO_ID_HI, 978
 .set FO_V0, 24                   /* a record's camera values: bytes FO_V0..FO_V0 + FO_NV - 1 (LOOKS.BIN format) */
 .set FO_NV, 23
 .set FO_REC, 68                  /* an EDITS record's bytes */
 .set FO_CONTRAST, 41
 .set FO_SHARPNESS, 42
 .set FO_SHADING, 43
 .set FO_HIGHLIGHTS, 46
 .set FO_SAT12, 35                /* its Saturation 12, Shadows and Midtones, which the refresh keeps in registers */
 .set FO_SHADOWS, 44
 .set FO_MIDTONES, 45
 .set FE_VC, 0xa295c800           /* a film's start-up copy in camera memory (M + 0x3C100, uncached; FE_VC_C cached): */
 .set FE_VC_C, 0x6295c800         /* its tag, then bytes FO_V0.. of its values. Tag: FE_VC_TAG + the film's picture */
 .set FE_VC_TAG, 0x56330000       /* mode */
 .set FO_VLEN, 28                 /* the copy's bytes, a multiple of 4 */
 .set FE_KEPT, FE_VC + FO_VLEN    /* u8 a film's COLOR number held while video is loaded, given back to photo (#284), */
 .set FE_KEPT_C, FE_VC_C + FO_VLEN /* in camera memory after the start-up copy (uncached, cached) */
 .set FL_FSLOT, 4                 /* the slot (P + 32 + 64 k) that holds the film on's Extras; P+LIDX+FL_FSLOT = j + 1 */
 .set FE_ALL_READY, 0x200         /* SEC_READY's bit for section 10: every section in */
