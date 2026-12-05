/* ---- #31 listening build fl1 (2026-12-04; research/NOTES.md "#31 Fn lever keeps Drive and Subject Detection").
 * Changes nothing the camera does: it only notes, in our RAM, each Fn lever flip the camera's own lever routine handles
 * (changeLeverSwitch 0x6108c62e, at its end 0x6108c7a4: d2 = the lever function 534 / 1326, d3 = the position, 0 = 1,
 * 1 = 2) and each Drive (3265) / Subject Detection (1712) change that reaches our facade SetValue hook (sx_set), and
 * prints them in the debug log's summary with the values the camera has now (sget). A change that did not come through
 * SetValue (a custom mode's recall, a button) shows as "now" at the next report. No settings write, nothing at
 * start-up beyond the note (and before section 6 is in, not even that). */
 .set FL_FN, 0x62b7f7d8           /* the lever routine's last function (it stores d2 here at 0x6108c7a4) */
 .set FL_POS, 0x62b7f7d4          /* its last position (d3, at 0x6108c7aa): 0 = position 1, 1 = position 2 */
 .set FL_NE, 32                   /* events kept and printed (a ring of 32) */

.section .hook_fl,"ax"
 jmp fnl_g                         /* stock 0x6108c7a4: mov d2,(0x62b7f7d8) (6 bytes) */
 .byte 0xcb

.section .ext1,"ax"
fnl_g:                             /* jmp from .hook_fl, in changeLeverSwitch's frame (d0, a0, a1 free: written next) */
 mov d2,(FL_FN)                   /* the stock instruction */
 mov (SEC_READY),d0               /* section 6 (fnl_flip, .ext11) ready? Else the stock path only */
 and 0x20,d0
 beq 1f
 jmp fnl_flip
1:
 jmp FL_BACK                      /* 0x6108c7aa: mov d3,(0x62b7f7d4) */

.section .ext11,"ax"
fnl_flip:                          /* from fnl_g: d2 function, d3 position (kept); d0, a0, a1 free */
 mov d3,(FL_POS)                  /* the stock 0x6108c7aa */
 mov (fnl_nf),d0
 inc d0
 mov d0,(fnl_nf)
 mov d2,d0
 asl 16,d0
 or 70,d0
 call fnl_put,[d2,d3,a2],16
 jmp FL_BACK2                     /* 0x6108c7b0 */

fnl_set:                           /* `call fnl_set,[d2,d3,a2],16` from sx_set: d0 3265 / 1712, d1 the value (keeps d0, d1,
                                   * a0, a1; MDR changed) */
 mov d0,d3
 mov 83,d2
 cmp 3265,d0
 bne 1f
 mov d1,(fnl_ld)
 mov 68,d2
 bra 2f
1:
 mov d1,(fnl_ls)
2:
 mov d1,d0
 asl 16,d0
 or d2,d0
 call fnl_put,[d2,d3,a2],16
 mov d3,d0
 ret [d2,d3,a2],16

fnl_put:                           /* `call fnl_put,[d2,d3,a2],16`: d0 = kind | value << 16 -> the ring, with the position now
                                   * and the debug log's event number (keeps d1, a0, a1; uses d0) */
 mov (FL_POS),d2
 and 255,d2
 asl 8,d2
 or d2,d0
 mov (fnl_i),d2
 mov d2,d3
 inc d3
 mov d3,(fnl_i)
 and 31,d2
 asl 3,d2
 mov fnl_ring,a2
 add d2,a2
 mov d0,(a2)
 mov (lg_n),d2
 mov d2,(4,a2)
 ret [d2,d3,a2],16

fnl_now:                           /* `call fnl_now,[d2,d3,a2],16`: d2 = the id, d3 = &last seen, d1 = kind: a value that
                                   * changed without SetValue -> the ring (uses d0, d1, a0, a1, MDR) */
 mov d1,a2                        /* the kind (sget changes d1, keeps a2) */
 mov d2,d0
 call sget,[],4
 mov d3,a0
 mov (a0),d2
 cmp d2,d0
 beq 1f
 mov d0,(a0)
 asl 16,d0
 mov a2,d1
 or d1,d0
 call fnl_put,[d2,d3,a2],16
1:
 ret [d2,d3,a2],16

fnl_log:                           /* `call fnl_log,[d2,d3,a2,a3],24` from the debug log's summary (uses d0, d1, a0, a1, MDR) */
 mov 3265,d2
 mov fnl_ld,d3
 mov 100,d1
 call fnl_now,[d2,d3,a2],16
 mov 1712,d2
 mov fnl_ls,d3
 mov 115,d1
 call fnl_now,[d2,d3,a2],16
 LGS fnl_t1
 mov 534,d0
 call sget,[],4
 LGD
 LGS fnl_t2
 mov 1326,d0
 call sget,[],4
 LGD
 LGS fnl_t3
 mov (FL_POS),d0
 inc d0
 LGD
 LGS fnl_t4
 mov (fnl_ld),d0
 LGD
 LGS fnl_t5
 mov (fnl_ls),d0
 LGD
 LGS fnl_t6
 mov (fnl_nf),d0
 LGD
 LGS fnl_t7
 mov (fnl_i),d3                    /* the events from max(0, fnl_i - FL_NE) to fnl_i - 1 */
 mov d3,d2
 add -FL_NE,d2
 cmp d2,d3
 bcc 1f                           /* fnl_i >= FL_NE: d2 = fnl_i - FL_NE (unsigned, no wrap) */
 clr d2
1:
 cmp d3,d2
 beq 9f
 mov d2,d0
 and 31,d0
 asl 3,d0
 mov fnl_ring,a2
 add d0,a2
 LGS fnl_e0                        /* " | ev" */
 mov (4,a2),d0
 LGD
 movbu (a2),d0
 mov fnl_kf,a3
 cmp 70,d0
 beq 2f
 mov fnl_kd,a3
 cmp 68,d0
 beq 2f
 mov fnl_ks,a3
 cmp 83,d0
 beq 2f
 mov fnl_kdn,a3
 cmp 100,d0
 beq 2f
 mov fnl_ksn,a3
2:
 mov a3,a0
 call lg_s,[],0
 movhu (2,a2),d0
 LGD
 LGS fnl_e1                        /* " pos" */
 movbu (1,a2),d0
 inc d0
 LGD
 inc d2
 bra 1b
9:
 ret [d2,d3,a2,a3],24
fnl_t1:
 .asciz "\r\n#31 lever fn "
fnl_t2:
 .asciz ", movie fn "
fnl_t3:
 .asciz ", pos "
fnl_t4:
 .asciz ", drive "
fnl_t5:
 .asciz ", subject "
fnl_t6:
 .asciz ", flips "
fnl_t7:
 .asciz "\r\n#31 events:"
fnl_e0:
 .asciz " | ev"
fnl_e1:
 .asciz " pos"
fnl_kf:
 .asciz " flip fn "
fnl_kd:
 .asciz " drive set "
fnl_ks:
 .asciz " subject set "
fnl_kdn:
 .asciz " drive now "
fnl_ksn:
 .asciz " subject now "

.section .ext16,"ax"               /* the notes: data only, in section 4's gap (GX5; .ext11 / .ext12 are full)  */
 .balign 4
fnl_ld:                            /* Drive as last seen (-1 not yet) */
 .long -1
fnl_ls:                            /* Subject Detection as last seen */
 .long -1
fnl_nf:                            /* flips noted this power-on */
 .long 0
fnl_i:                             /* events noted (the ring's next slot = fnl_i & 31) */
 .long 0
fnl_ring:                          /* 32 x {u8 kind, u8 position, u16 value, u32 the log's event number lg_n} */
 .space 256

