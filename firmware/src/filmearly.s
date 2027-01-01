/* #203 native films, the part that runs before section 6 is in: films are COLOR 5 to 24, picture modes FE_PM0 to
 * FE_PM_LAST. Film j keeps its own values (its EDITS.BIN record, filmown.s) and stock code that knows COLOR 1 to 4 only
 * takes a film for COLOR 1. The camera reads its stored picture mode while it starts: it takes COLOR 4 for a mode it
 * does not know and fills the current settings from the mode's values. The hooks below are in section 2 and can run
 * before section 6 is copied (research/notes/2026-11-17-crop-round-7-the-boot-loop.md), so this lives in section 1's
 * tail. Made from research/films-native/flashed.s and flashed_load.s on experiment/films-native-203 (camera-tested
 * there). */

 .section .ext1,"ax"
 .balign 4
fe_rows:                          /* film j's two stored rows (stock table 0x605b49d4): its picture mode (111, 504, 505),
                                   * 4 words, then its last COLOR (901), 2 words */
 .irp n, 5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24
 .long FE_ENGINE_COLOR, 0, \n, 0, FE_ENGINE_COLOR, \n
 .endr
fe_on:                            /* 1 once the card code has the films (fl_mk2): the lists ask it which are there */
 .byte 0

/* fe_refresh <- the refresh's jump by picture mode (.hook_ferf, 0x60403316: cmp 65,d2 and its branch), d2 = picture
 * mode. A film fills from its own values (fo_refresh), or before every section is in from its start-up copy (fe_rfvc).
 * Clobbers d0, d1, a0, a1. */
fe_refresh:
 cmp FE_LAST_STOCK_PM,d2
 bls 4f
 cmp FE_PM0,d2
 bcs 2f
 cmp FE_PM_LAST,d2
 bhi 2f
 mov (SEC_READY),d0               /* every section in (filmown.s fo_refresh reaches past section 6) */
 and FE_ALL_READY,d0
 beq fe_rfvc
 jmp fo_refresh
2:
 jmp fe_rfdflt
4:
 jmp fe_rfstock

/* fe_rfvc: a film's start-up copy (FE_VC, written with camera memory by filmown.s fo_vst) when its tag is this film's,
 * else COLOR 1's branch. d2 = the film's picture mode, the refresh's frame on sp. Clobbers d0, d1, a1. */
fe_rfvc:
 mov (FE_VC),d0
 mov d2,d1
 add FE_VC_TAG,d1
 cmp d1,d0
 bne 1f
 mov FE_VC + 4 - FO_V0,a1
 bra fe_fill
1:
 mov FE_ALIAS_PM,d2
 jmp fe_rfstock

/* fe_fill: a1 = a record whose bytes FO_V0.. are a film's values (LOOKS.BIN format) -> the refresh's frame as COLOR
 * 1's branch fills it (fe_ftab), then on at its join with d0 = Saturation 12, d3 = Shadows, a3 = Midtones. Keeps a2.
 * Clobbers d0, d1, d2, a0. */
fe_fill:
 clr d3
 mov d3,(36,sp)
 mov d3,(28,sp)
 mov 1,d0
 mov d0,(24,sp)
 mov fe_ftab,a0
 clr d2
1:
 movbu (d2,a0),d1
 cmp 0,d1
 beq 2f
 mov d2,d0
 add FO_V0,d0
 movbu (d0,a1),d0
 extb d0
 mov sp,a3
 add d1,a3
 mov d0,(a3)
2:
 inc d2
 cmp FO_NV,d2
 bne 1b
 movbu (FO_SHADOWS,a1),d3
 extb d3
 movbu (FO_MIDTONES,a1),d0
 extb d0
 mov d0,a3
 movbu (FO_SAT12,a1),d0
 extb d0
 jmp fe_rfjoin

fe_ftab:                          /* record byte FO_V0 + i -> its place in the refresh's frame (0: a register, or none) */
 .byte 132, 136, 60, 64, 68, 48, 52, 56, 72, 88, 92, 0   /* Saturation 1..12 (12: d0) */
 .byte 0, 0, 0, 0, 0              /* WB, Blacks, Whites: not the camera's */
 .byte 16, 32, 80, 0, 0, 8        /* Contrast, Sharpness, Shading, Shadows (d3), Midtones (a3), Highlights */

/* fe_color: d0 = picture mode -> d0 = the same, a film's as COLOR 1's. `call fe_color,[],0`. */
 .global fe_color
fe_color:
 cmp FE_PM0,d0
 bcs 9f
 cmp FE_PM_LAST,d0
 bhi 9f
 mov FE_ALIAS_PM,d0
9:
 retf [],0

/* fe_colno: d0 = COLOR number (KEY_COLOR_PROFILE) -> d0 = the same, a film's (FE_COLOR0 on) as COLOR 1's.
 * `call fe_colno,[],0`. */
 .global fe_colno
fe_colno:
 cmp FE_COLOR0,d0
 bcs 9f
 cmp FE_COLOR0 + FE_N - 1,d0
 bhi 9f
 mov 1,d0
9:
 retf [],0

/* fe_id: d2 = setting id -> d0 = where its stored row holds the COLOR number: 8 for a picture mode (111, and the RAW
 * / JPEG edit's 504 / 505, which take a film photo's own: #155), 4 for the last COLOR, else 0. `call fe_id,[],0`.
 * Clobbers d0. */
fe_id:
 clr d0
 cmp SID_COLOR_MODE,d2
 bhi 1f                           /* most ids the converters see are above all four */
 beq 2f
 mov 8,d0
 cmp SID_PICTURE_MODE,d2
 beq 1f
 cmp SID_PICTURE_MODE_504,d2
 beq 1f
 cmp SID_PICTURE_MODE_505,d2
 beq 1f
 clr d0
1:
 retf [],0
2:
 mov 4,d0
 retf [],0

/* fe_of_row: d2 = setting id, d3 = its stored row -> d0 = the film's picture mode, or 0. `call fe_of_row,[],4`.
 * Clobbers d0, d1, a0. */
fe_of_row:
 call fe_id,[],0
 cmp 0,d0
 beq 9f
 mov d3,a0
 mov (a0),d1
 cmp FE_ENGINE_COLOR,d1
 bne 8f
 add d0,a0
 mov (a0),d0
 add FE_PM0 - FE_COLOR0,d0
 cmp FE_PM0,d0
 bcs 8f
 cmp FE_PM_LAST,d0
 bls 9f
8:
 clr d0
9:
 ret [],4

/* fe_row_of: d2 = setting id, d3 = value -> a0 = the film's stored row in fe_rows, or 0. `call fe_row_of,[],4`.
 * Clobbers d0, d1, a0. */
fe_row_of:
 mov 0,a0
 cmp FE_PM0,d3
 bcs 9f
 cmp FE_PM_LAST,d3
 bhi 9f
 call fe_id,[],0
 cmp 0,d0
 beq 9f
 mov d3,d1                        /* * 24, a film's two rows */
 add -FE_PM0,d1
 mov d1,a0
 add d1,d1
 add a0,d1
 asl 3,d1
 add fe_rows,d1
 cmp 4,d0
 bne 1f
 add 16,d1
1:
 mov d1,a0
9:
 ret [],4

/* fe_r2v / fe_v2r <- the starts of the converters 0x604050be / 0x604050e5 (.hook_fer2v / .hook_fev2r): d0 = setting
 * id, d1 = stored row or value -> d0 = value or stored row, in their frame [d2,d3,a2],16. */
fe_r2v:
 mov d1,d3
 mov d0,d2
 exthu d2
 call fe_of_row,[],4
 cmp 0,d0
 beq 1f
 ret [d2,d3,a2],16
1:
 mov d2,d0
 call fe_rec,[],4
 jmp fe_r2v_on
fe_v2r:
 mov d1,d3
 mov d0,d2
 exthu d2
 call fe_row_of,[],4
 cmp 0,a0
 beq 1f
 mov a0,d0
 ret [d2,d3,a2],16
1:
 mov d2,d0
 call fe_rec,[],4
 jmp fe_v2r_on

/* fe_r2v2 / fe_v2r2 <- the starts of 0x6040539a / 0x604053c8 (.hook_fer2v2 / .hook_fev2r2), the same with a settings
 * set: d0 = setting id, a0 = stored row or value, d1 = the set -> d0, in their frame [d2,d3,a2,a3],20. */
fe_r2v2:
 mov a0,a3
 mov a0,d3
 mov d1,a2
 mov d0,d2
 exthu d2
 call fe_of_row,[],4
 cmp 0,d0
 beq 1f
 ret [d2,d3,a2,a3],20
1:
 mov a2,d1
 mov d1,d3
 mov d2,d0
 call fe_rec2,[],4
 jmp fe_r2v2_on
fe_v2r2:
 mov a0,a3
 mov a0,d3
 mov d1,a2
 mov d0,d2
 exthu d2
 call fe_row_of,[],4
 cmp 0,a0
 beq 1f
 mov a0,d0
 ret [d2,d3,a2,a3],20
1:
 mov d3,a3                        /* the value */
 mov a2,d1
 mov d1,d3
 mov d2,d0
 call fe_rec2,[],4
 jmp fe_v2r2_on

/* fe_shown <- the shown-id lookup 0x60400b6d (.hook_fesh): picture mode d0 -> the id of the setting that shows or
 * hides it in the lists. A film goes by Natural's, which stock always shows, before the card code has the films and
 * while film j is there (fl_there). A film not there goes by FLB + j, which reads 0 (hidden): stock's own reads
 * (value_get, as the check at 0x603f66e3 that puts a hidden 901 back to COLOR 1) never reach fl_get, which answers
 * the list's. Leaves by its frame [d2,d3],8, or on at the lookup. Clobbers d1, a0, a1, as the lookup. */
fe_shown:
 mov d0,d2
 add -FE_PM0,d2
 cmp FE_PM_LAST - FE_PM0,d2
 bhi 1f
 movbu (fe_on),d1
 cmp 0,d1
 beq 2f
 add -8,sp                        /* (0) a call slot: (0,sp) here holds the caller's saved register, (4) mdr: */
 mov mdr,d1                       /* the call overwrites it and retf returns through it */
 mov d1,(4,sp)
 mov 1,d0                         /* section 6 not in yet: there, as before the card code */
 mov (SEC_READY),d1
 and 0x20,d1
 beq 3f
 call fl_there,[a2],8             /* d2 = j, kept */
3:
 mov (4,sp),d1
 mov d1,mdr
 add 8,sp
 cmp 0,d0
 bne 2f
 mov d2,d0
 add FLB,d0
 retf [d2,d3],8
2:
 mov FE_NATURAL,d0
1:
 mov d0,a1
 mov FE_SHOWN_N,d0
 jmp fe_shown_on

/* fe_load <- the settings list load's stored-set read at 0x60404a58 (.hook_feld, `call bank_get,[d2],8`): a3 = the
 * list entry {id, set}, a2 = its table entry + 8. One stored slot holds the last COLOR (1111) for every shooting mode.
 * Video knows COLOR 1 to 4 only and its start stalls on a film's number (camera, 2026-12-29): a load into video gives
 * COLOR 1 and keeps the film in FE_KEPT. A load into another mode gives the film back while the stored picture
 * mode is a film, or else the film kept from video, unless the list's own value is a film (#284's behavior). FE_KEPT is
 * in camera memory, saved with the COLOR picked in video, so a power-off in video keeps the film too. It is given back
 * only with the switch at photo. Any value there but a film's number
 * is no film. Clobbers d1. */
fe_load:
 call bank_get,[d2],8
 movhu (a3),d1
 cmp SID_LAST_COLOR,d1
 bne 9f
 movhu (FE_LIST_KEY,a2),d1
 add -FE_VIDEO_1,d1               /* FE_VIDEO_1 / _2 */
 cmp 2,d1
 bcs 5f
 add FE_VIDEO_1 - FE_VIDEO_3,d1   /* FE_VIDEO_3 / _4 */
 cmp 2,d1
 bcs 5f
 mov d0,d2                        /* another mode */
 mov SID_STORED_PM,d0
 call current_get,[],4
 add FE_COLOR0 - FE_PM0,d0
 mov d0,d1
 add -FE_COLOR0,d1
 cmp FE_N,d1
 bcs 3f
 mov d2,d0
 cmp FE_COLOR0 - 1,d0
 bhi 3f                           /* the list's own value is a film */
 movbu (UI_PSW),d1
 cmp 2,d1
 bne 9f
 movbu (FE_KEPT),d1
 mov d1,d2
 add -FE_COLOR0,d2
 cmp FE_N,d2
 bcc 9f
 mov d1,d0
3:
 clr d1
4:
 movbu d1,(FE_KEPT)
 movbu d1,(FE_KEPT_C)
 bra 9f
5:                                /* video */
 mov d0,d1
 cmp FE_COLOR0 - 1,d0
 bls 9f
 mov 1,d0                         /* COLOR 1, which stock takes a film for */
 bra 4b
9:
 ret [d2],8

/* the hooks, each over the stock bytes build.py checks */
.section .hook_ferf,"ax"
 jmp fe_refresh                   /* 0x60403316: cmp 65,d2; and the start of its branch */
.section .hook_fer2v,"ax"
 jmp fe_r2v                       /* 0x604050be: mov d1,d3; mov d0,d2; exthu d2; mov d2,d0; a call's first byte */
.section .hook_fev2r,"ax"
 jmp fe_v2r                       /* 0x604050e5: the same */
.section .hook_fer2v2,"ax"
 jmp fe_r2v2                      /* 0x6040539a: mov a0,a3; mov d1,d3; mov d0,d2; exthu d2; mov d2,d0 */
.section .hook_fev2r2,"ax"
 jmp fe_v2r2                      /* 0x604053c8: the same */
.section .hook_fesh,"ax"
 jmp fe_shown                     /* 0x60400b6d: mov d0,a1; mov 3200,d0 (FE_SHOWN_N) */
.section .hook_feld,"ax"
 call fe_load,[d2],8              /* 0x60404a58: call bank_get,[d2],8 */
