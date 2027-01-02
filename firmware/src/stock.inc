/* Stock data addresses used in more than one place, firmware 1.1. Included by editor.s and xblock.s.
 * Routines go in editor.ld: a call to a .set address assembles wrong. */
 .set GUI_STATE_PTR, 0x603713a4   /* points at GUI_STATE */
 .set GUI_STATE, 0x62ce5864       /* u8 parent, u8 child: 0x0801 (read as u16) the shooting screen */
 .set PICTURE_TABLE_PTR, 0x60379740 /* points at the picture table: 4 x picture id -> descriptor */
 .set CURVE_PALETTE, 0x614a5fe0   /* the curve pages' 256 ARGB entries */
 .set LABEL_TAIL, 0x6154b480      /* a zero word, last field of every stock label {u16 type, u16 id, u32} */
 .set WB_TUNE_IDS, 0x615d1944     /* 13 x u32 {WB mode, stills A-B setting id, movie A-B setting id} */
 .set UI_PSW, 0xa32d9d0d          /* u8 the photo / movie / S&Q switch: 2 photo */
 .set UI_DIAL, 0xa32d9d0c         /* u8 the mode dial's position: 8 = B */
 .set BKT_HALF, 0x60042e2a        /* u16 read before and after an ART BKT frame's profile goes in */
 .set JOB_REQUEST, 0x604b6d86     /* the camera's own callback, at +0 of every request made for a photo's job */
 .set SEC_READY, 0xa32de58c       /* bit id - 1: section id is in (set at 0x60046064) */
 .set GFX_HEAP, 0x6303a340         /* the list of the graphics engine's memory areas (0x617b6fad): +4 the first one */
