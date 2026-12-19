/* ------------------------------------------------------------------ crash note (#216, diagnostic): where a crash was.
 * The camera's NMI entry 0x60030000 -> 0x60030114 (a fault, or the watchdog running out) prints the registers on its
 * serial port and stops until the watchdog restarts the camera. .hook_nmi takes its last call: the same registers and
 * the stack's first 16 words that may be code go to scratch RAM, which a restart keeps and a power-off does not.
 * level.s's log line prints them. Uncached, after the level's restart note (HZ_BC, to 0x6103ef74), before 0x6103f000.
 *   CN: +0 CN_NEW (not printed yet: kept against a second one) or CN_OLD, +4 CPU, +8 NMI cause (0x8900), +12 system
 *   error (0x8044), +16 PSW, +20 PC, +24 SP, +28 D0..D3, +44 A0..A3, +60 MDR, +64 the stack's words */
 .set CN, 0xa103ef80
 .set CN_NEW, 0x314d4e43           /* 'CNM1' */
 .set CN_OLD, CN_NEW + 1
 .set CN_WORDS, 32
 .set CN_SCAN, 512                 /* stack words looked at */
 .set CN_LO, 0x60021020            /* code: the firmware's sections 1 to 6 (and the tables between) */
 .set CN_LEN, 0x0101dfe0

.section .hook_nmi,"ax"
 jmp cn_g                          /* stock 0x600301a5: calls 0x6005b592 (does not come back) */
 .byte 0xcb

.section .ext1,"ax"
cn_g:                              /* d0, a0 are free: the entry saved them at 0x50000030 / 0x50000040 */
 mov (SEC_READY),d0
 and 0x20,d0
 beq 1f
 jmp cn_go
1:
 jmp NMI_REP

.section .ext15,"ax"
cn_go:
 mov (CN),d0
 cmp CN_NEW,d0
 beq 9f
 mov CN,a0
 mov d1,(32,a0)
 mov d2,(36,a0)
 mov d3,(40,a0)
 mov a1,(48,a0)
 mov a2,(52,a0)
 mov a3,(56,a0)
 mov mdr,d0
 mov d0,(60,a0)
 mov (0x50000030),d0
 mov d0,(28,a0)
 mov (0x50000040),d0
 mov d0,(44,a0)
 mov (sp),d0
 mov d0,(16,a0)
 mov (4,sp),d0
 mov d0,(20,a0)
 mov sp,a1
 mov a1,(24,a0)
 mov (0x8050),d0
 mov d0,(4,a0)
 mov (0x8900),d0
 mov d0,(8,a0)
 mov (0x8044),d0
 mov d0,(12,a0)
 mov CN_NEW,d0                     /* the registers are in, in case the stack's end stops us */
 mov d0,(a0)
 add 64,a0
 mov a0,a2
 clr d0
 mov 16,d1
1:
 mov d0,(a2)
 add 4,a2
 add -1,d1
 bne 1b
 add 8,a1                          /* past PSW and PC */
 mov CN_SCAN,d2
 mov 16,d3
2:
 mov (a1),d0
 mov d0,d1
 add -CN_LO,d1
 cmp CN_LEN,d1
 bcc 3f
 mov d0,(a0)
 add 4,a0
 add -1,d3
 beq 9f
3:
 add 4,a1
 add -1,d2
 bne 2b
9:
 jmp NMI_REP

/* cn_log: `call cn_log,[d2,d3,a2,a3],20` in the log: the note's words, when there is one. Uses d0, d1, a0, a1. */
cn_log:
 mov (CN),d0
 cmp CN_NEW,d0
 beq 1f
 cmp CN_OLD,d0
 bne 9f
1:
 mov CN_OLD,d0
 mov d0,(CN)
 LGS cn_s1
 mov CN + 4,a2
 mov CN_WORDS - 1,d2
2:
 mov (a2),d0
 LGD
 LGS cn_s2
 add 4,a2
 add -1,d2
 bne 2b
9:
 ret [d2,d3,a2,a3],20
cn_s1:
 .asciz "\r\nCRASH NOTE (CPU, cause, error, PSW, PC, SP, D0-3, A0-3, MDR, stack): "
cn_s2:
 .asciz " "

/* Picture Mode timing (#216, diagnostic): the first TM_N steps since power-on, each {GUI state or key event, when it
 * started, when the page's update ended (cv_pu), the last picture looked up after it (cv_ic)}, USCLK counts. TMS at
 * cv_gx / cv_ev, TMP at cv_pu, TMI at cv_ic tm_el: the early load's start and end. */
 .balign 4
tm_el:
 .long 0, 0
tm_p:
 .long tm_buf
tm_buf:
 .space 16 * TM_N
tm_end:

/* tm_log: `call tm_log,[d2,d3,a2,a3],20`: "code start update pictures" in ms, start from the first one's. Uses d0, d1,
 * a0, a1. */
tm_log:
 LGS tm_s1
 mov (tm_el),d0
 mov (tm_el + 4),d1
 sub d1,d0
 call lg_ums,[],0
 LGD
 LGS tm_s3
 mov (tm_buf + 4),d0
 mov (tm_el),d1
 sub d1,d0
 call lg_ums,[],0
 LGD
 LGS tm_s2
 mov tm_buf,a2
1:
 mov (8,a2),d0
 cmp 0,d0
 beq 9f
 mov (a2),d0
 LGD
 LGS cn_s2
 mov (tm_buf + 4),d0
 mov (4,a2),d1
 sub d1,d0
 call lg_ums,[],0
 LGD
 LGS cn_s2
 mov (4,a2),d0
 mov (8,a2),d1
 sub d1,d0
 call lg_ums,[],0
 LGD
 LGS cn_s2
 mov (4,a2),d0
 mov (12,a2),d1
 sub d1,d0
 call lg_ums,[],0
 LGD
 LGS tm_s4
 add 16,a2
 cmp tm_end,a2
 bcs 1b
9:
 ret [d2,d3,a2,a3],20
tm_s1:
 .asciz "\r\nPICTURE MODE TIMING (ms): early load took "
tm_s2:
 .asciz "; steps (code, start, page done after, last picture after): "
tm_s3:
 .asciz ", started after the first step by "
tm_s4:
 .asciz "; "
