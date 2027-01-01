/* The films loaded from camera memory at the GUI's first state change.
 * Entry points: el_go (from gx_map), st_claim (which task loads). */

/* ---- Early load: the films from the camera's memory at the GUI's first state change, which comes
 * after the camera's start-up writes and before the shooting screen asks for its label. The card is
 * not read (el_nc). Hooks that react to the camera's own writes wait for the first shutter event (el_hold): dm_ok
 * and gx_map's first look. No valid block in memory: the first half-press loads as before. */
.section .ext12,"ax"
el_go:                            /* `call el_go,[d2,d3,a2,a3],36` from gx_map (GUI task), STATE 0 */
 mov (SECBITS),d0
 and 0x3ff,d0
 cmp 0x3ff,d0
 bne 9f                           /* not all 10 sections copied: the next state change tries again */
 call ub_chk,[d2,d3,a2,a3],20
 cmp 0,d0
 beq 9f
 call el_ok,[d2,d3,a2,a3],20
 cmp 0,d0
 beq 9f
 movbu d0,(el_pm)
 mov 1,d0
 movbu d0,(el_hold)
 call st_claim,[d2,d3],12
 cmp 0,d0
 bne 1f
 movbu d0,(el_hold)               /* the half-press load (HLS task) has it */
 bra 9f
1:
 movbu d0,(el_nc)
 call sd_load,[d2,d3,a2,a3],36
 clr d0
 movbu d0,(el_nc)
 mov 1,d0
 movbu d0,(el_cd)
 mov el_tid,a0                    /* the GUI task: dm_rec's only writer until the first shutter event */
 call get_tid,[a2],4
 call dm_know,[d2],8              /* dm_rec keeps a film picked before the first half-press, which dm_turn
                                     would otherwise replace with the dial's old choice */
 movbu (el_pm),d0
 cmp 2,d0
 bne 9f
 PVAL 9f
 call el_pre,[d2,d3,a2,a3],24
9:
 ret [d2,d3,a2,a3],36

/* el_ok: `call el_ok,[d2,d3,a2,a3],20` from el_go -> d0 = 0 no early load, 1 the films block as it is, 2 then el_pre.
 * The first look (rc_go) may change only what el_pre can do first in RAM: photo in a trusted set. Elsewhere the block
 * must already show what the first look keeps: the same group, or a group with no films of its own. Reads only. */
el_ok:
 call cm_ld,[d2,d3,a2,a3],20
 call ss_ld,[d2,d3,a2,a3],20
 call cm_gnow,[],0
 mov d0,d2
 movbu d0,(el_g)
 mov (rc_in),a0                   /* ss_photo reads "not photo" until the manager handle is seen */
 cmp 0,a0
 beq 1f
 call ss_photo,[],0
 bra 2f
1:
 movbu (UI_PSW),d1
 clr d0
 cmp 2,d1
 bne 2f
 mov 1,d0
2:
 cmp 0,d0
 beq 3f
 mov d2,d0
 call ss_trust,[],0
 cmp 0,d0
 beq 3f
 mov 2,d0
 ret [d2,d3,a2,a3],20
3:
 movbu (cm_ram + CM_LAST),d1
 cmp d2,d1
 beq 4f
 mov d2,d0
 call cm_src,[d2,d3,a2],16
 cmp 0,a3
 beq 4f
 clr d0
 ret [d2,d3,a2,a3],20
4:
 mov 1,d0
 ret [d2,d3,a2,a3],20

/* el_pre: `call el_pre,[d2,d3,a2,a3],24` from el_go after sd_load, a2 = P: the RAM half of the first look's entry
 * into the trusted set el_g (ss_ed, ss_get, the film on's Extras), with no settings-manager call and no block write. The
 * camera already recalled the set's own settings and picture mode. ss_cur = el_g when the set is kept, so the first look
 * finds it in place and keeps an edit made before it. A set with a film of an earlier release on a COLOR waits for the
 * first look (ss_mig). Local (4) the set. */
el_pre:
 movbu (el_g),d0
 mov d0,(4,sp)
 clr d0                           /* rc_go's lock and busy flag */
 call LOCK,[d2],8
 mov d0,d3
 movbu (rc_busy),d0
 cmp 0,d0
 beq 1f
 mov d3,d0
 call UNLOCK,[d2],8
 ret [d2,d3,a2,a3],24
1:
 mov 1,d0
 movbu d0,(rc_busy)
 mov d3,d0
 call UNLOCK,[d2],8
 mov (LPTR,a2),d0
 cmp 0,d0
 beq 8f
 mov (TORG,a2),d0
 cmp 0,d0
 beq 8f
 mov (4,sp),d0
 mov 1,d1
 asl d0,d1
 movbu (ss_ram + 12),d0
 and d1,d0
 beq 8f                           /* not kept */
 mov (4,sp),d0
 call ss_base,[],0
 mov (a0),d0
 cmp 0,d0
 bne 8f                           /* an earlier release's */
 mov (4,sp),d0
 call ss_ed,[d2,d3,a2,a3],20
 mov (4,sp),d0
 call ss_get,[d2,d3,a2,a3],24
 mov (4,sp),d0
 movbu d0,(ss_cur)
 call fo_film,[],4
 cmp 0,d0
 blt 8f
 call fo_sync,[d2,d3,a2,a3],20
8:
 clr d0
 movbu d0,(rc_busy)
 ret [d2,d3,a2,a3],24
/* el_card: `call el_card,[d2,d3,a2,a3],36` from lg_pr: after the early load, the card at the first half-press with a
 * card: LOOKS.BIN when its films are new to the camera. It is built aside and then published, so no reader sees half
 * of it. The old films buffer is never freed: a heap record of the camera's points at it. Locals (4)
 * buffer, (8) P. */
el_card:
 movbu (el_cd),d0
 cmp 0,d0
 beq 9f
 PVAL 9f
 call hl_ok,[a2],16
 cmp 0,d0
 bne 9f                           /* no card yet: the next half-press tries again */
 clr d0
 movbu d0,(el_cd)
 mov a2,(8,sp)
 mov UB_PFL + FL_SB,d0
 call malloc,[],4
 cmp 0,a0
 beq 9f
 mov a0,(4,sp)
 clr d0
 movbu d0,(ub_cv)
 mov (4,sp),a0
 call ub_rd,[d2,d3,a2,a3],28
 movbu (ub_cv),d0
 cmp 1,d0
 bne 8f
 mov (4,sp),a0
 call ub_kn,[d2,d3],12
 cmp 0,d0
 bne 8f
 mov 1,d0
 movbu d0,(ub_src)
 mov (8,sp),a2
 mov (4,sp),a1
 call nf_take,[d2,d3,a2,a3],20    /* #86: one store of LPTR, and the COLORs on changed films made again (newfilms.s) */
 call ub_put,[d2,d3,a2,a3],20
 bra 9f
8:
 mov (4,sp),a0
 call free,[],4
9:
 ret [d2,d3,a2,a3],36

/* hl_ok: `call hl_ok,[a2],16` -> d0 0 when all 10 sections are copied, this is the HLS_EVENT task and a medium is
 * mounted; 2 with no medium; else 1. Local (4) tid. */
hl_ok:
 mov (SECBITS),d0
 and 0x3ff,d0
 cmp 0x3ff,d0
 bne 8f
 mov sp,a0
 add 4,a0
 call get_tid,[a2],4
 cmp 0,d0
 bne 8f
 movhu (HLS_TID),d1
 cmp 0,d1
 beq 8f
 btst 0x8000,d1
 bne 8f
 movhu (4,sp),d0
 cmp d1,d0
 bne 8f
 mov 61440,d1
 mov (MS_A),d0
 cmp d1,d0
 beq 1f
 mov (MS_B),d0
 cmp d1,d0
 beq 1f
 mov (MS_C),d0
 cmp d1,d0
 beq 1f
 mov HL_NOMED,d0
 ret [a2],16
1:
 clr d0
 ret [a2],16
8:
 mov HL_FAIL,d0
 ret [a2],16
/* st_claim: `call st_claim,[d2,d3],12` -> d0 1 when STATE was 0 and is now 0xffff (this task loads), else 0. Under
 * LOCK: el_go (GUI task) and pr_go (HLS task) may test it at once. */
st_claim:
 clr d0
 call LOCK,[d2],8
 mov d0,d3
 movhu (STATE),d0
 cmp 0,d0
 bne 1f
 mov 0xffff,d0
 movhu d0,(STATE)
 mov d3,d0
 call UNLOCK,[d2],8
 mov 1,d0
 ret [d2,d3],12
1:
 mov d3,d0
 call UNLOCK,[d2],8
 clr d0
 ret [d2,d3],12
el_cd:                            /* 1: the card pass is due (el_card) */
 .byte 0
el_nc:
 .byte 0
el_hold:
 .byte 0
el_pm:                            /* el_ok's answer */
 .byte 0
el_g:                             /* the group at the early load */
 .byte 0
el_pick:                          /* 1: a menu pick before the first look (dm_rec) */
 .byte 0
el_pk:                            /* 1: a picture-mode change not yet kept for the group (sx_set -> gx_map) */
 .byte 0
 .balign 2
el_tid:                           /* the GUI task's id, noted by el_go */
 .hword 0xffff
