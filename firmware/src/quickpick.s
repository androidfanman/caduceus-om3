/* ---- Metering and Image Aspect on a button (#289, 2026-12-30). Two Button Function choices, "Metering" (code MT_CODE)
 * and "Image Aspect" (code IA_CODE): a press opens the camera's own quick picker, the strip a Drive button opens, with
 * the metering modes or the ratios (5:4, XPan and 21:9 too) in it. A dial or the arrows pick, OK or a half-press ends it.
 *
 * - The camera (research/notes/2026-12-30-metering-and-image-aspect-on-a-button.md): a Drive button's action
 *   (SELECT_MODE_TAKE_DRIVE) has the camera application open SS_REC / ID_ST_SETVAL with a number, and a table
 *   ({number, setting, routine or 0}, Drive's row at QP_ROW) turns the number into the setting that the strip is for. The strip itself
 *   works for any setting with a strip on the super control panel. The camera has no button action of its own for Metering,
 *   and the one named for Image Aspect opens Lens Info Settings.
 * - So our two codes answer the dispatcher with the Drive action (qp_val, from dialswap.s ds_val), and Drive's row in that
 *   table asks qp_pick for the setting. qp_sid holds it, written each time the dispatcher is asked about one of our codes or
 *   about Drive, so a Drive button opens Drive as before.
 * - The names and help lines are the camera's own strings, in its language.
 * - Photo buttons only: build.py dial_swap_menu keeps both out of the video buttons' lists (#281).
 * - The debug log: "quick-picker: metering=N image_aspect=N" (strips opened). */
 .set MT_CODE, 3993               /* our function codes (no stock table holds them; Night Mode is 3992) */
 .set IA_CODE, 3994
 .set QP_DRIVE, 3265              /* the stock Drive function's code, also its setting */
 .set QP_ACT, 62                  /* its action, SELECT_MODE_TAKE_DRIVE */
 .set QP_METER, 1                 /* the setting Metering */
 .set QP_ASPECT, 269              /* the setting Image Aspect */
 .set QP_ROW, 0x615dd848          /* the strip's setting table, Drive's row {5, 3265, 0}: build.py dial_swap_menu */
 .set MT_NAME, 169                /* the camera's own strings: "Metering", "Choose a metering mode." */
 .set MT_HELP, 450
 .set IA_NAME, 70                 /* "Image Aspect", "Change the horizontal-to-vertical ratio when taking pictures." */
 .set IA_HELP, 396
 .set MT_IC, 0x7d05               /* the rows' value pictures "Metering", "Image Aspect" (after night.s 0x7d04; the names as text get cut) */
 .set IA_IC, 0x7d06

.section .ext16,"ax"
/* qp_val <- jmp from dialswap.s ds_val, in the dispatcher's frame: d2 the button's function code (not Dial Swap, Picture
 * Mode or Night Mode), d3 its setting. Ours: ends the dispatcher with Drive's action. Else the stock code goes on. Uses d0. */
qp_val:
 mov QP_METER,d0
 cmp MT_CODE,d2
 beq 1f
 mov QP_ASPECT,d0
 cmp IA_CODE,d2
 beq 1f
 cmp QP_DRIVE,d2
 bne 2f
 mov QP_DRIVE,d0
 movhu d0,(qp_sid)
2:
 mov d3,d0                        /* the stock instructions (0x61083054) */
 call DS_FULL,[d2,d3],8
 jmp DS_VB
1:
 movhu d0,(qp_sid)
 mov QP_ACT,d2
 jmp DS_VE

/* qp_pick <- the routine now in Drive's row at QP_ROW, `calls (a0)` at 0x6127c339 when the strip opens: d0 = the setting it
 * is for. Uses d1, a0. */
qp_pick:
 movhu (qp_sid),d0
 mov QP_DRIVE,d1                  /* asked once per opening: the next one is Drive's unless the dispatcher says ours */
 movhu d1,(qp_sid)
 mov qp_nm,a0
 cmp QP_METER,d0
 beq 1f
 mov qp_na,a0
 cmp QP_ASPECT,d0
 bne 2f
1:
 mov (a0),d1
 inc d1
 mov d1,(a0)
2:
 retf [],0

qp_ic:                             /* jmp from night.s ni_ic (d1 the id): our two rows' pictures, else crop.s cr_ic; a0 <- &descriptor
                                   * word, retf as ar_ic */
 mov mt_icp,a0
 cmp MT_IC,d1
 beq 1f
 mov ia_icp,a0
 cmp IA_IC,d1
 beq 1f
 jmp cr_ic
1:
 retf [],0

/* qp_log: `call qp_log,[d2,d3,a2,a3],24` from the debug log's summary (uses d0, d1, a0, a1, MDR) */
qp_log:
 LGS qp_t1
 mov (qp_nm),d0
 LGD
 LGS qp_t2
 mov (qp_na),d0
 LGD
 ret [d2,d3,a2,a3],24

 .balign 4
qp_nm:
 .long 0                          /* strips opened for Metering, for Image Aspect */
qp_na:
 .long 0
qp_sid:
 .short QP_DRIVE                  /* the setting the next strip is for */
qp_t1:
 .asciz "\r\nquick-picker: metering="
qp_t2:
 .asciz " image_aspect="
 .balign 4
mt_icp:                            /* qp_ic's answers: the descriptors' addresses */
 .long mt_icd
ia_icp:
 .long ia_icd
mt_icd:                            /* the pictures' descriptors (build.py dial_swap_menu: 6H 3I as ds_icd) */
 .short 14, 0, 0, 8, 0, 0
 .long 0, 0, 0
ia_icd:
 .short 14, 0, 0, 8, 0, 0
 .long 0, 0, 0
