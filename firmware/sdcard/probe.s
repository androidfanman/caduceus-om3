/* Caduceus from the SD card, probe 1 (1b: the old file's size first, then exactly that much read; 1c: each start's
 * line also in a file of its own, OM3MOD/SDPnnnnn.TXT, nnnnn = the ms at which all sections were in): a trivial CORE.BIN body that proves the flashed loader (loader.s) on the camera.
 * It does nothing to the camera: it relocates itself, checks the first 8 bytes of each firmware function it calls
 * against firmware 1.1 (build.py's pr_ids table; any difference: it only marks sl_info and returns), then appends one
 * line to OM3MOD/SDPROBE.TXT with the loader's own record of this start (sl_info), and returns (the loader's task
 * ends). sl_info's body word gets 'PRB1' (ran), 'PRBX' (another firmware) or 'PRBW' (the file could not be written).
 *
 * The line: "start N: hooks H, first at T0 ms (sections 0xSSS then); all sections at T1 ms; CORE.BIN opened at T2 ms
 * (try K); checked at T3 ms; this line at T4 ms; task id I; tasks too late X". Times are from power-on (the camera's
 * microsecond counter), then "; file before S bytes, read R" (SDPROBE.TXT as this start found it). A file over PR_KEEP bytes starts again with this line. The text is built in one 8 KiB heap
 * block, freed at the end.
 *
 * Linked at two bases by firmware/sdcard/build_sd.py (every moving 32-bit field listed after the code, as Film Rolls'
 * card file); entry at +0, called with d0 = body length, d1 = body address, a1 = sl_info. */
 .am33_2
 .set USCLK, 0x98900284
 .set PR_BUF, 8192
 .set PR_KEEP, 6000
 .set PR_NID, 6                    /* firmware functions checked (pr_ids) */

 .macro NOW reg
 mov (USCLK),\reg
 not \reg
 and 0x7fffffff,\reg
 .endm
 .macro S str                      /* append a string from this block */
 mov \str,a0
 call pr_s,[a2],8
 .endm
 .macro D                          /* append d0 in decimal */
 call pr_d,[d2,d3,a2],32
 .endm
 .macro MS off                     /* append sl_info's word at \off, microseconds, as milliseconds */
 mov (pr_info),a0
 mov (\off,a0),d0
 call pr_ms,[d2,d3,a2],32
 .endm

 .text
 .global _start
_start:
 jmp pr_reloc                      /* +0 entry */
 .balign 8
pr_nrel:
 .long 0                           /* +8 relocation count (the build writes it) */
pr_ncode:
 .long 0                           /* +12 the code's length: the relocations follow it (the build writes it) */

/* pr_reloc: `calls` from the loader. (0,sp) holds the return address: kept. Every moving field is moved by
 * d1 - FB_LINK (bit 31 set) or by its negative (a PC-relative call to the firmware), byte by byte (fields are not
 * aligned). Until that is done this code uses nothing but registers and PC-relative branches. */
pr_reloc:
 movm [d2,d3,a2,a3],(sp)
 add -8,sp                         /* (0) call slot, (4) sl_info */
 mov a1,(4,sp)
 mov d1,a2                         /* a2 = base */
 mov d1,d3
 add -FB_LINK,d3                   /* d3 = how far it moved */
 mov a2,a0
 mov (8,a0),d2                     /* count */
 mov (12,a0),d0
 mov a2,a3
 add d0,a3                         /* a3 = the list */
1:
 cmp 0,d2
 beq 4f
 mov (a3),d1
 mov d1,d0
 and 0x7fffffff,d0
 mov a2,a0
 add d0,a0                         /* the field */
 mov d3,a1
 cmp 0,d1
 blt 2f
 clr d0
 sub d3,d0
 mov d0,a1
2:
 movbu (3,a0),d0
 asl 8,d0
 movbu (2,a0),d1
 or d1,d0
 asl 8,d0
 movbu (1,a0),d1
 or d1,d0
 asl 8,d0
 movbu (a0),d1
 or d1,d0
 mov a1,d1
 add d1,d0
 movbu d0,(a0)
 lsr 8,d0
 movbu d0,(1,a0)
 lsr 8,d0
 movbu d0,(2,a0)
 lsr 8,d0
 movbu d0,(3,a0)
 add 4,a3
 add -1,d2
 bra 1b
4:
 mov (4,sp),a1
 call pr_main,[d2,d3,a2,a3],40
 add 8,sp
 movm (sp),[d2,d3,a2,a3]
 rets

/* pr_main: `call pr_main,[d2,d3,a2,a3],40`, a1 = sl_info (kept from the loader). Local (4) the file. */
pr_main:
 mov a1,(pr_info)
 mov pr_ids,a2                     /* {address, 8 bytes} x PR_NID, firmware 1.1's; byte by byte (odd addresses) */
 mov PR_NID,d3
1:
 mov (a2),a0
 mov a2,a1
 add 4,a1
 mov 8,d2
11:
 movbu (a0),d0
 movbu (a1),d1
 cmp d0,d1
 bne 8f
 inc a0
 inc a1
 add -1,d2
 bne 11b
 add 12,a2
 add -1,d3
 bne 1b
 mov PR_BUF,d0                     /* the text buffer: one heap block */
 call malloc,[],4
 cmp 0,a0
 beq 7f
 mov a0,(pr_buf)
 mov 0x31425250,d0                 /* 'PRB1' */
 mov (pr_info),a0
 mov d0,(52,a0)
 /* what is there already */
 clr d0
 mov d0,(pr_len)
 mov pr_path,a0
 mov pr_rmode,a1
 call OS_FOPEN,[],4
 cmp 0,a0
 beq 2f
 mov 1,d0
 mov d0,(pr_ropn)
 mov a0,(4,sp)
 clr d0                            /* its size first (seek to the end, tell, back to the start), then exactly that */
 mov 1,d1                          /* much: the camera's fread gave nothing for a longer count (probe 1, camera) */
 call OS_FSEEK,[d2,d3,a2,a3],20
 mov (4,sp),a0
 call OS_FTELL,[d2,a2,a3],16
 mov d0,(pr_fsz)
 mov (4,sp),a0
 clr d0
 mov 2,d1
 call OS_FSEEK,[d2,d3,a2,a3],20
 mov (pr_fsz),d1
 cmp 0,d1
 beq 3f
 cmp PR_KEEP,d1
 bhi 3f                            /* too long (or no size): start again */
 mov (4,sp),a1
 mov (pr_buf),a0
 mov 1,d0
 call OS_FREAD,[d2,d3,a2,a3],24
 mov d0,(pr_frd)
 mov (pr_fsz),d1
 cmp d1,d0
 bne 3f
 mov d0,(pr_len)
3:
 mov (4,sp),a0
 call OS_FCLOSE,[d2,a2,a3],16
2:
 mov (pr_buf),a0                   /* the starts so far = the lines in it */
 mov (pr_len),d1
 clr d2
 add a0,d1
5:
 cmp d1,a0
 bcc 6f
 movbu (a0),d0
 inc a0
 cmp 10,d0
 bne 5b
 inc d2
 bra 5b
6:
 mov (pr_buf),a0
 mov (pr_len),d0
 add d0,a0
 mov a0,(pr_wp)
 mov a0,(pr_ls)                    /* this start's line begins here */
 S pr_t1
 mov d2,d0
 inc d0
 D
 S pr_t2
 mov (pr_info),a0
 mov (8,a0),d0
 D
 S pr_t3
 MS 16
 S pr_t4
 mov (pr_info),a0
 mov (12,a0),d0
 call pr_x,[d2,d3,a2],24
 S pr_t5
 MS 20
 S pr_t6
 MS 24
 S pr_t7
 mov (pr_info),a0
 mov (32,a0),d0
 D
 S pr_t8
 MS 28
 S pr_t9
 NOW d0
 call pr_ms,[d2,d3,a2],32
 S pr_t10
 mov (pr_info),a0
 mov (44,a0),d0
 D
 S pr_t11
 mov (pr_info),a0
 mov (48,a0),d0
 D
 S pr_t14
 mov (pr_ropn),d0
 D
 S pr_t12
 mov (pr_fsz),d0
 D
 S pr_t13
 mov (pr_frd),d0
 D
 S pr_crlf
 mov pr_path,a0
 mov pr_wmode,a1
 call OS_FOPEN,[],4
 cmp 0,a0
 beq 71f
 mov a0,(4,sp)
 mov a0,a1
 mov (pr_wp),d1
 mov (pr_buf),a0
 sub a0,d1
 mov 1,d0
 call fwrite,[d2,d3,a2,a3],24
 mov (4,sp),a0
 call OS_FCLOSE,[d2,a2,a3],16
 mov (pr_info),a0                 /* 1c: this start's line alone in its own file, SDPnnnnn.TXT, nnnnn = the ms */
 mov (20,a0),d0                    /* when all sections were in (sl_t1), so no read is needed to tell starts apart */
 call pr_nm,[d2,d3,a2],24
 mov pr_name,a0
 mov pr_wmode,a1
 call OS_FOPEN,[],4
 cmp 0,a0
 beq 72f
 mov a0,(4,sp)
 mov a0,a1
 mov (pr_wp),d1
 mov (pr_ls),a0
 sub a0,d1
 mov 1,d0
 call fwrite,[d2,d3,a2,a3],24
 mov (4,sp),a0
 call OS_FCLOSE,[d2,a2,a3],16
72:
 mov (pr_buf),a0
 call free,[],4
 bra 9f
71:
 mov (pr_buf),a0
 call free,[],4
7:
 mov 0x57425250,d0                 /* 'PRBW': no buffer, or the file could not be opened for writing */
 bra 81f
8:
 mov 0x58425250,d0                 /* 'PRBX' */
81:
 mov (pr_info),a0
 mov d0,(52,a0)
9:
 ret [d2,d3,a2,a3],40

/* pr_s: `call pr_s,[a2],8`: append the string at a0 */
pr_s:
 mov (pr_wp),a1
1:
 movbu (a0),d0
 cmp 0,d0
 beq 2f
 movbu d0,(a1)
 inc a0
 inc a1
 bra 1b
2:
 mov a1,(pr_wp)
 ret [a2],8

/* pr_ms: `call pr_ms,[d2,d3,a2],32`: d0 microseconds -> milliseconds, appended */
pr_ms:
 clr d1
 mov d1,mdr
 mov 1000,d1
 divu d1,d0
 jmp pr_d0
/* pr_d: `call pr_d,[d2,d3,a2],32`: d0 in decimal. Local (4..19) the digits, last first. */
pr_d:
pr_d0:
 mov sp,a2
 add 4,a2
 clr d3
1:
 clr d1
 mov d1,mdr
 mov 10,d1
 divu d1,d0
 mov mdr,d1
 add 48,d1
 movbu d1,(a2)
 inc a2
 inc d3
 cmp 0,d0
 bne 1b
 mov (pr_wp),a1
2:
 add -1,a2
 movbu (a2),d0
 movbu d0,(a1)
 inc a1
 add -1,d3
 bne 2b
 mov a1,(pr_wp)
 ret [d2,d3,a2],32

/* pr_nm: `call pr_nm,[d2,d3,a2],24`: d0 microseconds -> pr_name's five digits = the milliseconds mod 100000 */
pr_nm:
 clr d1
 mov d1,mdr
 mov 1000,d1
 divu d1,d0
 mov pr_name + 17,a2
 mov 5,d3
1:
 clr d1
 mov d1,mdr
 mov 10,d1
 divu d1,d0
 mov mdr,d1
 add 48,d1
 movbu d1,(a2)
 add -1,a2
 add -1,d3
 bne 1b
 ret [d2,d3,a2],24

/* pr_x: `call pr_x,[d2,d3,a2],24`: d0's low 12 bits as 0xHHH */
pr_x:
 mov (pr_wp),a1
 mov 48,d1
 movbu d1,(a1)
 mov 120,d1
 movbu d1,(1,a1)
 add 2,a1
 mov 8,d3
1:
 mov d0,d1
 lsr d3,d1
 and 15,d1
 cmp 10,d1
 bcs 2f
 add 39,d1
2:
 add 48,d1
 movbu d1,(a1)
 inc a1
 add -4,d3
 bge 1b
 mov a1,(pr_wp)
 ret [d2,d3,a2],24

 .balign 4
pr_ids:                            /* {address, first 8 bytes in firmware 1.1}: build_sd.py fills the bytes */
 .long OS_FOPEN, 0, 0
 .long OS_FREAD, 0, 0
 .long OS_FCLOSE, 0, 0
 .long fwrite, 0, 0
 .long OS_FSEEK, 0, 0
 .long OS_FTELL, 0, 0
pr_buf:
 .long 0
pr_info:
 .long 0
pr_len:
 .long 0
pr_wp:
 .long 0
pr_fsz:                            /* SDPROBE.TXT as found: its size, and the bytes fread gave */
 .long 0
pr_frd:
 .long 0
pr_ropn:                           /* 1: SDPROBE.TXT could be opened for reading at this start */
 .long 0
pr_ls:                             /* where this start's line begins in the buffer */
 .long 0
pr_name:
 .asciz "C:\\OM3MOD\\SDP00000.TXT"
pr_path:
 .asciz "C:\\OM3MOD\\SDPROBE.TXT"
pr_rmode:
 .asciz "r"
pr_wmode:
 .asciz "w"
pr_t1:
 .asciz "Caduceus SD loader probe 1, start "
pr_t2:
 .asciz ": hooks "
pr_t3:
 .asciz ", first at "
pr_t4:
 .asciz " ms (sections "
pr_t5:
 .asciz " then); all sections at "
pr_t6:
 .asciz " ms; CORE.BIN opened at "
pr_t7:
 .asciz " ms (try "
pr_t8:
 .asciz "); checked at "
pr_t9:
 .asciz " ms; this line at "
pr_t10:
 .asciz " ms; task id "
pr_t11:
 .asciz "; tasks too late "
pr_t14:
 .asciz "; old file opened "
pr_t12:
 .asciz "; file before "
pr_t13:
 .asciz " bytes, read "
pr_crlf:
 .asciz "\r\n"
 .balign 4
fb_end:
