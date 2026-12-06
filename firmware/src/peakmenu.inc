/* Peaking from the menu (peakmenu.s): our two setting ids, our string ids and the id check (PKCHK, used by the
 * facade wrappers pk_w*), included near the top of editor.s. */
 .set PKB, 0x7d80                 /* our setting ids: PKB "Peaking at half-press" (0 Off, 1 Keep on, 2 Half-press
                                   * only), PKB + 1 "Peaking stays on" (0 Off, 1 On); clear of screen info's
                                   * 0x7d00..0x7d5f and of 0x7e00.. */
 .set PK_NROW, 2
 .set ST_PK0, 0x7f75              /* our strings (st_get): the two rows' names, "Keep on", "Half-press only"
                                   * (after Halation Radius's 0x7f6c..0x7f74) */

 .macro PKCHK to                  /* d0 one of our ids -> jmp \to (uses the flags only) */
 cmp PKB,d0
 bcs 78f
 cmp PKB + PK_NROW,d0
 bcc 78f
 jmp \to
78:
 .endm
