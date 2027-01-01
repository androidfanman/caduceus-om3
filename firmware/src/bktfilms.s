/* The films in ART BKT (#301, #134). The camera lists COLOR 1 to 4 and its own profiles; the films go in after them in the
 * list of ticks, in the shot's record and in the menus' two counts. Slot 4 holds one film's Extras, so each film a shot
 * takes has its own entry here (slot SLOT_FILM + j, slot.inc), made when the shot's record is. Made from bracket_* on
 * experiment/films-native-203 (camera-tested there, without grain and the other Extras). */
.section .ext15,"ax"

 .set BS_MAX, 48                  /* the camera's limit of frames */
 .set BS_LIST, 38252              /* in a photo's record: a list of BS_ROW bytes a frame (0x60560af1) */
 .set BS_ROW, 44

 .balign 32
bs_tab:                           /* only used uncached (+ LV_UNC): other CPUs develop too */
 .space BS_ENTRY * BS_ALL
bs_any:                           /* 1 once a film is in (uncached too) */
 .long 0
 .balign 32

/* slot_p: `call slot_p,[],0`, d0 = a slot (0 to 4, SLOT_FILM + j), a2 = P -> a0 = its entry. slot_at: the same with P looked
 * up, which must be valid for 0 to 4. Clobber d0, d1, MDR. */
 .global slot_at
slot_at:
 cmp SLOT_FILM,d0
 bcc 1f
 asl 6,d0
 add SLOT_BASE,d0
 mov d0,a0
 add POOL - 1,a0
 movhu (STATE),d0
 add d0,a0
 ret [],0
slot_p:
 cmp SLOT_FILM,d0
 bcc 1f
 asl 6,d0
 add SLOT_BASE,d0
 mov d0,a0
 add a2,a0
 ret [],0
1:
 mov 0,a0
 bra 2f
/* bs_cv: cv_lk's for a film's own slot: the same, a0 = its curves. */
bs_cv:
 mov BS_CURVES,a0
2:
 add -SLOT_FILM,d0
 mov BS_ENTRY,d1
 mul d1,d0
 add bs_tab + LV_UNC,d0
 add d0,a0
 ret [],0

/* bs_put: `call bs_put,[d2,d3,a2,a3],28`, a2 = P with the films loaded, d0 = film j, d1 = BS_SHOT or BS_LEFT -> film j's
 * entry from its record in use (fo_rec). Made aside and then copied in words, so a photo still being developed from the
 * same look never reads half of it. Locals (4) j, (8) d1. Clobbers d0, d1, a0, a1. */
bs_put:
 mov d0,(4,sp)
 mov d1,(8,sp)
 call fo_rec,[d2,d3,a2,a3],20
 mov a0,a3
 mov (8,sp),d2
 call ss_slot,[d2,d3,a2,a3],20    /* the slot and its curves */
 mov d2,d0
 call slot_at,[],0
 mov a0,a2
 mov a2,a1
 add BS_RECORD,a1
 clr d1
1:
 movbu (d1,a3),d0
 movbu d0,(d1,a1)
 inc d1
 cmp FO_HIDDEN,d1
 bne 1b
 clr d0
 movbu d0,(FO_HIDDEN,a1)          /* the ticks are no part of the look */
 movbu (36,a1),d0                 /* WB on: bit 0 (pf_capto) */
 and 1,d0
 movbu d0,(36,a1)
 mov 1,d0
 mov d0,(BS_IN,a2)
 mov d0,(bs_any + LV_UNC)
 mov (4,sp),d0
 add SLOT_FILM,d0
 call slot_at,[],0
 mov BS_ENTRY / 4,d1
2:
 mov (a2),d0
 mov d0,(a0)
 inc4 a2
 inc4 a0
 add -1,d1
 bne 2b
 ret [d2,d3,a2,a3],28

/* bs_has: `call bs_has,[],0`, d0 = film j -> d0 = its slot, SLOT_FILM + j, or -1 when it has no entry. Clobbers d1, a0. */
bs_has:
 mov d0,a0
 mov BS_ENTRY,d1
 mul d1,d0
 add bs_tab + LV_UNC + BS_IN,d0
 mov d0,d1
 mov a0,d0
 mov d1,a0
 mov (a0),d1
 add SLOT_FILM,d0
 cmp 0,d1
 bne 1f
 mov -1,d0
1:
 ret [],0

/* fl_bkt: `call fl_bkt,[a2],8`, d2 = film j -> d0 = 1 when ART BKT takes it (ticked, and there), else 0. Keeps d2, a2.
 * Clobbers d1, d3, a0, a1. */
fl_bkt:
 PVAL 8f
 mov (LPTR,a2),a0
 cmp 0,a0
 beq 8f
 mov d2,d0
 call fl_has,[],0
 cmp 0,d0
 beq 9f
 mov d2,d0
 call fl_bkd,[d2,d3,a2,a3],20
9:
 ret [a2],8
8:
 clr d0
 ret [a2],8

/* bs_next: `call bs_next,[d3,a2,a3],20`, d2 = the film to start at, d0 = the film that is on (any other number: none) ->
 * d2 = the next film the shot takes besides it, FE_N when there is none. Clobbers d0, d1, a0, a1. Local (4) d0. */
bs_next:
 mov d0,(4,sp)
1:
 cmp FE_N,d2
 bcc 9f
 mov (4,sp),d0
 cmp d0,d2
 beq 2f
 call fl_bkt,[a2],8
 cmp 0,d0
 bne 9f
2:
 inc d2
 bra 1b
9:
 ret [d3,a2,a3],20

/* bs_rec <- .hook_bkrec (0x60560d67), the end of the shot's list, in its maker's frame: (20,sp) = the record, (24,sp),
 * (27,sp) = the picture mode and COLOR number that are on, d3 = the frames so far; its locals at (12,sp), (16,sp) are free.
 * Each film ticked besides the one that is on, as 0x60560e9c lists COLOR 1 to 4. */
 .macro BS_HALF from, to
 movbu (\from,a1),d0
 extb d0
 movhu d0,(\to,a0)
 .endm
 .macro BS_BYTE from, to
 movbu (\from,a1),d0
 movbu d0,(\to,a0)
 .endm
bs_rec:
 extbu d3
 mov d3,(16,sp)
 mov -1,d1
 movbu (24,sp),d0
 cmp FE_ENGINE_COLOR,d0
 bne 1f
 movbu (27,sp),d1
 add -FE_COLOR0,d1
1:
 mov d1,(12,sp)
 clr d2
2:
 mov (12,sp),d0
 call bs_next,[d3,a2,a3],20
 cmp FE_N,d2
 bcc 9f
 mov (16,sp),d0
 cmp BS_MAX,d0
 bcc 9f
 PVAL 9f
 mov d2,d0
 mov BS_SHOT,d1
 call bs_put,[d2,d3,a2,a3],28
 mov d2,d0
 add SLOT_FILM,d0
 call slot_at,[],0
 mov a0,a1
 add BS_RECORD,a1
 mov (16,sp),d0
 mov BS_ROW,d1
 mul d1,d0
 add BS_LIST,d0
 mov (20,sp),a0
 add d0,a0
 mov FE_ENGINE_COLOR,d0
 movbu d0,(a0)
 mov d2,d0
 add FE_COLOR0,d0
 movbu d0,(13,a0)
 BS_HALF FO_CONTRAST, 2
 BS_HALF FO_SHARPNESS, 4
 BS_BYTE FO_SHADOWS, 38
 BS_BYTE FO_HIGHLIGHTS, 39
 BS_BYTE FO_MIDTONES, 40
 BS_BYTE FO_SHADING, 43
 .irp n, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
 BS_HALF FO_V0 + \n, 14 + 2 * \n
 .endr
 mov (16,sp),d0
 inc d0
 mov d0,(16,sp)
 inc d2
 bra 2b
9:
 mov (20,sp),a1
 mov (16,sp),d3
 mov BS_ROW,d0
 mul d0,d3
 jmp bs_rec_on

/* bs_n: `call bs_n,[d2,d3,a2,a3],24`, d0 = the film that is on, d1 = the frames there is room for -> d0 = the films the shot
 * takes besides it. Locals (4) d0. Clobbers d1, a0, a1. */
bs_n:
 mov d0,(4,sp)
 mov d1,a3
 mov 0,a2
 clr d2
1:
 cmp a3,a2
 bge 9f
 mov (4,sp),d0
 call bs_next,[d3,a2,a3],20
 cmp FE_N,d2
 bcc 9f
 inc a2
 inc d2
 bra 1b
9:
 mov a2,d0
 ret [d2,d3,a2,a3],24

/* The menus' two lists of running numbers, one a frame, closed by a 0. bs_ct1 <- .hook_bkct1 (0x60cc0e8e): a3 = the list, a2 =
 * where its length is, d3 = the picture mode that is on, which is in it. bs_ct2 <- .hook_bkct2 (0x60cebea7): a2 = the list,
 * d2 = its length, a3 = that picture mode, which is not. The camera's next number is one short after its last profile, so a
 * number is its place + 1. */
bs_ct1:
 mov d3,d0
 add -FE_PM0,d0
 movhu (a2),d2
 mov BS_MAX,d1
 sub d2,d1
 call bs_n,[d2,d3,a2,a3],24
1:
 cmp 0,d0
 beq 9f
 mov d2,d1
 add d1,d1
 inc d2
 movhu d2,(d1,a3)
 add -1,d0
 bra 1b
9:
 movhu d2,(a2)
 mov d2,d0
 clr d1
 add d0,d0
 movhu d1,(d0,a3)
 jmp bs_ct1_on
bs_ct2:
 exthu d2
 mov a3,d0
 add -FE_PM0,d0
 mov BS_MAX - 1,d1
 sub d2,d1
 call bs_n,[d2,d3,a2,a3],24
1:
 cmp 0,d0
 beq 9f
 mov d2,d1
 add d1,d1
 inc d2
 movhu d2,(d1,a2)
 add -1,d0
 bra 1b
9:
 mov d2,d0
 add d0,d0
 clr d1
 movhu d1,(d0,a2)
 jmp bs_ct2_on

/* bs_code <- .hook_bkcode (0x60549b45), where a frame's COLOR number (a0 = where it is) has no maker-note code: the camera
 * knows 1 to 4, logs, and puts 0, and playback then draws no profile. A film's gets COLOR 1's, as a single photo of a film
 * does (0x604568fb). */
 .set BS_COLOR_1_CODE, 9
bs_code:
 movbu (a0),d0
 add -FE_COLOR0,d0
 cmp FE_N,d0
 bcc 1f
 mov BS_COLOR_1_CODE,d0
 jmp bs_code_put
1:
 mov 1,d0                         /* the camera's own steps, where the hook sits */
 mov d0,(4,sp)
 movbu (a0),d0
 jmp bs_code_on

.section .hook_bkrec,"ax"
 jmp bs_rec
.section .hook_bkct1,"ax"
 jmp bs_ct1
.section .hook_bkct2,"ax"
 jmp bs_ct2
.section .hook_bkcode,"ax"
 jmp bs_code

.section .ext13,"ax"
/* ART BKT Setting, the page of ticks: as Picture Mode Settings' (fe_tk_ids, fe_tk_rows; stock 0x61529a18 and 0x6156bca4, 48
 * rows). A film's follow the camera's. */
fe_bk_ids:
 .space 48 * 2
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .short FLK + \j
 .endr
.balign 4
fe_bk_rows:
 .space 48 * 28
 .irp j, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
 .long FLK + \j
 .short 4, ST_F0 + \j
 .long TK_TAIL, 0, 0, 0, 0
 .endr
