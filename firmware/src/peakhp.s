/* Peaking from the menu (peakmenu.s): the routines that run in the camera's shooting sequence, reached only through
 * the hooks peakhooks.s puts in at a shutter event once a menu row is not Off. No hook: nothing here runs.
 *
 * "Peaking at half-press" Keep on: peaking switched on with a button stays on while the shutter is half-pressed; off
 * during the exposure and back after the shot; Multiple Exposure and Pro Capture as stock; the focus ring's peaking
 * (MF Assist > Peaking) as stock.
 *
 * The camera (stock 1.1, research/NOTES.md "Peaking kept at the half-press"): the shooting sequence's entryREADY
 * (0x60cc3a21, the half-press) calls setPeakingInfo(this, 16, operation) at 0x60cc3c75; for operation 1 (peaking
 * from a button) that sets restrict bit 16, and peaking is not drawn until startPeaking(16) clears it at the return
 * to STANDBY. peakhooks.s sends that one call here:
 *
 * pk_r1 <- `call pk_r1,[d2,d3,a2],32` at 0x60cc3c75 (a0 = this, d0 = 16, d1 = the operation; d2, d3, a2 are the
 * call's to use). Operation 1, and a sequence whose full-press entry (vtable +272) is the base class's
 * entryREADY_TRIG2, where peakhooks.s's two other changes make the camera's own code restrict peaking at the full
 * press: answer 0 ("not restricted": the caller then leaves the picture alone) and count it. Anything else (no
 * peaking, MF Assist's timed peaking, Multiple Exposure, Pro Capture): the camera's setPeakingInfo, in this frame.
 * Runs in the sequence's own task (om-emu: task 58, not HLS_EVENT), and adds no stack: no call, no frame. */
 .set PK_SPI, 0x60cedee3           /* the camera's setPeakingInfo(a0 this, d0 mask, d1 operation) */
 .set PK_TRIG2, 0x60cc46c3         /* the base class's entryREADY_TRIG2 */
 .section .ext16,"ax"
 .balign 4
pk_n:                             /* half-presses that kept peaking, this power-on (the debug log) */
 .long 0
pk_r1:
                                   /* "Peaking at half-press" Off: the camera's own (stock) */
 movbu (pk_on + 0x40000000),d2
 cmp 0,d2
 beq 1f
 cmp 1,d1
 bne 1f
 mov (a0),a2
 mov (272,a2),d2
 cmp PK_TRIG2,d2
 bne 1f
 mov (pk_n),d2
 inc d2
 mov d2,(pk_n)
 clr d0
 ret [d2,d3,a2],32
1:
 mov PK_SPI,a2
 jmp (a2)

/* "Peaking at half-press" Half-press only: after the button switches peaking on, it is drawn only while the shutter
 * is half-pressed.
 *
 * Peaking is drawn while its colour is set and no restrict bit is (the through-image object's +392, high nibble).
 * With the row on Half-press only, in a photo mode, for a sequence pk_r1 keeps peaking for (the base full-press entry), button
 * peaking (operation 1) has restrict bit 16 whenever the shutter is not half-pressed:
 *   pk_r2 <- startMfAssist's first update (0x60ced7d5, the button switching peaking on): bit 16 set before it;
 *   pk_r1b <- entryREADY's call (0x60cc3c75, in pk_r1's place): the camera's startPeaking(16) shows it; else pk_r1;
 *   pk_r3 <- entrySTANDBY's startPeaking(16) (0x60cc6399): the camera's setPeakingInfo(16, 1) and stopPeaking(16)
 *   hide it again. The full press: as Keep on (the camera's own restrict).
 * All three are reached only through peakhooks.s's hooks and run in the sequence's task. pk_mode is the row, written
 * by peakmenu.s pk_pub (HLS_EVENT and GUI tasks); it, pk_n3, pk_on and pk_aon are used only through the uncached alias
 * (as hl_hp: another task, maybe another CPU; nothing else in their 64-byte line is ever written). */
 .set PK_START, 0x60cee04f         /* the camera's startPeaking(a0 this, d0 mask), [d2,a2,a3],20 */
 .set PK_STOP, 0x60cedf72          /* stopPeaking(a0 this, d0 mask), [d2,a2,a3],36 */
 .set PK_UPD, 0x60c11b80           /* the through-image update(a0 obj), [d2,d3,a2,a3],216 */
 .set PK_UC, 0x40000000
                                   /* this 64-byte line is written only through the uncached view (pk_pub,
                                   * peakmenu.s), code after it */
 .section .ext16,"ax"
 .balign 64
pk_mode:                          /* 1: "Peaking at half-press" is Half-press only */
 .long 0
pk_n3:                            /* half-presses that showed peaking this power-on (the debug log) */
 .long 0
pk_on:                            /* 1 while "Peaking at half-press" is not Off (pk_r1, pk_si) */
 .byte 0
pk_aon:                           /* 1 while "Peaking stays on" is On (pa_chk) */
 .byte 0
 .balign 4

/* pk_m3: `call pk_m3,[],4`, a2 = this -> d0 = 1 when "Half-press only" holds for this sequence now: the
 * row on it, its full-press entry the base class's, a photo mode (video keeps the camera's own peaking: its
 * half-press never clears bit 16). Uses d0, d1, a0. */
pk_m3:
 movbu (pk_mode + PK_UC),d0
 cmp 0,d0
 beq 9f
 mov (a2),a0
 mov (272,a0),d0
 cmp PK_TRIG2,d0
 bne 8f
 call ss_photo,[],0
 ret [],4
8:
 clr d0
9:
 ret [],4

/* The camera's routines, reached with a real `call` (its frame) to one of these and a jump on: the assembler takes a
 * `call` to a constant as a displacement, so a constant cannot be called directly. a1 is free at all three (their
 * arguments are a0, d0, d1). */
pk_jst:
 mov PK_START,a1
 jmp (a1)
pk_jsp:
 mov PK_SPI,a1
 jmp (a1)
pk_jsx:
 mov PK_STOP,a1
 jmp (a1)

/* pk_r1b <- `call pk_r1b,[d2,d3,a2],32` at 0x60cc3c75 (entryREADY; a0 = this, d0 = 16, d1 = the operation) */
pk_r1b:
 cmp 1,d1
 bne 1f
 mov a0,a2
 call pk_m3,[],4
 cmp 0,d0
 beq 2f
 mov (pk_n3 + PK_UC),d0
 inc d0
 mov d0,(pk_n3 + PK_UC)
 mov a2,a0
 mov 16,d0
 call pk_jst,[d2,a2,a3],20        /* startPeaking: bit 16 cleared, the highlight display stopped, the update */
 clr d0                           /* "not restricted": the caller leaves the picture alone */
 ret [d2,d3,a2],32
2:
 mov a2,a0
 mov 16,d0
 mov 1,d1
1:
 jmp pk_r1

/* pk_r3 <- `call pk_r3,[d2,a2,a3],20` at 0x60cc6399 (entrySTANDBY; a0 = this, d0 = 16) */
pk_r3:
 mov a0,a2
 call pk_m3,[],4
 cmp 0,d0
 beq 1f
 mov (772,a2),a0
 mov (392,a0),d0
 and 15,d0
 cmp 1,d0                         /* button peaking only */
 bne 1f
 mov a2,a0
 mov 16,d0
 mov 1,d1
 call pk_jsp,[d2,d3,a2],32        /* setPeakingInfo: bit 16 set (0: it was already, as after a shot) */
 cmp 0,d0
 beq 9f
 mov a2,a0
 mov 16,d0
 call pk_jsx,[d2,a2,a3],36        /* stopPeaking: the update, peaking off the picture */
9:
 ret [d2,a2,a3],20
1:
 mov a2,a0
 mov 16,d0
 jmp pk_jst                       /* the camera's startPeaking, in this frame */

/* pk_r2 <- `call pk_r2,[d2,d3,a2,a3],216` at 0x60ced7d5 (startMfAssist, the colour just set; a0 = the through-image
 * object, d3 = this + 772, a2 = the request + 36: its u16 at -4 is the time, 0 for the button) */
pk_r2:
 movhu (-4,a2),d0
 cmp 0,d0
 bne 1f                           /* MF Assist's own timed peaking: as stock */
 mov a0,a3
 mov d3,a2
 add -772,a2
 call pk_m3,[],4
 mov a3,a0
 cmp 0,d0
 beq 1f
 mov (392,a0),d0
 or 16,d0
 mov d0,(392,a0)
1:
 mov PK_UPD,a2
 jmp (a2)

