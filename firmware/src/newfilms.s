/* ================================================================== A new film set in every mode (#86, 2026-11-19)
 * The camera holds one list of 20 films (P+LPTR), the changes to them per set ('OM3S': an EDITS image each, modefilms.s).
 * A new LOOKS.BIN (el_card after the early load, ub_pfl at a half-press load) swaps the list. A film it changed comes in
 * as built in every mode, custom modes included. A film it did not change keeps its changes (INSTALL.md promises it).
 * - At the swap (nf_take / nf_blk): nf_chg = the films whose 64-byte record differs from the old set's (names do not
 *   count: a renamed film keeps its rows); the kept sets marked and written to M at once (nf_now: a power-off before
 *   the next photo look keeps them), then nf_pend.
 * - rc_go (nf_pre, nf_off; GUI task or task 165, under rc_busy): the film in slot 4, when changed, loads as built.
 * - nf_cur: a film's saved changes count only when made from this build of it, so a changed film loses its old '*'.
 * - A COLOR that still holds a film of an earlier release: nf_mark puts NF_MK on it, so ss_mig does not keep the old
 *   film's values in the new one.
 * Nothing here runs at start-up: the swap is at a half-press, rc_go at a dial change or a GUI event after the first
 * shutter event. */
.section .ext13,"ax"
 .set NF_MK, 0x40                 /* a set's looks byte: this look's film changed since the set kept it */

/* nf_cmp: `call nf_cmp,[d2,d3,a2,a3],20`, a0 = the films the camera had (a LOOKS image; 0 = none: all count as
 * changed), a1 = the new films (a LOOKS image) -> nf_chg (bit j: film j's record differs), nf_nf (how many), nf_nt + 1.
 * Records only (32 + 64 j, 64 bytes): the header's selection and the names do not count. */
nf_cmp:
 mov 0xfffff,d0
 cmp 0,a0
 beq 7f
 clr d0
 mov d0,(nf_chg)
 mov a0,a2
 add 32,a2
 mov a1,a3
 add 32,a3
 clr d3                           /* j */
1:
 mov 64,d2
2:
 movbu (a2),d0
 movbu (a3),d1
 cmp d0,d1
 bne 3f
 inc a2
 inc a3
 add -1,d2
 bne 2b
 bra 4f
3:
 add d2,a2                        /* the rest of record j */
 add d2,a3
 mov 1,d0
 asl d3,d0
 mov (nf_chg),d1
 or d0,d1
 mov d1,(nf_chg)
4:
 inc d3
 cmp 20,d3
 bcs 1b
 mov (nf_chg),d0
7:
 mov d0,(nf_chg)
 clr d1                           /* how many */
5:
 cmp 0,d0
 beq 6f
 mov d0,d2
 and 1,d2
 add d2,d1
 lsr 1,d0
 bra 5b
6:
 mov d1,(nf_nf)
 mov (nf_nt),d0
 inc d0
 mov d0,(nf_nt)
 ret [d2,d3,a2,a3],20

/* nf_take: el_card's `call nf_take,[d2,d3,a2,a3],20` in place of its LPTR store, a2 = P, a1 = the new films (checked,
 * never had): compare with the films in use, publish the new ones (one store, as before), then nf_pend and rc_pend:
 * rc_go at the next GUI event makes the COLORs on changed films from the new ones. */
nf_take:
 mov a1,d2
 mov (LPTR,a2),a0
 call nf_cmp,[d2,d3,a2,a3],20
 movbu (LIDX + FL_FSLOT,a2),d0    /* before the films: slot 4's film, if changed, is not kept into the new one */
 call nf_off,[],0
 movbu d0,(LIDX + FL_FSLOT,a2)
 mov d2,(LPTR,a2)                 /* one store: a reader has the old films or the new */
 call nf_now,[d2,d3,a2,a3],20
 mov 1,d0
 movbu d0,(nf_pend)               /* after the store: rc_go makes the COLORs from the new films */
 movbu d0,(rc_pend)
 ret [d2,d3,a2,a3],20

/* nf_blk: ub_pfl's `call nf_blk,[d2,d3,a2,a3],20` (a half-press load taking films the camera never had, valid block),
 * a1 = the new films: compare with the block's (the films the camera had); the first look (rc_go) does the rest. */
nf_blk:
 mov a1,a3
 mov UB_C + UB_LK,a0
 call nf_cmp,[d2,d3,a2,a3],20
 movbu (UB_C + UB_LK + 16 + FL_FSLOT),d0 /* the film in slot 4: kept when the new set did not change it */
 call nf_off,[],0
 movbu d0,(16 + FL_FSLOT,a3)
 call nf_now,[d2,d3,a2,a3],20
 mov 1,d0
 movbu d0,(nf_pend)
 ret [d2,d3,a2,a3],20

/* nf_now: `call nf_now,[d2,d3,a2,a3],20` from nf_take / nf_blk (HLS task): the kept sets marked and written to M now,
 * when rc_go is not running, so a power-off before the next photo look (video, S&Q) keeps the marks. rc_go running:
 * nf_pend has it do the marking. */
nf_now:
 clr d0                           /* rc_go's lock and busy flag */
 call LOCK,[d2],8
 mov d0,d3
 movbu (rc_busy),d0
 cmp 0,d0
 beq 1f
 mov d3,d0
 call UNLOCK,[d2],8
 ret [d2,d3,a2,a3],20
1:
 mov 1,d0
 movbu d0,(rc_busy)
 mov d3,d0
 call UNLOCK,[d2],8
 call ss_ld,[d2,d3,a2,a3],20
 call nf_mark,[d2,d3,a2,a3],24
 call nf_wr,[d2,d3,a2,a3],20
 clr d0
 movbu d0,(rc_busy)
 ret [d2,d3,a2,a3],20

/* nf_wr: `call nf_wr,[d2,d3,a2,a3],20`: when ss_dirty, ss_ram -> M (both aliases), as ss_wr writes it but without
 * the curves record: in ub_pfl the curves are not loaded yet (cv_load comes after), and ss_wr would write them empty.
 * Held back while the camera saves M: ss_dirty stays, and the next ss_wr (rc_go, a half-press) writes it. */
nf_wr:
 movbu (ss_dirty),d0
 cmp 0,d0
 beq 9f
 mov SS_MAGIC,d0
 mov d0,(ss_ram)
 mov SS_VER,d0
 movhu d0,(ss_ram + 4)
 mov SS_LEN,d0
 movhu d0,(ss_ram + 6)
 mov -1,d0
 mov ss_ram + 12,a0
 mov SS_LEN - 12,d1
 call sd_crc,[d2,d3],12
 not d0
 mov d0,(ss_ram + 8)
 clr d0
 call LOCK,[d2],8
 mov d0,d3
 movbu (UB_BUSY),d0
 cmp 0,d0
 bne 8f
 mov SS_C,a0
 mov ss_ram,a1
 mov SS_LEN,d1
 call ub_cpy,[],0
 mov SS_U,a0
 mov ss_ram,a1
 mov SS_LEN,d1
 call ub_cpy,[],0
 mov 1,d0
 movbu d0,(UB_DIRTY)              /* M changed: the camera saves it at the next return to shooting or power-off */
 clr d0
 movbu d0,(ss_dirty)
 mov (ss_nw),d0
 inc d0
 mov d0,(ss_nw)
8:
 mov d3,d0
 call UNLOCK,[d2],8
9:
 ret [d2,d3,a2,a3],20

/* nf_film: `call nf_film,[],0`, d2 = k, d3 = look 1..5 -> d0 = 1 when film 5k + look - 1 is in nf_chg, else 0.
 * Uses d0, d1. */
nf_film:
 mov d2,d0
 asl2 d0
 add d2,d0
 add d3,d0
 add -1,d0
 mov 1,d1
 asl d0,d1
 mov (nf_chg),d0
 and d1,d0
 beq 1f
 mov 1,d0
1:
 ret [],0

/* nf_mark: `call nf_mark,[d2,d3,a2,a3],24`: each kept set's look on a film in nf_chg gets NF_MK (ss_dirty: written
 * with the sets). Local (4) the set. */
nf_mark:
 clr d0
 mov d0,(4,sp)
1:
 mov (4,sp),d0
 mov 1,d1
 asl d0,d1
 movbu (ss_ram + 12),d0
 and d1,d0
 beq 5f                           /* not kept */
 mov (4,sp),d0
 call ss_base,[],0
 mov a0,a2
 clr d2
2:
 movbu (d2,a2),d3
 extb d3
 cmp 1,d3
 blt 4f                           /* own settings, or marked already (NF_MK makes it > 5) */
 cmp 5,d3
 bgt 4f
 call nf_film,[],0
 cmp 0,d0
 beq 4f
 or NF_MK,d3
 movbu d3,(d2,a2)
 mov 1,d0
 movbu d0,(ss_dirty)
 mov (nf_nm),d0
 inc d0
 mov d0,(nf_nm)
4:
 inc d2
 cmp 4,d2
 bcs 2b
5:
 mov (4,sp),d0
 inc d0
 mov d0,(4,sp)
 cmp 6,d0
 bcs 1b
 ret [d2,d3,a2,a3],24

/* nf_pre: `call nf_pre,[d2,d3,a2,a3],24` from rc_go, a2 = P (photo, films in): after a new set, the kept sets marked
 * (nf_mark), and a COLOR that still holds a film of an earlier release (P+LIDX+k) which the new set changed marked the
 * same way, so that film's old values are not kept in the new one (ss_mig). */
nf_pre:
 movbu (nf_pend),d0
 cmp 0,d0
 beq 9f
 clr d0
 movbu d0,(nf_pend)
 call nf_mark,[d2,d3,a2,a3],24
 clr d2
1:
 mov a2,a3
 add d2,a3
 movbu (LIDX,a3),d3
 mov d3,d0
 add -1,d0
 cmp 5,d0
 bcc 2f
 call nf_film,[],0
 cmp 0,d0
 beq 2f
 or NF_MK,d3
 movbu d3,(LIDX,a3)
2:
 inc d2
 cmp 4,d2
 bcs 1b
9:
 ret [d2,d3,a2,a3],24

/* nf_off: `call nf_off,[],0`, d0 = film j + 1 in slot 4, or 0 -> d0 = 0 when the new set changed it: slot 4 then takes the
 * film as built (rc_go, nf_re). Else d0 kept. Clobbers d1, a0. */
nf_off:
 mov d0,a0
 add -1,d0
 cmp NF,d0
 bcc 8f
 mov 1,d1
 asl d0,d1
 mov (nf_chg),d0
 and d1,d0
 beq 7f
 mov (nf_nr),d0
 inc d0
 mov d0,(nf_nr)
 mov 1,d0
 movbu d0,(nf_re)
8:
 clr d0
 ret [],0
7:
 mov a0,d0
 ret [],0

/* nf_cur: `call nf_cur,[d2,d3,a2,a3],20`, a2 = P, d0 = film j with a valid EDITS record -> d0 1 when that record was
 * made from this build of film j (its check at +64 = CRC-32 of the film as built), else 0. */
nf_cur:
 mov d0,d2
 mov (TORG,a2),a3
 add TWO,a3
 mov d2,d1                        /* the saved record: TWO + 16 + 68 j */
 asl 6,d1
 mov d2,d0
 asl2 d0
 add d0,d1
 add 16,d1
 add d1,a3
 mov d2,d1                        /* the film as built */
 asl 6,d1
 add 32,d1
 mov (LPTR,a2),a0
 add d1,a0
 mov -1,d0
 mov 64,d1
 call sd_crc,[d2,d3],12
 not d0
 mov (64,a3),d1
 cmp d0,d1
 bne 8f
 mov 1,d0
 ret [d2,d3,a2,a3],20
8:
 clr d0
 ret [d2,d3,a2,a3],20

/* CADLOG (cm_txt, CUSTOM MODES): the new film sets taken this power-on, the films changed in the last one, the
 * COLORs made from the new films, the per-mode looks marked. */
nf_txt:
 LGS nf_s1
 mov (nf_nt),d0
 LGD
 LGS nf_s2
 mov (nf_nf),d0
 LGD
 LGS nf_s3
 mov (nf_nr),d0
 LGD
 LGS nf_s4
 mov (nf_nm),d0
 LGD
 ret [d2,d3],12
nf_s1:
 .asciz "\r\nnew-films: sets="
nf_s2:
 .asciz " films_changed="
nf_s3:
 .asciz " colors_made="
nf_s4:
 .asciz " looks_marked="

 .balign 4
nf_chg:                           /* bit j: film j's record changed in the last new set */
 .long 0
nf_nf:
 .long 0
nf_nt:
 .long 0
nf_nr:
 .long 0
nf_nm:
 .long 0
nf_pend:
 .byte 0
nf_re:                            /* 1: the film in slot 4 changed: rc_go loads it as built */
 .byte 0
 .balign 2
