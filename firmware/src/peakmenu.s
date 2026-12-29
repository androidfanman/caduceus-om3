/* Peaking from the camera's menu: two rows added to the camera's own MF Assist page (AF tab, 7. MF, MF Assist), after
 * Magnify, Peaking and Focus Indicator. research/NOTES.md "Peaking in the menu".
 *   "Peaking at half-press"  Off / Keep on / Half-press only
 *       Off: the camera as stock. Keep on: peaking switched on with a button stays on while the shutter is
 *       half-pressed (off during the exposure, back after the shot; peakhp.s pk_r1). Half-press only: button peaking
 *       is drawn only while the shutter is half-pressed (peakhp.s pk_r1b / pk_r2 / pk_r3).
 *   "Peaking stays on"       Off / On
 *       On: button peaking that was on comes back by itself after the menu, the panel, a mode or lens change; with a
 *       lens without contacts it comes on at the first half-press after power-on (peakhooks.s pa_*).
 * While the first row is not Off and the button's peaking is on, "PEAK" shows in the shooting screen's top row, in the
 * [HDMI] indicator's place (peakhooks.s pk_si / pk_pic). The camera's own MF Assist > Peaking (setting 566, the focus
 * ring's peaking) is not changed. All of it is in the firmware (.ext16, section 4's gap, loaded since v0.41-beta7:
 * gridlines.place_s4 raises the loader's end word; the GX5 camera probe, 2026-11-27, proved it to 0x60ad8000): no
 * card file.
 *
 * OK on one of our rows steps it to its next value in place (pk_ok0 / pk_ok1 in the page's OK table, pk_okt): no
 * choice screen of its own; the page redraws the value (om-emu). The hooks go in only at a shutter event (the start-up
 * rule), and only once a row is not Off: a camera with both rows Off stays as stock. Each hooked routine reads the rows
 * at the time it runs, so a change in the menu counts from the next half-press (pk_on / pk_mode / pk_aon, peakhp.s,
 * through the uncached view).
 *
 * The rows' values: our setting ids PKB, PKB + 1 (peakmenu.inc), answered here for the camera's menu (GetValue,
 * SetValue, the count, value by index, selectable, default: the facade words, build.py WORDS), kept in the unused tail
 * of the camera's settings store M at + 0x3FF00 (16 B 'OMPM', after 'OM3S' which ends at + 0x3FE78):
 * +0 magic, +4 u16 1, +6 u16 16, +8 CRC-32 of +12..+15, +12 row 1, +13 row 2, +14 0, +15 0. No record or a bad one:
 * both Off. A change writes the record into M (both views, under LOCK, only while the camera is not saving M; else
 * pk_pend and again at the next shutter event or change) and sets M's changed byte: the camera saves M itself at the
 * return to shooting and at power-off. We never write flash. */
 .set PK_C, 0x62960600            /* M image 0x62920700 + 0x3FF00 */
 .set PK_U, 0xa2960600
 .set PK_MGC, 0x4d504d4f          /* "OMPM" */
 .set PK_RLEN, 16
 .set PK_UCV, 0x40000000

 .section .ext16,"ax"
 .balign 4
pk_rec:                           /* the record (pk_ld / pk_wr); +12 row 1, +13 row 2 */
 .space PK_RLEN
pk_ok:                            /* 1 once the record was read this power-on */
 .byte 0
pk_pend:                          /* 1: a write waits (the camera was saving M) */
 .byte 0
pk_hk:                            /* the hooks: 0 not tried, 1 in, 2 a site's stock bytes differ (nothing written) */
 .byte 0
pk_pc:                            /* our PEAK picture: 0 not in, 1 in the [HDMI] picture's descriptor, 2 not the stock
                                   * descriptor (left alone) */
 .byte 0
 .balign 4
pk_old:                           /* the [HDMI] descriptor's size and payload while ours is in */
 .long 0, 0
pk_max:                           /* each row's highest value */
 .byte 2, 1
 .balign 4

 .include "peakhooks.s"           /* the hooks and the routines they reach */

/* pk_ld: `call pk_ld,[d2,d3,a2,a3],20`: the record from M into pk_rec, once a power-on (no record or a bad one: both
 * rows Off), then the values published for the other tasks. Reads only. */
pk_ld:
 movbu (pk_ok),d0
 cmp 0,d0
 bne 9f
 mov 1,d0
 movbu d0,(pk_ok)
 mov PK_C,a3
 mov (a3),d0
 cmp PK_MGC,d0
 bne 8f
 mov (4,a3),d0
 cmp 0x00100001,d0                /* u16 1 | u16 16 */
 bne 8f
 mov -1,d0
 mov a3,a0
 add 12,a0
 mov 4,d1
 call sd_crc,[d2,d3],12
 not d0
 mov (8,a3),d1
 cmp d1,d0
 bne 8f
 movbu (12,a3),d0
 cmp 3,d0
 bcc 8f
 movbu (13,a3),d1
 cmp 2,d1
 bcc 8f
 mov (12,a3),d0
 mov d0,(pk_rec + 12)
 bra 7f
8:
 clr d0
 mov d0,(pk_rec + 12)
7:
 call pk_pub,[],0
9:
 ret [d2,d3,a2,a3],20

/* pk_pub: `call pk_pub,[],0`: the rows -> pk_on (row 1 not Off), pk_mode (row 1 Half-press only), pk_aon (row 2
 * On), written only through the uncached view (peakhp.s reads them there, in the sequence's and the GUI's tasks).
 * Uses d0, d1. */
pk_pub:
 movbu (pk_rec + 12),d0
 clr d1
 cmp 2,d0
 bne 1f
 mov 1,d1
1:
 mov d1,(pk_mode + PK_UCV)
 clr d1
 cmp 0,d0
 beq 2f
 mov 1,d1
2:
 movbu d1,(pk_on + PK_UCV)
 movbu (pk_rec + 13),d0
 movbu d0,(pk_aon + PK_UCV)
 ret [],0

/* pk_wr: `call pk_wr,[d2,d3,a2,a3],20`: pk_rec sealed and into M (both views) when the camera is not saving M;
 * else pk_pend. Local (4) LOCK's token. */
pk_wr:
 mov PK_MGC,d0
 mov d0,(pk_rec)
 mov 0x00100001,d0
 mov d0,(pk_rec + 4)
 mov -1,d0
 mov pk_rec + 12,a0
 mov 4,d1
 call sd_crc,[d2,d3],12
 not d0
 mov d0,(pk_rec + 8)
 clr d0
 call LOCK,[d2],8
 mov d0,(4,sp)
 mov 1,d0
 movbu (UB_BUSY),d1
 cmp 0,d1
 bne 8f                           /* the camera is saving M: again at the next shutter event or change */
 mov PK_C,a0
 mov pk_rec,a1
 mov PK_RLEN,d1
 call ub_cpy,[],0
 mov PK_U,a0
 mov pk_rec,a1
 mov PK_RLEN,d1
 call ub_cpy,[],0
 mov 1,d0
 movbu d0,(UB_DIRTY)              /* M changed: the camera saves it at the next return to shooting or power-off */
 clr d0
8:
 movbu d0,(pk_pend)
 mov (4,sp),d0
 call UNLOCK,[d2],8
 ret [d2,d3,a2,a3],20

/* pk_get <- sl_get (CALLS: d0 one of our ids, a0 facade, a1 out != 0, MDR the return) -> (a1) the row's value, d0 0 */
pk_get:
 add -16,sp                       /* (0) call slot, (4) a1, (8) MDR, (12) d0 */
 mov a1,(4,sp)
 mov d0,(12,sp)
 mov mdr,d0
 mov d0,(8,sp)
 call pk_ld,[d2,d3,a2,a3],20
 mov (12,sp),d0
 add -PKB,d0
 mov pk_rec + 12,a0
 add d0,a0
 movbu (a0),d0
 mov (4,sp),a1
 mov d0,(a1)
 mov (8,sp),d0
 mov d0,mdr
 add 16,sp
 clr d0
 rets

/* pk_sv <- si_sv (the facade's SetValue, CALLS: d0 one of our ids, d1 mode, a1 the value, a0 the facade) -> d0 0.
 * Mode 0 sets a1; any other mode (a tick row's OK sends 3: none of ours is one) steps to the next value. */
pk_sv:
 add -16,sp                       /* (0) call slot, (4) MDR, (8) d0 */
 mov d0,(8,sp)
 mov mdr,d0
 mov d0,(4,sp)
 mov a1,d0
 cmp 0,d1
 beq 1f
 mov -1,d0                        /* step */
1:
 mov d0,d1
 mov (8,sp),d0
 call pk_put,[d2,d3,a2,a3],20
 mov (4,sp),d0
 mov d0,mdr
 add 16,sp
 clr d0
 rets

/* pk_ok0 / pk_ok1: the MF Assist page's OK table (pk_okt) calls them for our rows (CALLS, a0 the page): OK steps
 * the row to its next value (after the highest, Off) in place, no choice screen; d0 0 (as a row with nothing to open) */
pk_ok0:
 add -16,sp                       /* (0) call slot, (4) MDR */
 mov PKB,d0
 bra 1f
pk_ok1:
 add -16,sp
 mov PKB + 1,d0
1:
 mov mdr,d1
 mov d1,(4,sp)
 mov -1,d1
 call pk_put,[d2,d3,a2,a3],20
 mov (4,sp),d0
 mov d0,mdr
 add 16,sp
 clr d0
 rets

/* pk_put: `call pk_put,[d2,d3,a2,a3],20`: d0 one of our ids, d1 its value (-1: the next one): into pk_rec, then the
 * record into M when it changed, and the values published */
pk_put:
 mov d1,d3
 mov d0,d2
 call pk_ld,[d2,d3,a2,a3],20
 mov d2,d0
 add -PKB,d0
 mov pk_rec + 12,a2
 add d0,a2
 mov pk_max,a0
 add d0,a0
 movbu (a0),d1                    /* the row's highest value */
 movbu (a2),d0                    /* the value now */
 cmp -1,d3
 bne 1f
 mov d0,d3                        /* step: the next, after the highest the first */
 inc d3
 cmp d1,d3
 bls 1f
 clr d3
1:
 cmp d1,d3
 bhi 9f                           /* not one of the row's values: nothing */
 cmp d3,d0
 beq 8f
 movbu d3,(a2)
 call pk_pub,[],0
 call pk_wr,[d2,d3,a2,a3],20
 bra 9f
8:
 movbu (pk_pend),d0               /* unchanged, but a write may still wait */
 cmp 0,d0
 beq 9f
 call pk_wr,[d2,d3,a2,a3],20
9:
 ret [d2,d3,a2,a3],20

/* pk_cnt <- sl_cnt (d0 id -> d0 the number of values), pk_vbi <- sl_vbi (d1 index, a1 out or 0 -> d0 the value or
 * -1), pk_sel <- sl_sel (d1 value -> d0 1 when it is one of the row's), pk_def <- si_dfl (a1 out -> (a1) 0 Off, d0 0).
 * CALLS, entered with no frame of their own: no call from them; use d0, d1 only. */
 .macro PKNV                      /* d0 one of our ids -> d0 its number of values (3 / 2) */
 cmp PKB,d0
 beq 71f
 mov 2,d0
 bra 72f
71:
 mov 3,d0
72:
 .endm
pk_cnt:
 PKNV
 rets
pk_vbi:
 PKNV
 cmp d0,d1
 bcs 1f
 mov -1,d0
 bra 2f
1:
 mov d1,d0
2:
 cmp 0,a1
 beq 3f
 mov d0,(a1)
3:
 rets
pk_sel:
 PKNV
 cmp d0,d1
 bcs 1f
 clr d0
 rets
1:
 mov 1,d0
 rets
pk_def:
 cmp 0,a1
 beq 1f
 clr d0
 mov d0,(a1)
 rets
1:
 mov -268435434,d0                /* as the stock GetValue answers without an out pointer */
 rets

/* The camera's settings facade (its words at 0x60e57478.. , firmware/build.py WORDS) sends GetValue, SetValue, the
 * count, value by index, selectable and default to these first (build.py WORDS): our two ids
 * here, anything else on to the routine the word had (cv_get, si_sv, sl_cnt, sl_vbi, sl_sel, si_dfl), unchanged.
 * (Screen info's .ext12, where those checks would sit, is full.) */
pk_wget:
 cmp 0,a1
 beq 1f                           /* no out pointer: as before */
 PKCHK pk_get
1:
 jmp cv_get
pk_wsv:
 PKCHK pk_sv
 jmp ls_sv                        /* Lowest S/S on a dial (minss.s), then si_sv as before */
pk_wcnt:
 PKCHK pk_cnt
 jmp pm_wcnt                      /* #281: Picture Mode left out of the movie buttons' lists in 10-bit (pmbtn.s), then sl_cnt */
pk_wvbi:
 PKCHK pk_vbi
 jmp pm_wvbi                      /* #281: as pk_wcnt's, then sl_vbi */
pk_wsel:
 PKCHK pk_sel
 jmp sl_sel
pk_wdfl:
 PKCHK pk_def
 jmp si_dfl

/* pk_str <- st_stk's jmp (editor.s: the string getter's chain, its frame,
 * ret [d2],8; d0 the id): our four strings, else on to fwver.s fv_chk as before */
pk_str:
 cmp ST_PK0,d0
 bcs 1f
 cmp ST_PK0 + 4,d0
 bcc 1f
 add -ST_PK0,d0
 asl2 d0
 mov pk_strs,a0
 add d0,a0
 mov (a0),a0
 ret [d2],8
1:
 jmp fv_chk

/* pk_hp: `call pk_hp,[d2,d3,a2,a3],24` from isocard.s pi_fchp (every shutter event, HLS_EVENT task; nothing of ours runs
 * before the first one). The rows read (once), a held-back write, the values published again; then, once a row is not
 * Off, the hooks (pk_tab, pa_tab; once a power-on); then the PEAK picture as row 1 asks, and "stays on"'s go. */
pk_hp:
 call hl_ok,[a2],16               /* every section in, this task (a card is not needed) */
 cmp HL_FAIL,d0
 beq 9f
 call pk_ld,[d2,d3,a2,a3],20
 movbu (pk_pend),d0
 cmp 0,d0
 beq 1f
 call pk_wr,[d2,d3,a2,a3],20
1:
 call pk_pub,[],0
 movbu (pk_hk),d0
 cmp 0,d0
 bne 2f
 movhu (pk_rec + 12),d0           /* both rows */
 cmp 0,d0
 beq 9f                           /* both Off: nothing of ours in the camera */
 call pk_hooks,[d2,d3,a2,a3],24
 movbu (pk_hk),d0
 cmp 1,d0
 bne 9f
 mov pa_tab,a0
 mov 2,d0
 call pk_apply,[d2,d3,a2,a3],36
 mov pa_v,a0
 movbu d0,(PA_HK,a0)
 mov 1,d0
 movbu d0,(PA_BOOT,a0)            /* the first check looks at the lens (pa_chk) */
2:
 movbu (pk_hk),d0
 cmp 1,d0
 bne 9f
 call pk_pic,[d2,d3,a2,a3],24
 call pa_ev,[d2,d3,a2,a3],24
9:
 ret [d2,d3,a2,a3],24

 .balign 4
pk_strs:
 .long pk_t0, pk_t1, pk_t2, pk_t3
 .balign 2
pk_t0:                            /* "Peaking at half-press" (UTF-16) */
 .short 80, 101, 97, 107, 105, 110, 103, 32, 97, 116, 32, 104, 97, 108, 102, 45, 112, 114, 101, 115, 115, 0
pk_t1:                            /* "Peaking stays on" */
 .short 80, 101, 97, 107, 105, 110, 103, 32, 115, 116, 97, 121, 115, 32, 111, 110, 0
pk_t2:                            /* "Keep on" */
 .short 75, 101, 101, 112, 32, 111, 110, 0
pk_t3:                            /* "Half-press only" ("Only at half-press" is too wide for the value column) */
 .short 72, 97, 108, 102, 45, 112, 114, 101, 115, 115, 32, 111, 110, 108, 121, 0
 .balign 4
pk_items:                         /* build.py peak_menu_rows: the MF Assist page's item records (36 B: the stock three,
                                   * then our two) */
 .space 36 * 5
pk_ch3:                           /* ... row 1's three choices (12 B each: Off, Keep on, Half-press only) */
 .space 12 * 3
pk_ord:                           /* ... the page's row list (u16 setting ids: the stock three, then ours) */
 .space 2 * 5
 .balign 4
pk_okt:                           /* ... the page's OK table (24 B: the stock three, then ours calling pk_ok0 /
                                   * pk_ok1) */
 .space 24 * 5

