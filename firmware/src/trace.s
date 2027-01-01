/* #301 (experiment only): a trace of photo developments that outlives a restart, to find what restarts the camera with
 * Film Grain and ART BKT (#114). TR_N entries of TR_SZ bytes in the curves page's work area (CV_WRK, scratch RAM by the
 * uncached view), past its largest picture (about 13 KB from CW_ST) and before CV_STU: clear of Halation's. A restart keeps that RAM and a power-off does not
 * (the SD loader's breadcrumbs, camera-tested). Entry: {u8 event, u8 CPU, u16 number, u32 USCLK, u32 a, b, c, u8 x 4
 * texture cache entry: state << 6 | users}. Two CPUs at once can lose an entry. */
 .set TR_BUF, 0xa0fe2300          /* +0 magic, +4 count; entries from +16, to 0xa0fe2f10 (CV_STU 0xa0fe3000) */
 .set TR_MAGIC, 0x31425254        /* 'TRB1' */
 .set TR_N, 128
 .set TR_SZ, 24
 .set TR_SHOW, 12                 /* lines in the debug log */
 .set TX_CACHE, 0xa32e94b8        /* the texture cache TXGET keeps: 4 entries of 116 B, users +112, state +114 */

.section .ext13,"ax"
 .global tr_ev
tr_ev:                            /* `call tr_ev,[d2,d3,a2,a3],20`, d0 = event, the caller's (4..12,sp) = a, b, c */
 mov d0,d3
 mov TR_BUF,a2
 mov (a2),d0
 cmp TR_MAGIC,d0
 beq 1f
 mov TR_MAGIC,d0
 mov d0,(a2)
 clr d0
 mov d0,(4,a2)
1:
 mov (4,a2),d2
 mov d2,d0
 inc d0
 mov d0,(4,a2)
 mov d2,d0
 and TR_N - 1,d0
 asl 3,d0                         /* x 24 */
 mov d0,d1
 add d1,d1
 add d1,d0
 add d0,a2
 add 16,a2
 asl 16,d2
 mov (0x8050),d0
 and 255,d0
 asl 8,d0
 or d0,d2
 or d3,d2
 mov d2,(a2)
 mov (USCLK),d0
 mov d0,(4,a2)
 mov (24,sp),d0
 mov d0,(8,a2)
 mov (28,sp),d0
 mov d0,(12,a2)
 mov (32,sp),d0
 mov d0,(16,a2)
 mov TX_CACHE,a0
 clr d1
 mov 4,d2
2:
 lsr 8,d1
 movbu (114,a0),d0
 asl 30,d0
 or d0,d1
 movbu (112,a0),d0
 and 63,d0
 asl 24,d0
 or d0,d1
 add 116,a0
 add -1,d2
 bne 2b
 mov d1,(20,a2)
 ret [d2,d3,a2,a3],20

 .macro TRH text, off
 LGS \text
 mov (\off,a2),d0
 call lg_h,[],0
 .endm
tr_log:                           /* `call tr_log,[d2,d3,a2,a3],24` from lg_diag */
 mov TR_BUF,a3
 mov (a3),d0
 cmp TR_MAGIC,d0
 bne 9f
 mov (4,a3),d3                    /* the next entry's number */
 mov TR_SHOW,d2
1:
 cmp 0,d3
 beq 9f
 add -1,d3
 mov d3,d0
 and TR_N - 1,d0
 asl 3,d0
 mov d0,d1
 add d1,d1
 add d1,d0
 mov a3,a2
 add d0,a2
 add 16,a2
 TRH tr_t0,0
 TRH tr_t1,4
 TRH tr_t2,8
 TRH tr_t3,12
 TRH tr_t4,16
 TRH tr_t5,20
 add -1,d2
 bne 1b
9:
 ret [d2,d3,a2,a3],24
tr_t0:
 .asciz "\r\ntrace: id="
tr_t1:
 .asciz " t="
tr_t2:
 .asciz " a="
tr_t3:
 .asciz " b="
tr_t4:
 .asciz " c="
tr_t5:
 .asciz " tex="
 .balign 4

/* tr_quiet: `call tr_quiet,[d2,d3,a2,a3],20` from the log writer's task (lg_wk) at each poll with nothing to write: a dump
 * after every TR_QUIET polls (10 s) with no button event, TR_QMAX times, so a freeze at power-off is in one too. */
 .set TR_QUIET, 100
 .set TR_QMAX, 30
tr_quiet:
 mov (lg_n),d0
 mov (tr_qn),d1
 cmp d1,d0
 beq 1f
 mov d0,(tr_qn)
 clr d0
 mov d0,(tr_qp)
 mov d0,(tr_qd)
 bra 9f
1:
 mov (tr_qp),d0
 inc d0
 mov d0,(tr_qp)
 cmp TR_QUIET,d0
 blt 9f
 clr d0
 mov d0,(tr_qp)
 mov (tr_qd),d0
 cmp TR_QMAX,d0
 bge 9f
 inc d0
 mov d0,(tr_qd)
 call tr_write,[d2,d3,a2,a3],36
9:
 ret [d2,d3,a2,a3],20
 .balign 4
tr_qn:
 .long 0                          /* the events at the last poll */
tr_qp:
 .long 0                          /* polls since the last event or dump */
tr_qd:
 .long 0                          /* dumps since the last event */

/* tr_dump: `call tr_dump,[d2,d3,a2,a3],20` from lg_wk, after each log: a dump once TR_IDLE button releases in a row
 * brought no photo (a hang: half-press a few times).
 * tr_write: `call tr_write,[d2,d3,a2,a3],36`: writes OM3MOD/CADDUMP.BIN: records of
 * {address, length, data}, the last one {0, 0}: the trace, the texture cache, Halation's variables and, for each CPU,
 * its kernel block, its task table, and each task's block and stack in use. It only reads the camera's memory.
 * Locals: 4 CPU, 8 the task table, 12 task number, 16 the task block. */
 .set TR_IDLE, 3
 .set TR_KCBS, 0x97f00004         /* the kernel's block of each CPU, +204 its task table (#223's task scan) */
 .set TR_IDS, 200
 .set TR_STK, 2048                /* the most of a stack */
 .set TR_TCB, 128
 .set TR_SHOOT, 0x62ac4880        /* the shooting task's states: +0x15 a run is on, +0x1a / +0x1b its queue */
 .set TR_FLAGS, 0x62f13000        /* the event flags of CPU 0's kernel, 40 bytes each: one page each */
tr_dump:
 mov (lg_np),d0
 mov (tr_np),d1
 cmp d1,d0
 beq 1f
 mov d0,(tr_np)
 clr d0
 mov d0,(tr_ni)
 bra 9f
1:
 mov (tr_ni),d0
 inc d0
 mov d0,(tr_ni)
 cmp TR_IDLE,d0
 blt 9f
 clr d0
 mov d0,(tr_ni)
 call tr_write,[d2,d3,a2,a3],36
9:
 ret [d2,d3,a2,a3],20

tr_write:
 mov tr_path,a0
 mov lg_mw,a1
 call fopen,[],4
 cmp 0,a0
 beq 9f
 mov a0,(tr_fh)
 mov TR_BUF,a0
 mov 16 + TR_N * TR_SZ,d0
 call tr_put,[d2,d3,a2,a3],20
 mov TX_CACHE,a0
 mov 4 * 116,d0
 call tr_put,[d2,d3,a2,a3],20
 mov TR_SHOOT,a0
 mov 0x40,d0
 call tr_put,[d2,d3,a2,a3],20
 mov TR_FLAGS,a0
 mov 0x1000,d0
 call tr_put,[d2,d3,a2,a3],20
 mov TR_FLAGS + 0x1000,a0
 mov 0x1000,d0
 call tr_put,[d2,d3,a2,a3],20
 mov TR_FLAGS + 0x2000,a0
 mov 0x1000,d0
 call tr_put,[d2,d3,a2,a3],20
 mov (USCLK),d0
 mov d0,(tr_up)
 mov tr_up,a0
 mov 16,d0
 call tr_put,[d2,d3,a2,a3],20
 mov hr_lv,a0
 mov 0x80,d0
 call tr_put,[d2,d3,a2,a3],20
 mov hr_busy + 0x40000000,a0
 mov 16,d0
 call tr_put,[d2,d3,a2,a3],20
 mov TR_KCBS - 4,a0
 mov 32,d0
 call tr_put,[d2,d3,a2,a3],20
 clr d0
 mov d0,(4,sp)
2:                                /* each CPU */
 mov (4,sp),d1
 mov d1,d0
 asl2 d0
 mov TR_KCBS,a0
 mov (d0,a0),d0
 call tr_ptr,[],0
 cmp 0,d0
 beq 8f
 mov d0,a2
 mov a2,a0
 mov 256,d0
 call tr_put,[d2,d3,a2,a3],20
 mov (204,a2),d0
 mov (4,sp),d1
 call tr_ptr,[],0
 cmp 0,d0
 beq 8f
 mov d0,(8,sp)
 mov d0,a0
 mov 4 * TR_IDS,d0
 call tr_put,[d2,d3,a2,a3],20
 clr d0
 mov d0,(12,sp)
3:                                /* each task */
 mov (12,sp),d0
 cmp TR_IDS,d0
 bcc 8f
 mov d0,d1
 inc d1
 mov d1,(12,sp)
 asl2 d0
 mov (8,sp),a0
 mov (d0,a0),d0
 mov (4,sp),d1
 call tr_ptr,[],0
 cmp 0,d0
 beq 3b
 mov d0,a2
 movhu (12,a2),d0
 cmp 0,d0
 beq 3b                           /* no such task */
 mov a2,a0
 mov TR_TCB,d0
 call tr_put,[d2,d3,a2,a3],20
 mov (84,a2),d3                   /* its stack: size, start */
 cmp 0x10000,d3
 bhi 3b
 mov (88,a2),d2
 add d2,d3
 mov (24,a2),d0                   /* its saved stack pointer */
 cmp d2,d0
 bcs 3b
 cmp d3,d0
 bcc 3b
 sub d0,d3
 and -4,d3
 beq 3b
 cmp TR_STK,d3
 bls 4f
 mov TR_STK,d3
4:
 mov (4,sp),d1
 call tr_ptr,[],0
 cmp 0,d0
 beq 3b
 mov d0,a0
 mov d3,d0
 call tr_put,[d2,d3,a2,a3],20
 bra 3b
8:
 mov (4,sp),d0
 inc d0
 mov d0,(4,sp)
 cmp 4,d0
 bcs 2b
 mov 0,a0
 clr d0
 call tr_put,[d2,d3,a2,a3],20
 mov (tr_fh),a0
 call fclose,[d2,a2,a3],16
9:
 ret [d2,d3,a2,a3],36

/* tr_ptr: `call tr_ptr,[],0`: d0 = a pointer of CPU d1's -> d0 the address to read it at (another CPU's: uncached), 0
 * when it is not 4-aligned or not in RAM or the kernel's memory. Uses a0, a1. */
tr_ptr:
 mov d0,a0
 and 3,d0
 bne 8f
 mov a0,d0
 add -0x97f00000,d0
 cmp 0x1000,d0
 bcs 7f
 mov a0,d0
 add -0xa0000000,d0
 cmp 0x04000000,d0
 bcs 7f
 mov a0,d0
 add -0x60000000,d0
 cmp 0x04000000,d0
 bcc 8f
 cmp 0,d1
 beq 7f
 add 0x40000000,a0
7:
 mov a0,d0
 retf [],0
8:
 clr d0
 retf [],0

/* tr_put: `call tr_put,[d2,d3,a2,a3],20`: one record: a0 = address, d0 = length (a multiple of 4, at most 8192), through
 * the log writer's own buffer. */
tr_put:
 mov (lg_wbf),a1
 mov a0,(a1)
 mov d0,(4,a1)
 mov d0,d1
 add 8,d1
 mov a1,a2
 add 8,a1
 lsr 2,d0
 beq 2f
1:
 mov (a0),d2
 mov d2,(a1)
 add 4,a0
 add 4,a1
 add -1,d0
 bne 1b
2:
 mov a2,a0
 mov 1,d0
 mov (tr_fh),a1
 call fwrite,[d2,d3,a2,a3],24
 ret [d2,d3,a2,a3],20
 .balign 4
tr_up:
 .ascii "UPTM"                    /* USCLK, then a mark */
 .ascii "UPTMUPTMUPTM"
tr_np:
 .long 0                          /* photos at the last log */
tr_ni:
 .long 0                          /* logs in a row with no new photo */
tr_fh:
 .long 0
tr_path:
 .asciz "C:\\OM3MOD\\CADDUMP.BIN"
 .balign 4
