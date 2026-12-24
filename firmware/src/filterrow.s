/* Color Filter on COLOR 1-4: the camera's own row and page (item 5396, MONO 1-4's), shown right below Color Channels
 * while that row is on B&W. The page reads and writes plain settings, 1007 + k the filter (0 None, 1 Yellow, 2 Orange,
 * 3 Red, 4 Green, 5 Yellow-Green, 6 Magenta, 7 Blue, 8 Cyan) and 1012 + k the level, and for the current mode
 * 1011 the level and 1016 the filter. On COLOR 1-4 cf_get / cf_set answer them from the COLOR's own byte, so MONO's values stay as they are.
 * Storage: the curves record's byte +1: bits 0..3 the filter, bits 4..5 the level XOR CF_LV0, so 0 is the camera's own
 * default level and a byte written before the levels reads as it. The byte stays while another choice is on. */
 .set CF_ID, 1007                 /* 1007..1010 MONO 1-4's filters, 1011 the current level, 1012..1015 MONO 1-4's
                                   * levels, 1016 the current filter */
 .set CF_LV0, 2
 .section .ext12,"ax"
 .balign 4
cf_ids:                           /* picture mode -> the page's object (stock 0x615366cc and COLOR 1-4) */
 .long 57, 5436, 58, 5437, 59, 5438, 65, 5439, 54, 5436, 55, 5437, 56, 5438, 64, 5439
cf_stars:                         /* picture mode -> the ids whose defaults the row's '*' asks (stock 0x6154cb70 and COLOR 1-4) */
 .long 57, 1007, 1012, 58, 1008, 1013, 59, 1009, 1014, 65, 1010, 1015
 .long 54, CFB, CFB, 55, CFB + 1, CFB + 1, 56, CFB + 2, CFB + 2, 64, CFB + 3, CFB + 3
cf_keep:                          /* 1 from a dial step on Color Channels, 2 once the rows are made again (sl_get 2148) */
 .byte 0
 .balign 4

/* cf_fl: `call cf_fl,[d2,d3,a2],16` -> a0 the flags byte (cv_ram live[k] +24) of the COLOR the camera is on, or 0.
 * Uses d0, d1, a0, a1 (keeps a3). */
cf_fl:
 mov SW_IT,d0
 call sl_slot,[d2,d3,a2],16
 cmp 0,a0
 beq 9f
 mov a0,a1
 call sw_fa,[d2,d3,a2],16
9:
 ret [d2,d3,a2],16

/* cf_bw: `call cf_bw,[d2,d3,a2],16` (pm_color) -> d0 1 when the COLOR the camera is on is black and white, else 0. */
cf_bw:
 movbu (cf_keep),d0
 cmp 0,d0
 beq 1f
 mov 2,d0
 movbu d0,(cf_keep)
1:
 call cf_fl,[d2,d3,a2],16
 clr d0
 cmp 0,a0
 beq 9f
 movbu (a0),d1
 call sw_of,[],0
 cmp 6,d0
 beq 8f
 clr d0
 bra 9f
8:
 mov 1,d0
9:
 ret [d2,d3,a2],16

/* cf_blue: `call cf_blue,[d2,d3,a2,a3],20` (pm_color): once, the left column's opaque blue (build.py writes it to the
 * table) to the screen, as rgbcurves.inc cv_tset does for the curve layer: on the SD card build the camera can send the
 * palette before our code is in. Uses d0, d1, a0, a1, mdr. */
 .set CF_BLUE, 53
 .set CF_BLUEP, 0x614a67f0 + 4 * CF_BLUE
cf_blue:
 movbu (cf_blued),d0
 cmp 0,d0
 bne 9f
 mov 1,d0
 movbu d0,(cf_blued)
 mov CF_BLUE,d0
 mov 1,d1
 mov hb_lobj,a0
 mov CF_BLUEP,a1
 calls gpi_setpal
9:
 ret [d2,d3,a2,a3],20
cf_blued:                         /* 1: the blue sent */
 .byte 0
 .balign 4

/* cf_get <- sl_get (CALLS: d0 id, a0 facade, a1 out -> d0 0, (a1) value); else fl_get. */
cf_get:
 mov d0,d1
 exthu d1
 add -CF_ID,d1
 cmp 10,d1
 bcs 1f
 jmp fl_get
1:
 movm [d2,d3,a2,a3],(sp)
 add -4,sp                        /* (0,sp): the return address slot of our own call */
 mov d0,d2
 mov a0,d3
 mov a1,a2
 mov mdr,d1
 mov d1,a3
 call cf_fl,[d2,d3,a2],16
 mov a3,d0
 mov d0,mdr
 cmp 0,a0
 beq 8f
 movbu (-23,a0),d0
 exthu d2
 cmp CF_ID + 9,d2
 beq 1f
 cmp CF_ID + 4,d2
 bcc 2f
1:
 and 15,d0
 cmp 9,d0
 bcs 3f
 clr d0
 bra 3f
2:
 lsr 4,d0
 xor CF_LV0,d0
 and 3,d0
3:
 mov d0,(a2)
 clr d0
 add 4,sp
 movm (sp),[d2,d3,a2,a3]
 rets
8:                                /* not on COLOR 1-4 */
 mov d2,d0
 mov d3,a0
 mov a2,a1
 add 4,sp
 movm (sp),[d2,d3,a2,a3]
 jmp fl_get

/* cf_set <- sl_set (entered as the manager: d0 id, d1 value, a0, a1; d2, d3, a2, a3 free); else sx_set. */
cf_set:
 mov d0,d2
 exthu d2
 add -CF_ID,d2
 cmp 10,d2
 bcs 1f
 jmp sx_set
1:
 add -20,sp                       /* (0) call slot, (4) d0, (8) d1, (12) a0, (16) MDR */
 mov d0,(4,sp)
 mov d1,(8,sp)
 mov a0,(12,sp)
 mov mdr,d3
 mov d3,(16,sp)
 mov a1,a3
 call cf_fl,[d2,d3,a2],16
 cmp 0,a0
 beq 8f
 mov a0,a2
 add -24,a2                       /* the slot */
 mov (8,sp),d1
 movbu (1,a2),d3
 cmp 9,d2
 beq 1f
 cmp 4,d2
 bcc 2f
1:
 cmp 9,d1
 bcc 7f
 and 0xf0,d3
 bra 3f
2:
 cmp 4,d1
 bcc 7f
 xor CF_LV0,d1
 asl 4,d1
 and 15,d3
3:
 or d1,d3
 movbu d3,(1,a2)
 call ck_fl,[d2],8                /* its flags, set: the mix (and so the filter) is the user's own, as sw_row */
 movbu (ck_have),d1
 cmp 0,d1
 beq 4f
 and 0xfd,d0
4:
 movbu d0,(24,a2)
7:
 PVAL 8f
 mov (4,sp),d0
 mov (12,sp),a0
 mov a3,a1
 add 20,sp
 jmp s_dirty
8:                                /* not on COLOR 1-4 */
 mov (16,sp),d3
 mov d3,mdr
 mov (4,sp),d0
 mov (8,sp),d1
 mov (12,sp),a0
 mov a3,a1
 add 20,sp
 jmp sx_set

/* cf_draw <- the three reads the Color Filter picture is drawn from (`call cf_draw,[],4`, d0 = id -> d0 value): 989
 * the MONO profile, 1012 the level, 1007 the filter. Stock reads 989 as 0 on COLOR 1-4 and draws nothing, so there we
 * answer as MONO 1 with the COLOR's own values. Else the camera's read. Keeps d2/d3/a2/a3. */
cf_draw:
 movm [d2,d3,a2],(sp)
 add -4,sp                        /* (0,sp): the return address slot of our own call */
 mov d0,d3
 exthu d3
 call cf_fl,[d2,d3,a2],16
 cmp 0,a0
 beq 8f
 movbu (-23,a0),d0
 cmp 989,d3
 beq 1f
 cmp CF_ID,d3
 beq 2f
 lsr 4,d0
 xor CF_LV0,d0
 and 3,d0
 bra 9f
1:
 mov 1,d0
 bra 9f
2:
 and 15,d0
 cmp 9,d0
 bcs 9f
 clr d0
9:
 add 4,sp
 movm (sp),[d2,d3,a2]
 ret [],4
8:
 mov d3,d0
 add 4,sp
 movm (sp),[d2,d3,a2]
 jmp aget

/* cf_def: `call cf_def,[d2,d3,a2],16` (fl_isdef: the row's '*'), d0 = CFB + k, a2 = P -> d0 1 when COLOR k's filter
 * and level are its film's (None and the default level without one), else 0. */
cf_def:
 exthu d0
 add -CFB,d0
 mov d0,d3
 asl 6,d0
 add 32,d0
 mov a2,a1
 add d0,a1
 call sw_fa,[d2,d3,a2],16
 mov 1,d2
 cmp 0,a0
 beq 9f
 movbu (-23,a0),d2
 mov d3,d0
 call ck_bik,[],4
 movbu (1,a0),d0
 cmp d0,d2
 mov 1,d2
 beq 9f
 clr d2
9:
 mov d2,d0
 ret [d2,d3,a2],16

/* cf_deft <- vf_def's miss (CALLS, d0 id, a1 out -> d0 0, (a1) value): on COLOR 1-4 the defaults of 1007..1016 are the
 * film's filter and level (None and CF_LV0 without one), so OK held on the row gives those back. Else stock_default. */
cf_deft:
 cmp 0,a1
 beq 9f
 mov d0,d1
 exthu d1
 add -CF_ID,d1
 cmp 10,d1
 bcc 9f
 movm [d2,d3,a2,a3],(sp)
 add -4,sp                        /* (0,sp): the return address slot of our own call */
 mov d0,d2
 mov a0,d3
 mov a1,a2
 mov mdr,d1
 mov d1,a3
 call cf_flb,[d2,d3,a2],16
 mov a3,d1
 mov d1,mdr
 cmp -1,d0
 beq 8f
 exthu d2
 cmp CF_ID + 9,d2
 beq 1f
 cmp CF_ID + 4,d2
 bcc 2f
1:
 and 15,d0
 bra 3f
2:
 lsr 4,d0
 xor CF_LV0,d0
3:
 mov d0,(a2)
 clr d0
 add 4,sp
 movm (sp),[d2,d3,a2,a3]
 rets
8:                                /* not on COLOR 1-4 */
 mov d2,d0
 mov d3,a0
 mov a2,a1
 add 4,sp
 movm (sp),[d2,d3,a2,a3]
9:
 jmp stock_default

/* cf_flb: `call cf_flb,[d2,d3,a2],16` -> d0 the filter byte (sw_flt) of the film on the COLOR the camera is on, 0
 * without a film, or -1 off COLOR 1-4. Uses d0, d1, a0, a1 (keeps a3). */
cf_flb:
 mov SW_IT,d0
 call sl_slot,[d2,d3,a2],16
 mov -1,d0
 cmp 0,a0
 beq 9f
 PVAL 8f
 mov a0,d0                        /* k: the slot is P + 32 + 64k */
 sub a2,d0
 lsr 6,d0
 call ck_bik,[],4
 movbu (1,a0),d1
 call sw_flt,[],0
 mov d1,d0
 bra 9f
8:
 mov -1,d0
9:
 ret [d2,d3,a2],16
