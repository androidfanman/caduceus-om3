/* ---- COLOR names (2026-12-07; research/notes/, "COLOR names"): a name of the user's own for each
 * of COLOR 1-4, typed on the camera's Custom Mode Name keyboard, shown for "Color Profile k" while no film is on it.
 *
 * Menu: build.py gives Shooting Menu 1 > Custom Mode (photo: page 0xfa, C1..C5) four more rows, ids CN_R + k, label
 * ST_CN0 + k. OK on one runs cn_go0..3 (the row record's own OK function) and opens screen 0x284, C1's name keyboard.
 *
 * Keyboard: it keeps each of a name's 12 characters in a setting of its own, through the facade. .hook_cno (every
 * keyboard's opening) decides once per opening whose name this is: cn_ed = k + 1 only when one of our rows opened it,
 * else 0 (C1..C5's and the movie modes' names, Artist, ...: as stock). .hook_cnl (load) and .hook_cns (save) then use our
 * ids CNB + 16 k + i in place of C1's 15335..15346: C1's name is neither read nor written. cn_lk is set during the
 * opening's load only, as the menus use the same loader to show C1's name.
 *
 * Kept in M + 0x3CE00 ('OM3N', CRC), written as screeninfo.s writes its record. No record or a bad one = no names. */
 .set CNB, 0x7c00                /* facade ids CNB + 16 k + i: character i of COLOR k + 1's name */
 .set CN_R, CNB + 64              /* the rows' ids */
 .set CN_END, CN_R + 4
 .set ST_CN0, 0x7fc0              /* strings: the rows' "COLOR 1" / "COLOR 1 : name" */
 .set ST_CNT, 0x7fc4              /* the C1 keyboard's title: "COLOR k", or "C1" (4652) as stock */
 .set IC_CN0, 0x7bf0              /* pictures: the COLOR row's hint (the camera's table has ~20000) */
 .set CN_C, 0x6295d500            /* M image 0x62920700 + 0x3CE00 */
 .set CN_U, 0xa295d500
 .set CN_MAGIC, 0x4e334d4f        /* "OM3N" */
 .set CN_LEN, 80                  /* +0 magic, +4 u16 1, +6 u16 len, +8 CRC-32 of 12.., +12 0, +16 4 x 16 (12 used) */
 .set CN_C1IDS, 0x61526f14        /* the camera's name ids: ten lists of 12, C1's first */

.section .ext16,"ax"                /* section 4's gap (GX5): .ext15 has no room */
 .balign 2
 .macro CNCHK miss
 cmp CNB,d0
 bcs \miss
 cmp CN_END,d0
 bcc \miss
 .endm

cn_get:                           /* <- facade +12 (CALLS: d0 id, a1 out) */
 CNCHK 1f
 cmp 0,a1
 beq 1f
 add -16,sp                       /* (0) call slot, (4) MDR, (8) a1, (12) id */
 mov a1,(8,sp)
 mov d0,(12,sp)
 mov mdr,d0
 mov d0,(4,sp)
 call cn_ld,[d2,d3,a2,a3],20
 mov (12,sp),d0
 add -CNB,d0
 cmp 64,d0
 bcs 2f
 clr d0                           /* a row: no value */
 bra 3f
2:
 mov cn_ram + 16,a0
 add d0,a0
 movbu (a0),d0
3:
 mov (8,sp),a1
 mov d0,(a1)
 mov (4,sp),d0
 mov d0,mdr
 add 16,sp
 clr d0
 rets
1:
 jmp hzc_wget                     /* the level colour rows (levelmenu.s), then peaking from the menu, then cv_get */

cn_dfl:                           /* <- facade +156 (GetDefault): no character */
 CNCHK 1f
 cmp 0,a1
 beq 1f
 clr d0
 mov d0,(a1)
 rets
1:
 jmp hzc_wdfl                     /* the level colour rows, peaking from the menu, then si_dfl */

cn_sv:                            /* <- facade +4 (SetValue, CALLS: d0 id, d1 mode, a1 value) */
 CNCHK 1f
 add -16,sp
 mov a1,(8,sp)
 mov d0,(12,sp)
 mov mdr,d0
 mov d0,(4,sp)
 call cn_ld,[d2,d3,a2,a3],20
 mov (8,sp),d1
 cmp 32,d1                        /* ASCII only, else the name ends here */
 bcs 2f
 cmp 127,d1
 bcs 3f
2:
 clr d1
3:
 mov (12,sp),d0
 add -CNB,d0
 cmp 64,d0
 bcc 4f                           /* a row: nothing to keep */
 mov cn_ram + 16,a0
 add d0,a0
 movbu d1,(a0)
 and 15,d0
 cmp 11,d0                        /* the last character: keep the record */
 bne 4f
 call cn_wr,[d2,d3,a2,a3],20
4:
 mov (4,sp),d0
 mov d0,mdr
 add 16,sp
 clr d0
 rets
1:
 add -FLT,d0
 cmp NF,d0
 bcs 5f
 add FLT - FLK,d0
 cmp NF,d0
 bcs 6f
 add FLK,d0
 jmp hzc_wsv                      /* the level colour rows, peaking from the menu, Lowest S/S, then si_sv */
6:
 add FLK - FLT,d0
5:
 jmp fl_tick                      /* Picture Mode Settings, ART BKT Setting: a film's tick (filmnative.s) */

cn_ld:                            /* call cn_ld,[d2,d3,a2,a3],20: the record into cn_ram, once */
 movbu (cn_ok),d0
 cmp 0,d0
 bne 9f
 mov 1,d0
 movbu d0,(cn_ok)
 mov CN_C,a3
 mov (a3),d0
 cmp CN_MAGIC,d0
 bne 8f
 movhu (4,a3),d0
 cmp 1,d0
 bne 8f
 movhu (6,a3),d0
 cmp CN_LEN,d0
 bne 8f
 mov -1,d0
 mov a3,a0
 add 12,a0
 mov CN_LEN - 12,d1
 call sd_crc,[d2,d3],12
 not d0
 mov (8,a3),d1
 cmp d1,d0
 bne 8f
 mov cn_ram,a0
 mov a3,a1
 mov CN_LEN,d1
 call ub_cpy,[],0
 bra 9f
8:
 mov cn_ram,a0
 mov CN_LEN,d1
 call ub_zero,[],0
9:
 ret [d2,d3,a2,a3],20

cn_wr:                            /* call cn_wr,[d2,d3,a2,a3],20: as si_wr; held back (cn_pend) while the camera saves M */
 mov CN_MAGIC,d0
 mov d0,(cn_ram)
 mov 1,d0
 movhu d0,(cn_ram + 4)
 mov CN_LEN,d0
 movhu d0,(cn_ram + 6)
 mov -1,d0
 mov cn_ram + 12,a0
 mov CN_LEN - 12,d1
 call sd_crc,[d2,d3],12
 not d0
 mov d0,(cn_ram + 8)
 clr d0
 call LOCK,[d2],8
 mov d0,d3
 movbu (UB_BUSY),d0
 cmp 0,d0
 bne 8f
 mov CN_C,a0
 mov cn_ram,a1
 mov CN_LEN,d1
 call ub_cpy,[],0
 mov CN_U,a0
 mov cn_ram,a1
 mov CN_LEN,d1
 call ub_cpy,[],0
 mov 1,d0
 movbu d0,(UB_DIRTY)
 bra 7f
8:
 mov 1,d0
 movbu d0,(cn_pend)
 movbu (si_pend),d0
 cmp 0,d0
 bne 7f
 mov 2,d0                         /* si_upd calls cn_rt at the next shooting-screen update (2: not for si_wr) */
 movbu d0,(si_pend)
7:
 mov d3,d0
 call UNLOCK,[d2],8
 ret [d2,d3,a2,a3],20

cn_str:                           /* call cn_str,[d2,d3,a2,a3],20: d0 = COLOR k -> a0 its name in UTF-16, 0 none */
 mov d0,d3
 call cn_ld,[d2,d3,a2,a3],20
 mov d3,d0
 asl 4,d0
 mov cn_ram + 16,a0
 add d0,a0
 add d0,d0
 mov cn_u,a1
 add d0,a1
 mov a1,a2
 clr d3                           /* any character but a space? */
 mov 12,d1
1:
 movbu (a0),d0
 cmp 0,d0
 beq 3f
 cmp 32,d0
 beq 2f
 mov 1,d3
2:
 movhu d0,(a1)
 inc a0
 add 2,a1
 add -1,d1
 bne 1b
3:
 clr d0
 movhu d0,(a1)
 mov a2,a0
 cmp 0,d3
 bne 4f
 mov 0,a0
4:
 ret [d2,d3,a2,a3],20

cn_tt:                            /* <- fl_tt with no film there (its frame): COLOR k's own name, else as stock */
 mov (12,sp),d0
 clr d1
 cmp 2755,d0
 beq 1f
 inc d1
 cmp 2756,d0
 beq 1f
 inc d1
 cmp 2757,d0
 beq 1f
 inc d1
1:
 mov d1,d0
 call cn_str,[d2,d3,a2,a3],20
 mov (12,sp),d0
 mov (4,sp),d3
 mov (8,sp),a2
 add 16,sp
 cmp 0,a0
 beq 2f
cn_ttr:                           /* a0 = the name (the tests look here) */
 ret [d2],8
2:
 jmp st_stk

cn_rt:                            /* <- si_upd, si_pend set: call cn_rt,[d2,d3,a2,a3],20: the records held back */
 movbu (si_pend),d0
 cmp 1,d0
 bne 1f
 call si_wr,[d2,d3,a2,a3],20
 bra 2f
1:
 clr d0
 movbu d0,(si_pend)
2:
 movbu (cn_pend),d0
 cmp 0,d0
 beq 3f
 clr d0
 movbu d0,(cn_pend)
 call cn_wr,[d2,d3,a2,a3],20
3:
 ret [d2,d3,a2,a3],20

/* cn_go0..3 <- a COLOR row's OK function, cn_go4 <- C1's Custom Mode Name row's (the menu's 0x611a2705: calls, a0 the
 * menu -> d0 4 = go on to the record's screen) */
cn_go0:
 mov 1,d0
 bra 1f
cn_go1:
 mov 2,d0
 bra 1f
cn_go2:
 mov 3,d0
 bra 1f
cn_go3:
 mov 4,d0
 bra 1f
cn_go4:
 clr d0
1:
 movbu d0,(cn_k)
 mov 4,d0
 rets

/* cn_open <- .hook_cno (0x611f9f3a, a keyboard opens: d0 = what it edits, 8 = C1's name; a0 the editor) */
cn_open:
 clr d1
 cmp 8,d0
 bne 1f
 movbu (cn_k),d1
1:
 movbu d1,(cn_ed)
 movbu d1,(cn_lk)
 clr d1
 movbu d1,(cn_k)
 call kb_open,[d2,d3,a2,a3],68
 clr d1
 movbu d1,(cn_lk)
 ret [d2,d3,a2,a3],20

cn_ll:                            /* <- .hook_cnl (stock mov 0x61526f14,a3: C1's ids): the list to load */
 mov CN_C1IDS,a3
 movbu (cn_lk),d0
 cmp 0,d0
 beq 1f
 asl2 d0
 mov cn_lp - 4,a0
 add d0,a0
 mov (a0),a3
1:
 jmp kb_lback

cn_sl:                            /* <- .hook_cns (stock mov 0x61526f14,a1): the list to save; keeps d1, d2, d3, a0, a2, a3 */
 mov CN_C1IDS,a1
 movbu (cn_ed),d0
 cmp 0,d0
 beq 1f
 asl2 d0
 mov cn_lp - 4,a1
 add d0,a1
 mov (a1),a1
1:
 jmp kb_sback

cn_rd:                            /* <- .hook_cnr (0x612040b9, the C1..C5 page draws row d0's value): none on ours */
 cmp 5401,d0
 bne 1f
 jmp cp_c5
1:
 cmp CN_R,d0
 bcs 2f
 cmp CN_END,d0
 bcc 2f
 ret [d2,d3,a2,a3],108
2:
 jmp cp_go

cn_st:                            /* <- st_get's end (the string getter's frame: ret [d2],8; d0 the id), else hzc_str */
 cmp ST_CNT,d0
 bne 1f
 movbu (cn_ed),d1
 cmp 0,d1
 bne 3f
 mov 4652,d0
 bra 9f
3:
 mov d1,d0
 add -1,d0
 clr d1
 bra 4f
1:
 cmp ST_CN0,d0
 bcs 9f
 cmp ST_CNT,d0
 bcc 9f
 add -ST_CN0,d0
 mov 1,d1
4:
 call cn_lab,[d2,d3,a2,a3],20
 ret [d2],8
9:
 jmp hzc_str                      /* the level colour rows, Lowest S/S, Dial Swap, peaking from the menu, then fv_chk */

/* cn_lab: call cn_lab,[d2,d3,a2,a3],20: d0 = COLOR k, d1 = 1 with its name -> a0 "COLOR k", "COLOR k : name" */
cn_lab:
 mov d0,d2
 mov d1,d3
 asl 6,d0
 mov cn_lb,a2                     /* 64 B each; the title after the four */
 cmp 0,d3
 bne 1f
 mov 4 * 64,d0
1:
 add d0,a2
 mov a2,a1
 mov cn_color,a0
 mov 6,d1
2:
 movbu (a0),d0
 movhu d0,(a1)
 inc a0
 add 2,a1
 add -1,d1
 bne 2b
 mov d2,d0
 add 49,d0
 movhu d0,(a1)
 add 2,a1
 clr d0
 movhu d0,(a1)
 cmp 0,d3
 beq 9f
 mov a1,a3
 mov d2,d0
 call cn_str,[d2,d3,a2,a3],20
 cmp 0,a0
 beq 9f
 mov 32,d0
 movhu d0,(a3)
 movhu d0,(4,a3)
 mov 58,d0                        /* " : " as the camera's "C1 : name" */
 movhu d0,(2,a3)
 add 6,a3
3:
 movhu (a0),d0
 movhu d0,(a3)
 add 2,a0
 add 2,a3
 cmp 0,d0
 bne 3b
9:
 mov a2,a0
 ret [d2,d3,a2,a3],20
/* Picture Mode: INFO on the COLOR row (111) of a COLOR with no film opens COLOR k's name on the same keyboard, in the
 * place of Picture Mode's own screen: that is an object at PM_SCR (0x6124f4e5 makes it from a kind and an item, 0x6124f435
 * + free take it away: the camera's own entry 0x6125bfbe and exit of Picture Mode), and the keyboard's is the same class.
 * The GUI state stays Picture Mode's, whose exit (half-press, ...) takes away whichever one is there.
 * cn_ev <- cv_ev (Picture Mode's event handler, CALLS: d0 event, d1, a0, a1) */
 .set PM_SCR, 0x6037dfa0
 .set KB_VT, 0x615781f4           /* the keyboard's vtable */
cn_ev:
 cmp 0x9014,d0
 beq 1f
 cmp 0x900d,d0                    /* OK, still down from the keyboard's End, is not Picture Mode's: neither its release */
 beq 0f                           /* (closes it) nor its hold (resets the row) */
 cmp 0x903e,d0
 beq 0f
 cmp 0xf802,d0
 beq 0f
 cmp 0x900c,d0                    /* what can end the keyboard: OK, MENU, touch */
 beq 1f
 cmp 0x900e,d0
 beq 1f
 cmp 0x9755,d0
 beq 1f
 cmp 0x9000,d0                    /* what Picture Mode closes on, the keyboard does not know: half-press, */
 beq 6f
 cmp 0x9030,d0                    /* mode dial, */
 beq 6f
 cmp 0x9734,d0                    /* power switch (the lever and a lens change send it too): 6: */
 beq 6f
 jmp pm_ev
6:
 movm [d2,d3,a2,a3],(sp)
 add -24,sp                       /* the frame of 1: */
 mov mdr,d2
 mov d2,(4,sp)
 mov d0,(8,sp)
 mov d1,(12,sp)
 mov a0,(16,sp)
 mov a1,(20,sp)
 clr d2
 movbu d2,(cn_okd)
 mov (PM_SCR),a2
 cmp 0,a2
 beq 8f
 mov (a2),a3
 cmp 0,a3
 beq 8f
 mov (a3),a3
 cmp KB_VT,a3
 bne 8f
 mov 18,d0                        /* back to Picture Mode's screen, as MENU does: the camera's own half-press / power-off */
 mov 111,d1                       /* handling then finds the screen it expects */
 call cn_swap,[d2,d3,a2,a3],20
 bra 8f
0:
 add -4,sp
 mov d0,(sp)
 movbu (cn_okd),d0
 cmp 0,d0
 mov (sp),d0
 add 4,sp
 bne 2f
 jmp pm_ev
2:
 cmp 0x900d,d0
 bne 3f
 clr d0
 movbu d0,(cn_okd)
3:
 clr d0
 rets
1:
 movm [d2,d3,a2,a3],(sp)
 add -24,sp                       /* (0) call slot, (4) MDR, (8) d0, (12) d1, (16) a0, (20) a1 */
 mov mdr,d2
 mov d2,(4,sp)
 mov d0,(8,sp)
 mov d1,(12,sp)
 mov a0,(16,sp)
 mov a1,(20,sp)
 cmp 0x900c,d0
 bne 2f
 clr d2
 movbu d2,(cn_okd)
2:
 mov (PM_SCR),a2
 cmp 0,a2
 beq 8f
 mov (a2),a3
 cmp 0,a3
 beq 8f
 mov (a3),a3
 cmp KB_VT,a3
 beq 4f
 cmp 0x9014,d0
 bne 8f
 clr d2                           /* Picture Mode: the camera's own handling first, then ours if cv_inf said so */
 movbu d2,(cn_want)
 mov pm_ev,a2
 calls (a2)
 mov d0,d3
 exthu d0
 cmp 0,d0
 bne 7f                           /* on to another screen */
 movbu (cn_want),d0
 cmp 0,d0
 beq 7f
 call cn_can,[d2,d3,a2,a3],20     /* COLOR 1..4 with no film on it */
 cmp 0,d0
 beq 7f
 movbu d0,(cn_k)
 mov 8,d0
 mov 0x284,d1
 call cn_swap,[d2,d3,a2,a3],20
 bra 7f
4:                                /* the keyboard: End and MENU go back to Picture Mode */
 cmp 0x9014,d0
 beq 8f
 mov a1,d1
 mov a2,a0
 call scr_ev,[d2,d3,a2,a3],64
 clr d3
 cmp 0,d0
 beq 7f
 mov (8,sp),d0
 cmp 0x900c,d0
 bne 5f
 mov 1,d0
 movbu d0,(cn_okd)
5:
 mov 18,d0
 mov 111,d1
 call cn_swap,[d2,d3,a2,a3],20
7:
 mov (4,sp),d2
 mov d2,mdr
 mov d3,d0
 add 24,sp
 movm (sp),[d2,d3,a2,a3]
 rets
8:
 mov (4,sp),d2
 mov d2,mdr
 mov (8,sp),d0
 mov (12,sp),d1
 mov (16,sp),a0
 mov (20,sp),a1
 add 24,sp
 movm (sp),[d2,d3,a2,a3]
 jmp pm_ev

/* Delete (0x9016) is not in Picture Mode's own list of events for pm_ev: slot 165 of its handler table (0x615d0b64) is a
 * handler of its own, 0x6125c7a7, and the keyboard never saw the key. build.py points that slot here. With the keyboard
 * up, Delete goes to it; its release (0x9017) is in no list of Picture Mode's, and without one the keyboard takes the key
 * for held and deletes on to the start, so the release follows the press at once: one letter per press, no repeat.
 * Without the keyboard the camera's handler runs as before. Entered as a handler (d0 event, d1, a0, a1 -> d0). */
cn_del:
 movm [d2,d3,a2,a3],(sp)
 add -24,sp                       /* (0) call slot, (4) MDR, (8) d0, (12) d1, (16) a0, (20) a1 */
 mov mdr,d2
 mov d2,(4,sp)
 mov d0,(8,sp)
 mov d1,(12,sp)
 mov a0,(16,sp)
 mov a1,(20,sp)
 mov (PM_SCR),a2
 cmp 0,a2
 beq 8f
 mov (a2),a3
 cmp 0,a3
 beq 8f
 mov (a3),a3
 cmp KB_VT,a3
 bne 8f
 mov a1,d1
 mov a2,a0
 call scr_ev,[d2,d3,a2,a3],64
 mov 0x9017,d0
 mov (20,sp),d1
 mov a2,a0
 call scr_ev,[d2,d3,a2,a3],64
 mov (4,sp),d2
 mov d2,mdr
 clr d0
 add 24,sp
 movm (sp),[d2,d3,a2,a3]
 rets
8:
 mov (4,sp),d2
 mov d2,mdr
 mov (8,sp),d0
 mov (12,sp),d1
 mov (16,sp),a0
 mov (20,sp),a1
 add 24,sp
 movm (sp),[d2,d3,a2,a3]
 jmp pm_del

cn_can:                           /* call cn_can,[d2,d3,a2,a3],20 -> d0 k + 1, 0 when COLOR k has no name to give */
 mov 1,d1
 call ch_id,[d2,d3,a2],20
 cmp 0,d0
 beq 9f
 mov d0,d2
 add -1,d2
 call fo_ks,[],12                 /* a film keeps its own name */
 cmp FL_FSLOT,d2
 beq 1f
 mov d2,d0
 inc d0
 bra 9f
1:
 clr d0
9:
 ret [d2,d3,a2,a3],20

cn_swap:                          /* call cn_swap,[d2,d3,a2,a3],20: Picture Mode's screen -> kind d0, item d1 */
 mov d0,d2
 mov d1,d3
 clr d0
 mov d0,(gr_cont)                 /* the holder goes with the screen (as gx_map) */
 mov (PM_SCR),a2
 mov d0,(PM_SCR)
 mov a2,a0
 call scr_end,[a2,a3],8
 mov a2,a0
 call scr_free,[],4
 mov d2,d0
 mov d3,d1
 call scr_new,[d2,d3,a2,a3],52
 mov a0,(PM_SCR)
 ret [d2,d3,a2,a3],20

/* The COLOR row's hint: "Name [INFO]" left of the camera's "Reset [OK Hold]". That scene (property 12, two bytes of the
 * screen at +4754: Reset's text on; the touch plate behind it, 1 as it is, 2 pressed) has two elements. The plate's
 * (record 0x6146e304) is made 190 px wider to the left and gets five pictures (build.py; firmware/mkicons.py
 * name_hints): the plate, the plate pressed, our hint, our hint with either plate.
 * cn_pu <- pu_hook (its frame: (4,sp) -> the row's item, a3 the screen; d0, d1, a0, a1 free) */
cn_pu:
 mov (4,sp),a0
 movhu (a0),d0
 cmp 111,d0
 bne 1f
 add -4,sp
 call cn_can,[d2,d3,a2,a3],20
 add 4,sp
 cmp 0,d0
 beq 1f
cn_hint:                          /* the hint shows (the tests count this) */
 mov 4755,a0
 add a3,a0
 movbu (a0),d0
 add 3,d0
 movbu d0,(a0)
1:
 mov (0x6037a360),d0              /* stock 0x611d04ec */
 jmp pu_back

cn_ic:                            /* <- cv_ic (picture id d0 -> a0 its slot): ours, else ar_ic */
 mov d0,d1
 exthu d1
 cmp IC_CN0,d1
 bcs 1f
 cmp IC_CN0 + 5,d1
 bcc 1f
 add -IC_CN0,d1
 asl2 d1
 mov cn_ie,a0
 add d1,a0
 retf [],0
1:
 jmp ar_ic
 .balign 4
cn_ie:
 .long cn_d0, cn_d1, cn_d2, cn_d3, cn_d4
cn_il:                            /* the element's pictures (build.py: the record's list and count) */
 .irp n, 0, 1, 2, 3, 4
 .long 0xffff, 7, 7, IC_CN0 + \n
 .endr
cn_ir:                            /* its place, x, y, w, h: the camera's two layouts */
 .short 413, 390, 370, 50, 513, 390, 370, 50
 .include "namepics.inc"

cn_color:
 .ascii "COLOR "
 .balign 4
cn_lp:
 .long cn_list, cn_list + 24, cn_list + 48, cn_list + 72
cn_list:
 .irp k, 0, 16, 32, 48
 .irp i, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
 .short CNB + \k + \i
 .endr
 .endr
cn_ids:                           /* build.py: the page's row list (u16), OK records (24 B), row records (36 B) */
 .space 2 * 10
cn_oks:
 .space 24 * 9
cn_rows:
 .space 36 * 9
cn_ram:
 .space CN_LEN
cn_u:
 .space 4 * 32
cn_lb:
 .space 5 * 64
cn_ok:
 .byte 0
cn_pend:
 .byte 0
cn_k:                             /* k + 1 from a COLOR row's OK to the keyboard's opening */
 .byte 0
cn_ed:                            /* the open keyboard edits COLOR cn_ed (1..4), 0 = as stock */
 .byte 0
cn_want:                          /* INFO on Picture Mode's COLOR row (cv_inf) */
 .byte 0
cn_okd:                           /* OK is down from the keyboard's End */
 .byte 0
cn_lk:                            /* the same, during its opening's load only */
 .byte 0
 .balign 4

.section .hook_cno,"ax"
 call cn_open,[d2,d3,a2,a3],20    /* stock 0x611f9f3a: call 0x611ae9e2,[d2,d3,a2,a3],68 */
.section .hook_cnl,"ax"
 jmp cn_ll                        /* stock 0x611aee2b: mov 0x61526f14,a3 */
 .byte 0xcb
.section .hook_cns,"ax"
 jmp cn_sl                        /* stock 0x611af1fb: mov 0x61526f14,a1 */
 .byte 0xcb
.section .hook_cnr,"ax"
 jmp cn_rd                        /* stock 0x612040b9: cmp 5401,d0; beq 0x612040dd; bra 0x612040e2 */
 .byte 0xcb, 0xcb, 0xcb
.section .ext16,"ax"                /* section 4's gap (GX5): .ext15 has no room */
