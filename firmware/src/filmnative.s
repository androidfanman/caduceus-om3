/* #203 native films, the card part: stock code that knows COLOR 1 to 4 only takes a film (COLOR 5 to 24, picture
 * modes FE_PM0 on) for COLOR 1, whose ids stand for the film's own values while it is on (filmown.s). */
.section .ext13,"ax"

/* fl_kind: in fl_get's place, d0 = a picture mode setting's id or SID_COLOR_NUMBER -> (a1) = its value, a film's as
 * COLOR 1's: stock's code that asks what kind of profile is on then takes a film for a COLOR. Keeps d2, d3, a2
 * and a3 for the facade's callers, as fl_get1 does. Clobbers d1, a0. */
fl_kind:
 movm [d2,d3,a2,a3],(sp)
 add -12,sp                       /* (0) call slot, (4) return, (8) a1 */
 mov mdr,d1
 mov d1,(4,sp)
 mov a1,(8,sp)
 cmp SID_COLOR_NUMBER,d0
 bne 1f
 call sget,[],4
 call fe_colno,[],0
 bra 2f
1:
 call sget,[],4
 call fe_color,[],0
2:
 mov (8,sp),a1
 mov d0,(a1)
 mov (4,sp),d1
 mov d1,mdr
 add 12,sp
 movm (sp),[d2,d3,a2,a3]
 clr d0
 rets

/* fl_there: `call fl_there,[a2],8`, d2 = film j -> d0 = 1 when the lists offer film j (photo, P valid, the films loaded,
 * the film not Empty and ticked in Picture Mode Settings), else 0. #283: no film in the list, the names or the dial steps
 * in video / S&Q. fl_shn: the same, video or not: the tick. Both keep d2 and a2, clobber d1, d3, a0, a1. */
fl_there:
 movbu (UI_PSW),d1
 cmp 2,d1
 bne 8f
fl_shn:
 PVAL 8f
 mov (LPTR,a2),a0
 cmp 0,a0
 beq 8f
 mov d2,d0
 call fl_has,[],0
 cmp 0,d0
 beq 9f
 mov d2,d0
 call fl_hid,[d2,d3,a2,a3],20
 xor 1,d0
9:
 ret [a2],8
8:
 clr d0
 ret [a2],8

/* fl_hid: `call fl_hid,[d2,d3,a2,a3],20`, a2 = P, d0 = film j -> d0 = 1 when it is not ticked (FO_HIDDEN of its EDITS
 * record, while that record is in use, as fo_rec), else 0. fl_bkd: the same, 1 when ART BKT takes it. Clobbers d1, a0, a1. */
fl_bkd:
 mov FO_BKT_BIT,d3
 bra 1f
fl_hid:
 mov FO_HIDDEN_BIT,d3
1:
 mov (TORG,a2),a1
 cmp 0,a1
 beq 8f
 mov d0,d2
 mov FO_REC,d1
 mul d1,d0
 mov a1,a0
 add d0,a0
 movbu (TWO + 16 + FO_HIDDEN,a0),d0
 and d3,d0
 beq 9f
 mov 1,d1
 asl d2,d1
 mov (TWO + 12,a1),d0             /* valid */
 and d1,d0
 beq 9f
 mov d2,d0
 call nf_cur,[d2,d3,a2,a3],20
9:
 ret [d2,d3,a2,a3],20
8:
 clr d0
 ret [d2,d3,a2,a3],20

/* fl_tick <- cn_sv (the facade's SetValue, entered by `calls`: d1 mode, a1 value) with d0 = film j for id FLT + j: the
 * tick page's OK (mode 3) or a dial step turns film j's tick over, mode 0 (a value) does nothing. The flag goes into its
 * EDITS record, so each custom mode has its own, as stock's ticks. A record made for it starts with the film's own
 * curves, not what an older record left. Then what stock does after COLOR 1's tick (after_set, tell_set): the camera
 * leaves a hidden profile that is on. d0 = FLK - FLT + j: the same for film j's tick in ART BKT Setting. Keeps d2, d3, a2,
 * a3; d0 = 0. Stores: the EDITS image, its save byte, P+DIRTY. */
fl_tick:
 movm [d2,d3,a2,a3],(sp)
 add -20,sp                       /* (0) call slot, (4) return, (8) j, (12) the tick's bit, (16) COLOR 1's tick */
 mov mdr,d2
 mov d2,(4,sp)
 mov FO_HIDDEN_BIT,d2
 mov d2,(12,sp)
 mov SID_COLOR_1_SHOWN,d2
 mov d2,(16,sp)
 cmp FLK - FLT,d0
 bcs 1f
 add FLT - FLK,d0
 mov FO_BKT_BIT,d2
 mov d2,(12,sp)
 mov SID_COLOR_1_BKT,d2
 mov d2,(16,sp)
1:
 mov d0,(8,sp)
 cmp 0,d1
 beq 9f
 PVAL 9f
 mov (LPTR,a2),d0
 cmp 0,d0
 beq 9f
 mov (TORG,a2),d0
 cmp 0,d0
 beq 9f
 mov (8,sp),d0
 call fl_mat,[d2,d3,a2,a3],20
 movbu (FO_HIDDEN,a0),d0
 mov (12,sp),d1
 xor d1,d0
 movbu d0,(FO_HIDDEN,a0)
 mov (TORG,a2),a0
 mov 1,d0
 movbu d0,(TWO + TW_LEN,a0)       /* EDITS.BIN to save */
 movbu d0,(DIRTY,a2)
 mov (16,sp),d0
 call after_set,[d2,d3,a2,a3],32
 mov (16,sp),d0
 call tell_set,[d2],8
9:
 mov (4,sp),d1
 mov d1,mdr
 add 20,sp
 movm (sp),[d2,d3,a2,a3]
 clr d0
 rets

/* fl_mat: `call fl_mat,[d2,d3,a2,a3],20`, fo_mat for a tick: a record made for it starts with the film's own curves. As
 * fo_mat: a2 = P, d0 = film j -> a0 = its EDITS record. Clobbers d0, d1, a1. */
fl_mat:
 mov d0,d2
 call fo_rec,[d2,d3,a2,a3],20
 cmp 0,d1
 bne 1f
 movbu (LIDX + FL_FSLOT,a2),d0
 add -1,d0
 cmp d0,d2
 beq 1f                           /* in slot 4: its curves are in use */
 mov CV_ESZ,d0
 mul d2,d0
 mov cv_ram + CV_ED,a0
 add d0,a0
 mov CV_ESZ,d1
 clr d0
2:
 movbu d0,(a0)
 inc a0
 add -1,d1
 bne 2b
1:
 mov d2,d0
 call fo_mat,[d2,d3,a2,a3],20
 ret [d2,d3,a2,a3],20

/* fe_star <- .hook_festar (0x61247500: mov (24,sp),d0; mov 1,d1; and a byte of sub d1,d0), the shooting screen's '*'
 * for an edited COLOR: picture 52 + its COLOR number (24,sp), which stock has for 1 to 4. A film's is COLOR 1's.
 * Leaves d1 = 1, as stock. */
fe_star:
 mov (24,sp),d0
 call fe_colno,[],0
 add 52,d0
 mov 1,d1
 jmp fe_starjoin

.section .hook_festar,"ax"
 jmp fe_star                      /* 0x61247500 */

.section .ext13,"ax"
/* fe_cn <- .hook_fecn1 / .hook_fecn2 (0x60b1d090 / 0x60cce951: call aget,[],4 with d0 = 903), the Color Vivid wheel
 * and the second wheel picture, drawn by COLOR number 1 to 4 only (both in section 6's code): a film's (5 to 24) as
 * COLOR 1's. aget reads the setting manager, not the facade, so fl_get never sees these reads. `call fe_cn,[],4`, d0
 * = 903 -> d0 = 1..4 or stock's other. Clobbers d1. */
fe_cn:
 call aget,[],4
 call fe_colno,[],0
 ret [],4

.section .hook_fecn1,"ax"
 call fe_cn,[],4
.section .hook_fecn2,"ax"
 call fe_cn,[],4

.section .ext13,"ax"
/* fe_tk32 / fe_tk16 / fe_tk8 <- .hook_fetk32 / 16 / 8 (0x611c7738 / 51 / 6b), stock's lookups in a {u32 key, u32
 * value} table: d0 = key, d1 = count, a1 = table, (12,sp) = out, stored as u32 / u16 / u8. They run in the caller's
 * `call ...,[d2,d3],8` frame. As stock, then one more try on a miss: a film's picture mode (FE_PM0..FE_PM_LAST) as
 * COLOR 1's (fe_color). The menus' tables keyed by picture mode (the control panel's name and place, the shooting
 * screen's picture) know COLOR 1 to 4 only. Where COLOR 1's value is its name's text (ST_CP1, the control panel's
 * title), a film's is its own name's. Out: d0 = the value found, else the key (a film's: COLOR 1's). The caller's frame is the saved d2 and
 * d3 only, so 8 B of our own: (0,sp) = the width | (film j + 1) << 8, (4,sp) = the count around fe_color. Clobbers a0
 * (d1, a1 kept). */
 .set ST_CP1, 2755                /* stock text: "Color Profile 1" */
fe_tk32:
 clr d2
 bra fe_tk
fe_tk16:
 mov 1,d2
 bra fe_tk
fe_tk8:
 mov 2,d2
fe_tk:
 add -8,sp
 mov d2,(0,sp)
1:
 mov a1,a0                        /* stock's loop */
 clr d3
 cmp d3,d1
 bls 5f
 setlb
 mov (a0),d2
 cmp d2,d0
 beq 7f
 inc d3
 add 8,a0
 cmp d1,d3
 lcs
5:
 cmp FE_PM0,d0                    /* a miss: a film's mode tries COLOR 1's */
 bcs 9f
 cmp FE_PM_LAST,d0
 bhi 9f
 mov d1,(4,sp)
 mov (0,sp),d3
 mov d0,d2
 add 1 - FE_PM0,d2
 asl 8,d2
 or d2,d3
 mov mdr,d2
 call fe_color,[],0               /* writes (0,sp) and MDR */
 mov d2,mdr
 mov d3,(0,sp)
 mov (4,sp),d1
 bra 1b
7:
 mov (4,a0),d0
 mov (20,sp),a0                   /* the out pointer, (12,sp) for stock */
 mov (0,sp),d3
 mov d3,d2
 lsr 8,d2
 beq 71f                          /* not a film */
 and 0xff,d3
 cmp ST_CP1,d0
 bne 71f
 mov ST_F0 - 1,d0
 add d2,d0
71:
 cmp 1,d3
 beq 8f
 bhi 6f
 mov d0,(a0)
 bra 9f
8:
 movhu d0,(a0)
 bra 9f
6:
 movbu d0,(a0)
9:
 add 8,sp
 retf [d2,d3],8

.section .hook_fetk32,"ax"
 jmp fe_tk32                      /* 0x611c7738 */
.section .hook_fetk16,"ax"
 jmp fe_tk16                      /* 0x611c7751 */
.section .hook_fetk8,"ax"
 jmp fe_tk8                       /* 0x611c776b */


.section .ext13,"ax"
/* fe_ev <- .hook_feev (0x618e5ebc: movbu (a1),d0; cmp 1,d0; and beq's first byte), RAW Data Edit's develop fill, a1 =
 * the edit's COLOR number, a3 = the copy's record. Stock reads COLOR 1 to 4's values from the camera's settings, and
 * COLOR 1's for any other number (#154: a film took COLOR 1's). When fe_evr gives a record, its
 * 18 values go where stock's fill puts them (the #203 prototype's places, camera-tested) and the fill ends as stock's
 * (0x618e5e36). Else stock fills from the COLOR fe_evr gives. */
 .set ER_SHARPNESS, 37648          /* the copy's record: halves */
 .set ER_CONTRAST, 37654
 .set ER_SATURATIONS, 37694
 .set ER_SHADING, 37722            /* bytes */
 .set ER_SHADOWS, 38221
 .set ER_HIGHLIGHTS, 38222
 .set ER_MIDTONES, 38223
 .macro EV_HALF from, to
 movbu (\from,a0),d1
 extb d1
 movhu d1,(\to,a3)
 .endm
 .macro EV_BYTE from, to
 movbu (\from,a0),d1
 movbu d1,(\to,a3)
 .endm
fe_ev:
 movm [d2,d3,a2,a3],(sp)
 add -8,sp                        /* (0) call slot, (4) a1 */
 mov a1,(4,sp)
 movbu (a1),d0
 call fe_evr,[d2,d3,a2,a3],28
 mov (4,sp),a1
 add 8,sp
 movm (sp),[d2,d3,a2,a3]
 cmp 0,a0
 bne 3f
 cmp 1,d0
 bne 1f
 jmp fe_ev_c1
1:
 jmp fe_ev_c2
3:
 EV_HALF FO_SHARPNESS, ER_SHARPNESS
 EV_HALF FO_CONTRAST, ER_CONTRAST
 EV_BYTE FO_SHADING, ER_SHADING
 EV_BYTE FO_SHADOWS, ER_SHADOWS
 EV_BYTE FO_HIGHLIGHTS, ER_HIGHLIGHTS
 EV_BYTE FO_MIDTONES, ER_MIDTONES
 .irp n, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
 EV_HALF FO_V0 + \n, ER_SATURATIONS + 2 * \n
 .endr
 jmp fe_ev_end

/* fe_evr: `call fe_evr,[d2,d3,a2,a3],28`, d0 = a COLOR number (1 to 4, a film's 5 to 24) -> a0 = the record (LOOKS.BIN
 * layout) that holds a film's own values (fo_rec: its EDITS record, else the film as built), or 0 and d0 = the COLOR
 * number whose camera settings hold them (#203: COLOR k always holds its own). Locals (4) number. Stores: a film's bs_tab
 * entry. */
fe_evr:
 mov d0,(4,sp)
 add -FE_COLOR0,d0
 cmp FE_N,d0
 bcc 9f
 PVAL 9f
 mov (LPTR,a2),a0
 cmp 0,a0
 beq 9f
 mov d0,d2
 call fl_has,[],0
 cmp 0,d0
 beq 9f
 mov d2,d0
 mov BS_SHOT,d1                   /* no shot in playback */
 call bs_put,[d2,d3,a2,a3],28     /* its Extras for the development (jp_n), as it need not be in slot 4 */
 mov d2,d0
 call fo_rec,[d2,d3,a2,a3],20
 ret [d2,d3,a2,a3],28
9:
 mov (4,sp),d0
 mov 0,a0
 ret [d2,d3,a2,a3],28

.section .hook_feev,"ax"
 jmp fe_ev                        /* 0x618e5ebc */

.section .ext13,"ax"
/* #155: the RAW and JPEG edits offer the films. Their stock tables, lengthened: build.py copies each stock table in
 * front of the films' rows here and points stock at the copy, so stock's own list, converters, pictures and labels
 * find the films. 504 and 505 share one copy (the stock tables are the same). */
 .set ER_TAIL_PAGE, 0x615806c4     /* stock: the last word of the edit page's labels */
 .set ER_TAIL_ROWS, 0x615189b4     /* and of the edit rows' */
 .set ER_ROW, 64                   /* a validator row: {engine 11, 0, COLOR number}, the rest 0 */
.balign 4
fe_er_rows:                       /* 504 / 505's validator rows: 48 stock, then the films' */
 .space 48 * ER_ROW
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FE_ENGINE_COLOR, 0, FE_COLOR0 + \j
 .space ER_ROW - 12
 .endr
fe_er_vals:                       /* and their values */
 .space 48 * 4
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FE_PM0 + \j
 .endr
 .macro ER_PICS first
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FE_PM0 + \j, \first + \j
 .endr
 .endm
fe_er_cell:                       /* {picture mode, picture}: the 82 x 62 cells (stock 0x616460d8, 48) */
 .space 48 * 8
 ER_PICS IC_FL0
fe_er_strip:                      /* the strip's 100 x 76 cells (stock 0x61647118, 49) */
 .space 49 * 8
 ER_PICS IC_FM0
 .macro ER_NAMES tail, twice=0
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FE_PM0 + \j
 .short 4, ST_F0 + \j
 .long \tail
 .if \twice
 .long FE_PM0 + \j
 .short 4, ST_F0 + \j
 .long \tail
 .endif
 .endr
 .endm
fe_er_page:                       /* the page's labels {picture mode, type, id, tail} (stock 0x61582790, 48): a film's name */
 .space 48 * 12
 ER_NAMES ER_TAIL_PAGE
fe_er_edited:                     /* an edited profile's (stock 0x615829d0, 8) */
 .space 8 * 12
 ER_NAMES ER_TAIL_PAGE
fe_er_labels:                     /* two a profile, without and with '*' (stock 0x6151c160, 56) */
 .space 56 * 12
 ER_NAMES ER_TAIL_ROWS, 1

fe_er_shown:                      /* {picture mode, the setting that shows it}: the edits' lists (stock 0x61645af0, 48) */
 .space 48 * 8
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FE_PM0 + \j
 .short FLT + \j, 0
 .endr
/* Picture Mode Settings, the page of ticks: its rows' settings (stock 0x6152999a, 47) and their labels {id, u16 type,
 * u16 text, tail} (stock 0x6156b5c0, 47 of 28 B). A film's follow COLOR 4's. */
 .set TK_TAIL, 0x6156b26c         /* stock: a label's tail */
fe_tk_ids:
 .space 47 * 2
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .short FLT + \j
 .endr
.balign 4
fe_tk_rows:
 .space 47 * 28
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FLT + \j
 .short 4, ST_F0 + \j
 .long TK_TAIL, 0, 0, 0, 0
 .endr

/* fe_erl: `call fe_erl,[d2,a2],12` from fl_mk2 (section 6 is in): 504 and 505's validator records (stock, section 2,
 * read while the camera starts) -> the copies with the films (fe_er_rows, fe_er_vals; build.py filled their stock part
 * and checked the records). Clobbers d0, a0. */
 .set ER_RECORD_504, 0x606195a0    /* stock: {u16 sid, u16, rows, values, u16 size, u16 row} */
 .set ER_RECORD_505, 0x606195b4
 .set ER_SIZE, 68 * ER_ROW
fe_erl:
 mov ER_RECORD_504,a0
 call fe_er1,[],0
 mov ER_RECORD_505,a0
 call fe_er1,[],0
 ret [d2,a2],12
fe_er1:
 mov fe_er_rows,d0
 mov d0,(4,a0)
 mov fe_er_vals,d0
 mov d0,(8,a0)
 mov ER_SIZE,d0
 movhu d0,(12,a0)
 ret [],0
