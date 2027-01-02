/* #203 native films, each film's own values: film j's 18 camera values (saturations, contrast, sharpness, shading,
 * shadows, midtones, highlights) are its EDITS.BIN record j's bytes 24..46 (LOOKS.BIN format), or the film as built
 * (LOOKS.BIN record j) while that record is not valid or was made from another build of the film (nf_cur). Stock code
 * that knows COLOR 1 to 4 only takes a film for COLOR 1 (filmearly.s), so while a film is the picture mode COLOR 1's
 * 18 settings stand for the film's: the menus' read and write (sget 0x603f0111, 0x603f011a, the settings manager's
 * write) and GetDefault's read (0x60b86e7f) go to the film's record, and the refresh fills the camera from it. COLOR
 * 1's own settings are never written. The refresh's fill is in filmearly.s (before section 6). Made from film_get /
 * film_set / film_default on experiment/films-native-203 (camera-tested there). */

/* ------------------------------------------------------------------ section 6 */
.section .ext13,"ax"

fl_cvt:                           /* COLOR k -> picture mode value */
 .byte 54, 55, 56, 64
fo_own:                           /* 1 while our own code reads or writes a COLOR's settings (pf_capto, pf_put1): */
 .byte 0                          /* the redirects stand aside */
 .balign 2

/* fo_off: `call fo_off,[],0`, d0 = setting id (16 bits) -> d1 = its byte in a record when it is one of COLOR 1's 18
 * (pf_ids), else 0. Clobbers a0. */
fo_off:
 mov pf_ids,a0
1:
 movhu (a0),d1
 cmp d1,d0
 beq 2f
 add 4,a0
 cmp pf_ids + 4 * 18,a0
 bne 1b
 clr d1
 retf [],0
2:
 movbu (3,a0),d1
 retf [],0

/* fo_film: `call fo_film,[],4` -> d0 = film j when the picture mode is a film, else -1. Clobbers d1, a0, a1. */
fo_film:
 mov SID_PICTURE_MODE,d0
 call value_get,[d2,d3,a2,a3],20
 add -FE_PM0,d0
 cmp FE_N,d0
 bcs 1f
 mov -1,d0
1:
 ret [],4

/* fo_rec: `call fo_rec,[d2,d3,a2,a3],20`, a2 = P with the films loaded, d0 = film j -> a0 = the record of its values,
 * d1 = 1 for its EDITS record, 0 for the film as built; a1 = its EDITS record (0 without EDITS). Clobbers d0. */
fo_rec:
 mov d0,d2
 mov d0,d1
 asl 6,d1
 mov (LPTR,a2),a3
 add d1,a3
 add 32,a3                        /* as built */
 mov (TORG,a2),d3
 cmp 0,d3
 beq 8f
 mov d2,d1                        /* EDITS record j: TWO + 16 + 68 j */
 asl 6,d1
 mov d2,d0
 asl2 d0
 add d0,d1
 add TWO + 16,d1
 add d1,d3
 mov (TORG,a2),a1
 mov (TWO + 12,a1),d0             /* valid */
 mov 1,d1
 asl d2,d1
 and d1,d0
 beq 7f
 mov d2,d0
 call nf_cur,[d2,d3,a2,a3],20
 cmp 0,d0
 beq 7f
 mov d3,a0
 mov d3,a1
 mov 1,d1
 ret [d2,d3,a2,a3],20
7:
 mov a3,a0
 mov d3,a1
 clr d1
 ret [d2,d3,a2,a3],20
8:
 mov a3,a0
 mov 0,a1
 clr d1
 ret [d2,d3,a2,a3],20

/* fo_mat: `call fo_mat,[d2,d3,a2,a3],20`, a2 = P with the films and EDITS loaded, d0 = film j -> a0 = its EDITS
 * record, valid: the film as built copied in when it was not (with its check). Stores: the
 * EDITS image. Clobbers d0, d1, a1. */
fo_mat:
 mov d0,d2
 call fo_rec,[d2,d3,a2,a3],20
 cmp 0,d1
 bne 9f
 mov a0,a3                        /* as built */
 mov a1,d3
 mov a1,a0
 mov a3,a1
 mov 64,d1
 call ub_cpy,[],0
 mov a3,a0
 mov -1,d0
 mov 64,d1
 call sd_crc,[d2,d3],12
 not d0
 mov d3,a0
 mov d0,(64,a0)
 mov (TORG,a2),a1
 mov 1,d1
 asl d2,d1
 mov (TWO + 12,a1),d0
 or d1,d0
 mov d0,(TWO + 12,a1)
 mov d3,a0
9:
 ret [d2,d3,a2,a3],20

/* fo_rd: `call fo_rd,[d2,d3,a2,a3],32`, d0 = setting id (16 bits), d1 = 0 the film's value now, 1 as built -> a1 = 1
 * and d0 = the value when the id is one of COLOR 1's 18 and a film is on, else a1 = 0 with d0 and a0 as at entry.
 * Locals (4) id, (8) a0, (12) kind. Clobbers d1. */
fo_rd:
 mov d0,(4,sp)
 mov a0,(8,sp)
 mov d1,(12,sp)
 movbu (fo_own),d1
 cmp 0,d1
 bne 8f
 call fo_off,[],0
 cmp 0,d1
 beq 8f
 mov d1,d2
 PVAL 8f
 mov (LPTR,a2),d1
 cmp 0,d1
 beq 8f
 call fo_film,[],4
 cmp 0,d0
 blt 8f
 mov d0,d3
 call fo_rec,[d2,d3,a2,a3],20
 mov (12,sp),d1
 cmp 0,d1
 beq 1f
 mov d3,d0                        /* as built */
 asl 6,d0
 mov (LPTR,a2),a0
 add d0,a0
 add 32,a0
1:
 movbu (d2,a0),d0
 extb d0
 mov 1,a1
 ret [d2,d3,a2,a3],32
8:
 mov (4,sp),d0
 mov (8,sp),a0
 mov 0,a1
 ret [d2,d3,a2,a3],32

/* fo_get <- .hook_fgget (0x603f0111, sget's body; every stock call of it is in section 6): d0 = setting id -> d0 =
 * its value, a film's own for COLOR 1's 18 (fo_rd). sget's frame `ret [],4`; keeps d2, d3, a2, a3 as sget. */
fo_get:
 exthu d0
 cmp FO_ID_LO,d0                  /* nearly every read is of another setting */
 bcs 8f
 cmp FO_ID_HI,d0
 bhi 8f
 clr d1
 call fo_rd,[d2,d3,a2,a3],32
 cmp 0,a1
 beq 8f
 ret [],4
8:
 call value_get,[d2,d3,a2,a3],20
 ret [],4

/* fo_def <- .hook_fodef (0x60b86e7f, GetDefault's call value_default,[],4), d0 = setting id, a0 = its argument ->
 * d0 = the default: a film's as built for COLOR 1's 18 (the held-OK reset, the '*' and the Reset guide compare with
 * it). */
fo_def:
 exthu d0
 cmp FO_ID_LO,d0
 bcs 8f
 cmp FO_ID_HI,d0
 bhi 8f
 mov 1,d1
 call fo_rd,[d2,d3,a2,a3],32
 cmp 0,a1
 beq 8f
 ret [],4
8:
 jmp value_default

/* fo_set <- .hook_fgset (0x603f011a; its one stock call is in section 6): d0 = setting id, d1 = value. COLOR 1's 18
 * while a film is on: the film's EDITS record j (fo_mat) takes the value, EDITS and P are marked to save, and the
 * refresh runs for the film (as film_set); d0 = 0. Else the stock write. Frame `ret [],4`, keeps d2, d3, a2, a3. */
fo_set:
 exthu d0
 cmp FO_ID_LO,d0
 bcs 8f
 cmp FO_ID_HI,d0
 bhi 8f
 call fo_wr,[d2,d3,a2,a3],32
 cmp 0,a1
 beq 8f
 clr d0
 ret [],4
8:
 call value_set,[d2,d3,a2],16
 ret [],4

/* fo_wr: `call fo_wr,[d2,d3,a2,a3],32`, d0 = setting id (16 bits), d1 = value -> a1 = 1 when written to a film's
 * record (above), else a1 = 0 with d0, d1 as at entry. Locals (4) id, (8) value, (12) film j. Stores: the EDITS
 * image, its save byte, P+DIRTY. */
fo_wr:
 mov d0,(4,sp)
 mov d1,(8,sp)
 movbu (fo_own),d1
 cmp 0,d1
 bne 8f
 call fo_off,[],0
 cmp 0,d1
 beq 8f
 mov d1,d2
 call fo_film,[],4
 cmp 0,d0
 blt 8f
 mov d0,(12,sp)
 PVAL 8f
 mov (LPTR,a2),d1
 cmp 0,d1
 beq 8f
 mov (TORG,a2),d1
 cmp 0,d1
 beq 8f
 mov (12,sp),d0
 call fo_mat,[d2,d3,a2,a3],20
 mov (8,sp),d0
 movbu d0,(d2,a0)
 mov (TORG,a2),a0
 mov 1,d0
 movbu d0,(TWO + TW_LEN,a0)       /* EDITS.BIN to save */
 movbu d0,(DIRTY,a2)
 mov (12,sp),d1
 add FE_PM0,d1
 clr d0
 call pm_refresh,[d2],160
 mov 1,a1
 ret [d2,d3,a2,a3],32
8:
 mov (4,sp),d0
 mov (8,sp),d1
 mov 0,a1
 ret [d2,d3,a2,a3],32

/* fo_refresh <- fe_refresh with every section in: d2 = film j's picture mode, a2 = the settings set, the refresh's frame on
 * sp -> fe_fill with film j's values (fo_rec), or, without P or the films, its start-up copy (fe_rfvc). Keeps a2. */
fo_refresh:
 add -12,sp                       /* (0) the call slot, (4) a2, (8) d2 */
 mov a2,(4,sp)
 mov d2,(8,sp)
 PVAL 8f
 mov (LPTR,a2),d0
 cmp 0,d0
 beq 8f
 mov (8,sp),d0
 add -FE_PM0,d0
 call fo_sync,[d2,d3,a2,a3],20
 call fo_rec,[d2,d3,a2,a3],20
 mov a0,a1
 mov (4,sp),a2
 add 12,sp
 jmp fe_fill
8:
 mov (4,sp),a2
 mov (8,sp),d2
 add 12,sp
 jmp fe_rfvc

/* fo_all <- .hook_foall (0x60bb5025: call all_next,[d2],8), Initialize All Settings, with every setting back at its
 * default: the films' 18 values and ticks go back too, in use and in every custom mode's set, as COLOR 1 to 4's do. Their
 * Extras stay, as a COLOR's do. Stores: the EDITS image, its save byte, P+DIRTY, ss_ram, ss_dirty,
 * FE_KEPT, FE_KEPT_C. */
fo_all:
 call fo_all1,[d2,d3,a2,a3],24
 jmp all_next

fo_all1:                          /* locals (4) the set, 6 = the image in use */
 clr d0
 movbu d0,(FE_KEPT)               /* nor does the film kept over a video come back */
 movbu d0,(FE_KEPT_C)
 PVAL 9f
 mov (LPTR,a2),d0
 cmp 0,d0
 beq 9f                           /* no films in: nothing to go back to */
 mov (TORG,a2),a3
 cmp 0,a3
 beq 9f
 call ss_ld,[d2,d3,a2,a3],20
 add TWO,a3
 mov 1,d0
 movbu d0,(TW_LEN,a3)
 movbu d0,(DIRTY,a2)
 movbu d0,(ss_dirty)
 mov 6,d0
 mov d0,(4,sp)
 bra 2f
1:
 mov (4,sp),d0
 call ss_base,[],0
 mov a0,a3
 add SS_ED,a3                     /* a set's EDITS image */
2:
 mov (LPTR,a2),a1
 add 32,a1
 mov a3,a0
 add 16,a0
 mov NF,d3
3:
 mov FO_V0,d2                     /* the 12 saturations, then FO_CONTRAST to FO_HIGHLIGHTS (pf_ids) */
4:
 movbu (d2,a1),d0
 movbu d0,(d2,a0)
 inc d2
 cmp FO_SAT12 + 1,d2
 bne 41f
 mov FO_CONTRAST,d2
41:
 cmp FO_HIGHLIGHTS + 1,d2
 bne 4b
 clr d0
 movbu d0,(FO_HIDDEN,a0)
 add 64,a1
 add FO_REC,a0
 add -1,d3
 bne 3b
 mov (4,sp),d0
 add -1,d0
 mov d0,(4,sp)
 cmp 0,d0
 bge 1b
9:
 ret [d2,d3,a2,a3],24

/* the hooks, each over the stock bytes build.py checks */
.section .hook_foall,"ax"
 call fo_all,[d2],8               /* 0x60bb5025 */
.section .hook_fgget,"ax"
 jmp fo_get                       /* 0x603f0111: exthu d0; call value_get,[d2,d3,a2,a3],20 */
 nop
.section .hook_fgset,"ax"
 jmp fo_set                       /* 0x603f011a: exthu d0; call value_set,[d2,d3,a2],16 */
 nop
.section .hook_fodef,"ax"
 call fo_def,[],4                 /* 0x60b86e7f: call value_default,[],4 */

.section .ext13,"ax"
/* pf_own: `call pf_own,[],0` from pf_capto / pf_put1, d2 = k -> fo_own = 1 for COLOR k (its own settings), 0 for slot
 * 4 (its film's, through COLOR 1's ids). Clobbers d0. */
pf_own:
 clr d0
 cmp FL_FSLOT,d2
 beq 1f
 mov 1,d0
1:
 movbu d0,(fo_own)
 retf [],0

/* fo_rst: `call fo_rst,[d2,d3,a2,a3],20` (pg_hold: OK held on the profile's name or on the wheel), a2 = P -> d0 = 1
 * when a film is the picture mode: the film as built again, its saved changes dropped; else 0. Through SetValue(901,
 * the film): fl_set finds slot 4 empty and loads it, with its WB; then the refresh. Clobbers d1, a0, a1. */
fo_rst:
 call fo_film,[],4
 cmp 0,d0
 blt 8f
 mov d0,d2
 mov (LPTR,a2),d1
 cmp 0,d1
 beq 7f
 mov d2,d0
 call fl_bkd,[d2,d3,a2,a3],20
 mov d0,d3                        /* its ART BKT tick stays, as a COLOR's does */
 mov (TORG,a2),a0
 cmp 0,a0
 beq 1f
 add TWO,a0
 mov 1,d1
 asl d2,d1
 not d1
 mov (12,a0),d0
 and d1,d0
 mov d0,(12,a0)
 mov 1,d0
 movbu d0,(TW_LEN,a0)
1:
 clr d0
 movbu d0,(LIDX + FL_FSLOT,a2)
 cmp 0,d3
 beq 2f
 mov d2,d0
 call fl_mat,[d2,d3,a2,a3],20
 mov FO_BKT_BIT,d0
 movbu d0,(FO_HIDDEN,a0)
2:
 call facade,[],4
 mov (a0),a3
 mov (4,a3),a3                    /* SetValue(id, mode 0, value) */
 mov d2,d0
 add FV0,d0
 mov d0,a1
 clr d1
 mov SID_COLOR_MODE,d0
 calls (a3)
 mov d2,d1
 add FE_PM0,d1
 clr d0
 call pm_refresh,[d2],160
7:
 mov 1,d0
 ret [d2,d3,a2,a3],20
8:
 clr d0
 ret [d2,d3,a2,a3],20

/* fe_k4: `call fe_k4,[],12`, d0 = COLOR k 0..3 whose ids a page or row uses -> d0 = the slot of its Extras: k, or
 * FL_FSLOT for k = 0 while a film is the picture mode (stock shows a film through COLOR 1's ids). Clobbers d1.
 * Locals (4) a0, (8) a1. */
fe_k4:
 cmp 0,d0
 bne 9f
 mov a0,(4,sp)
 mov a1,(8,sp)
 mov SID_PICTURE_MODE,d0
 call sget,[],4
 call fl_slot,[],0
 mov (4,sp),a0
 mov (8,sp),a1
 cmp FL_FSLOT,d0
 beq 9f
 clr d0
9:
 ret [],12

/* fo_ks: `call fo_ks,[],12`, d2 = COLOR k 0..3 -> d2 = its slot (fe_k4). fo_ws: the same for d2 = 64 k + x (x < 64).
 * Both keep every other register but MDR. Locals (4) d0, (8) d1. */
fo_ks:
 cmp 0,d2
 bne 9f
 mov d0,(4,sp)
 mov d1,(8,sp)
 mov d2,d0
 call fe_k4,[],12
 mov d0,d2
 bra 8f
fo_ws:
 cmp 64,d2
 bcc 9f
 mov d0,(4,sp)
 mov d1,(8,sp)
 clr d0
 call fe_k4,[],12
 asl 6,d0
 add d0,d2
8:
 mov (4,sp),d0
 mov (8,sp),d1
9:
 ret [],12

/* fe_slot: `call fe_slot,[],0`, d0 = COLOR number (KEY_COLOR_PROFILE) -> d0 = the slot of its Extras: COLOR 1..4 ->
 * 0..3, a film (FE_COLOR0 on) -> FL_FSLOT, else 5 or more (or below 0). */
 .global fe_slot
fe_slot:
 add -1,d0
 cmp FE_COLOR0 - 1,d0
 bcs 9f
 cmp FE_COLOR0 - 1 + FE_N,d0
 bcc 9f
 mov FL_FSLOT,d0
9:
 retf [],0

/* fo_vst: `call fo_vst,[d2,d3,a2,a3],20` from ub_wr, a2 = P with the films loaded -> fo_vbuf = the start-up copy
 * (FE_VC): the film on's tag and values, or a tag of 0 when no film is on. ub_wr puts it into camera memory with its
 * block. Clobbers d0, d1, a0, a1. */
fo_vst:
 mov fo_vbuf,a0
 mov FO_VLEN,d1
 call ub_zero,[],0
 call fo_film,[],4
 cmp 0,d0
 blt 9f
 mov d0,d2
 call fo_rec,[d2,d3,a2,a3],20
 add FO_V0,a0
 mov fo_vbuf + 4,a1
 clr d1
1:
 movbu (d1,a0),d0
 movbu d0,(d1,a1)
 inc d1
 cmp FO_NV,d1
 bne 1b
 mov d2,d0
 add FE_PM0 + FE_VC_TAG,d0
 mov d0,(fo_vbuf)
9:
 ret [d2,d3,a2,a3],20

 .balign 4
fo_vbuf:                          /* fo_vst's copy, FO_VLEN bytes */
 .space FO_VLEN

/* fo_slt: `call fo_slt,[d2,d3,a2,a3],20`, a2 = P, a0 = a film's record: slot 4's Extras (pf_capto's bytes, without the
 * 18 camera values) against it (d1 = 0) or into it (d1 = 1) -> d0 = 1 when they differ (d1 = 0), else 0. Clobbers d1,
 * a0, a1. */
fo_slt:
 mov a0,a3
 mov d1,d3
 mov a2,a1
 add SLOT_BASE + 64 * FL_FSLOT,a1
 clr d2
1:
 mov d2,d0                        /* 24 hues and lightnesses at the same offsets, then the pf_bt pairs */
 mov d2,d1
 cmp 24,d2
 bcs 2f
 mov pf_bt - 48,a0
 add d2,a0
 add d2,a0
 movbu (a0),d0
 movbu (1,a0),d1
 add 24,d1
2:
 movbu (d1,a1),d1
 cmp 36,d0                        /* WB on: bit 0 of the slot's WB flags */
 bne 3f
 and 1,d1
3:
 cmp 0,d3
 beq 4f
 movbu d1,(d0,a3)
 bra 5f
4:
 movbu (d0,a3),d0
 cmp d0,d1
 bne 8f
5:
 inc d2
 cmp 24 + 21,d2
 bcs 1b
 clr d0
 ret [d2,d3,a2,a3],20
8:
 mov 1,d0
 ret [d2,d3,a2,a3],20

/* fo_cap: `call fo_cap,[d2,d3,a2,a3],24`, a2 = P: the film in slot 4 keeps its Extras in its EDITS record, written only
 * when they (or its curves, which live with the record) differ from the record in use. Its 18 camera values are in the
 * record already (fo_wr). Stores: the EDITS image, its save byte, P+DIRTY. Local (4) film j. Clobbers d0, d1, a0, a1. */
fo_cap:
 movbu (LIDX + FL_FSLOT,a2),d0
 add -1,d0
 cmp NF,d0
 bcc 9f
 mov (LPTR,a2),d1
 cmp 0,d1
 beq 9f
 mov (TORG,a2),d1
 cmp 0,d1
 beq 9f
 mov d0,(4,sp)
 call fo_rec,[d2,d3,a2,a3],20
 mov d1,d3
 clr d1
 call fo_slt,[d2,d3,a2,a3],20
 cmp 0,d0
 bne 1f
 cmp 0,d3
 bne 9f
 mov (4,sp),d0                    /* no record yet: curves of its own need one (ck_rec loads them only with it) */
 call cv_jset,[d2,d3,a2,a3],20
 cmp 0,d0
 beq 9f
1:
 mov (4,sp),d0
 call fo_mat,[d2,d3,a2,a3],20
 mov 1,d1
 call fo_slt,[d2,d3,a2,a3],20
 mov (TORG,a2),a0
 mov 1,d0
 movbu d0,(TWO + TW_LEN,a0)       /* EDITS.BIN to save */
 movbu d0,(DIRTY,a2)
9:
 ret [d2,d3,a2,a3],24

/* fo_sw: `call fo_sw,[d2,d3,a2,a3],20`, a2 = P with the films loaded, d0 = film j: slot 4 <- film j's Extras (its
 * record in use, fo_rec), after the film it held kept its own (fo_cap), also in its own slot: a photo of it may still be in
 * development (#301). Stores: P+LIDX+4, slot 4, P+DIRTY, bs_tab. */
fo_sw:
 mov d0,d3
 call fo_cap,[d2,d3,a2,a3],24
 movbu (LIDX + FL_FSLOT,a2),d0
 add -1,d0
 cmp FE_N,d0
 bcc 1f
 mov BS_LEFT,d1
 call bs_put,[d2,d3,a2,a3],28
1:
 mov d3,d0
 inc d0
 movbu d0,(LIDX + FL_FSLOT,a2)
 mov d3,d0
 call fo_rec,[d2,d3,a2,a3],20
 mov a0,a3
 mov FL_FSLOT,d2
 call ss_slot,[d2,d3,a2,a3],20
 mov 1,d0
 movbu d0,(DIRTY,a2)
 ret [d2,d3,a2,a3],20

/* fo_sync: `call fo_sync,[d2,d3,a2,a3],20` from fo_refresh, a2 = P with the films loaded, d0 = film j, the picture
 * mode now -> slot 4 holds film j's Extras, also when the picture mode was set elsewhere than in fl_set (a custom mode,
 * a start-up). d0 kept. */
fo_sync:
 mov d0,d3
 movbu (LIDX + FL_FSLOT,a2),d1
 add -1,d1
 cmp d1,d3
 beq 9f
 call fo_sw,[d2,d3,a2,a3],20
9:
 mov d3,d0
 ret [d2,d3,a2,a3],20

/* fo_ref: `call fo_ref,[d2,d3,a2,a3],20`: a film on -> its values and Extras into use again (pm_refresh ->
 * fo_refresh -> fo_sync), after its record changed; d0 = 1, else 0. Clobbers d1, a0, a1. */
fo_ref:
 call fo_film,[],4
 cmp 0,d0
 blt 8f
 add FE_PM0,d0
 mov d0,d1
 clr d0
 call pm_refresh,[d2],160
 mov 1,d0
 ret [d2,d3,a2,a3],20
8:
 clr d0
 ret [d2,d3,a2,a3],20
