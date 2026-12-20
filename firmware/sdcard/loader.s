/* Caduceus from the SD card: the flashed loader (feature/sd-card-loader, 2026-12-11). Everything flashed for the
 * card version of Caduceus is in this file: one 5-byte hook, the hook body and the loader task in the section-1 tail,
 * and the loader's state in the section-4 tail. Everything else lives on the card in OM3MOD/CORE.BIN.
 *
 * The method is OMKit's (github.com/necrostaz/omkit, Stanislav Kuzmin, Apache-2.0, for the OM-5 Mark II): hook the
 * end of the fast start-up (FastEndCb), only make a task there, and let that task wait for every section, read the
 * card file, check it and call it. This is our own code for the OM-3; no OMKit code is copied. Thanks to OMKit.
 *
 * The hook: FastEndCb 0x60217eab (stock `movm [a2],(sp); add -4,sp`, cf 20 f8 fe fc; the OM-3's copy of the OM-5 II's
 * callback, registered by 0x60215e10 through 0x60ae7319). Its 5 bytes become `jmp sl_fe`; sl_fe calls sl_hook, then
 * replays the two instructions and goes on at 0x60217eb0. om-emu does not run the fast start-up's end (no hit at
 * 0x60215e10 or 0x60217eab in a whole session), so the emulator build (EMU=1) puts the same body on the shutter
 * handler's call 0x60415216 (`call trig,[d2,d3,a2,a3],36`) instead: the task, the card read, the checks and the payload
 * are the same code.
 *
 * sl_hook (the camera's start-up task): makes the task SLOAD (priority 56, a 4 KiB stack from the heap: the debug log
 * writer's way, camera-run) once; writes nothing but its own state words, and those only once section 4 is copied
 * (else it makes the task and writes nothing).
 * sl_task (SLOAD):
 *   1. waits until the sections-loaded word is 0x3ff (100 ms steps, 30 s at most);
 *   2. once per power-on (sl_done: the section-4 tail is loaded again at every start);
 *   3. built with OKSKIP=1 only (the loader of the v0.41 SD tests, dd17db5c): OK held (the camera's key state read
 *      0x601780e5, OK = key 4) skips the card. Without it (owner, 2026-12-12: "remove the hold ok at launch to go back
 *      to stock") the card is read whatever is held: the way back to stock is the card out, or SDFULL.BIN off it;
 *   4. opens C:\OM3MOD\CORE.BIN, 10 tries 1 s apart while the card mounts;
 *   5. reads its 32-byte header and checks it (below), takes one heap block for the body (16 KiB at most: the camera's
 *      largest heap block, camera-proven), reads the body, checks the sum of its 32-bit words;
 *   6. calls the body's entry (`calls`) with d0 = body length, d1 = body address, a1 = sl_info; when it returns, the
 *      task ends. A body may also keep running in this task.
 * Any failure: the task ends, the camera stays as stock. No card: 10 tries, nothing else.
 *
 * CORE.BIN, loader ABI 1: +0 'OM3C', +4 u16 ABI 1, +6 u16 header length 32, +8 u32 body length (4..16384, a multiple
 * of 4), +12 u32 the sum of the body's 32-bit words, +16 u32 the entry's offset in the body (below the length, a
 * multiple of 2... any byte), +20 u32 0x01471100 (OM-3 = E147, firmware 1.1), +24 8 bytes 0; +32 the body, which
 * relocates itself (it gets its address in d1).
 *
 * sl_info (section-4 tail, fixed address; its layout is part of ABI 1): see the words below. sl_st's values: */
 .am33_2
 .set ST_WAIT, 1                   /* the task runs, waiting for the sections */
 .set ST_CARD, 2                   /* every section in: looking at the card */
 .set ST_OKHELD, 3                 /* OK held: card skipped */
 .set ST_NOFILE, 4                 /* no CORE.BIN after every try (or no card) */
 .set ST_BADHDR, 5                 /* the header could not be read, or not 'OM3C' */
 .set ST_BADABI, 6                 /* another loader ABI, header length or firmware */
 .set ST_BADLEN, 7                 /* body length 0, over the limit or not a multiple of 4 */
 .set ST_NOMEM, 8                  /* no heap block */
 .set ST_SHORT, 9                  /* the body could not be read whole */
 .set ST_BADSUM, 10                /* the sum differs */
 .set ST_RUN, 11                   /* the body was called */
 .set ST_BACK, 12                  /* the body returned */

 .set SECBITS, 0xa32de590          /* the sections-loaded bits (uncached; 0x3ff = all ten, camera-proven) */
 .set USCLK, 0x98900284            /* the microsecond counter, counting down from 0x7fffffff at power-on (the */
                                   /* firmware's clock 0x60023c0d reads it the same way) */
 .set SL_PRI, 56                   /* as the debug log's writer (lg_wk) and the SDLOAD worker, camera-run */
 .set SL_STK, 4096
 .set SL_SECTRIES, 300             /* x 100 ms */
 .set SL_TRIES, 10                 /* x 1 s */
 .set SL_MAX, 16384                /* the body, at most: one heap block */
 .set SL_MAGIC, 0x43334d4f         /* 'OM3C' */
 .set SL_ABI, 0x00200001           /* u16 ABI 1, u16 header length 32 */
 .set SL_FW, 0x01471100
 .set KEY_OK, 4

 .macro NOW reg                    /* \reg = microseconds since power-on */
 mov (USCLK),\reg
 not \reg
 and 0x7fffffff,\reg
 .endm

/* ------------------------------------------------------------------ the hooks */
 .section .hook_fe,"ax"
 jmp sl_fe
 .section .hook_th,"ax"            /* the hold (below): the start-up task's live view call */
 jmp sl_th

/* ------------------------------------------------------------------ section-1 tail: read and run only */
 .section .ext1,"ax"
/* sl_fe: the hook's trampoline. Camera: at FastEndCb's entry, (0,sp) holds its return address, so our call slot is
 * below it; d0, d1, a0, a1 are kept for it all the same. */
sl_fe:
 add -20,sp                        /* (0) our call slot, (4..19) d0, d1, a0, a1 */
 mov d0,(4,sp)
 mov d1,(8,sp)
 mov a0,(12,sp)
 mov a1,(16,sp)
 call sl_hook,[d2,d3,a2,a3],32
 mov (4,sp),d0
 mov (8,sp),d1
 mov (12,sp),a0
 mov (16,sp),a1
 add 20,sp
.ifdef EMU
 call trig,[d2,d3,a2,a3],36        /* the shutter handler's call the emulator hook replaced */
 jmp trig_resume
.else
 movm [a2],(sp)                    /* FastEndCb's first two instructions */
 add -4,sp
 jmp fe_back                       /* 0x60217eb0 */
.endif

/* sl_hook: `call sl_hook,[d2,d3,a2,a3],32`. Counts the hook, notes the first one, makes the task once. Local (4..12)
 * for the task call's arguments. */
sl_hook:
 mov (SECBITS),d0                  /* section 4 not copied yet (bit id - 1, set by 0x60045ed5): its tail is not ours */
 btst 8,d0                         /* to write; make the task and write nothing */
 beq sl_mk
 mov (sl_nfe),d0
 inc d0
 mov d0,(sl_nfe)
 cmp 1,d0
 bne 1f
 NOW d1
 mov d1,(sl_t0)
 mov (SECBITS),d1
 mov d1,(sl_sb0)
1:
 movbu (sl_made),d0
 cmp 0,d0
 bne 9f
 mov 1,d0
 movbu d0,(sl_made)
sl_mk:
 mov SL_STK,d0
 mov sdl_heap_tag,a0
 mov 260,d1
 call sdl_heap_alloc,[],4
 cmp 0,a0
 beq 9f
 mov SL_PRI,d0
 mov d0,(4,sp)
 mov SL_STK,d0
 mov d0,(8,sp)
 mov a0,(12,sp)
 mov sl_name,a0
 clr d0
 mov d0,d1
 mov sl_task,a1
 call sdl_task_create,[d2,d3,a2,a3],56
 cmp 0,d0
 ble 9f
 exth d0
 mov d0,d2
 call sdl_task_start,[d2,d3,a2],16
 mov (SECBITS),d0
 btst 8,d0
 beq 9f
 mov d2,(sl_tid)
9:
 ret [d2,d3,a2,a3],32

/* sl_task: the task SLOAD. Local: (0) call slot, (4..35) the header. d2 tries, a3 the file, a2 the body. */
sl_task:
 add -40,sp
 mov SL_SECTRIES,d2
1:
 mov (SECBITS),d0
 and 0x3ff,d0
 cmp 0x3ff,d0
 beq 2f
 mov 100,d0
 call sdl_dly_tsk,[d2,a2,a3],16
 add -1,d2
 bne 1b
 jmp sl_end0                       /* never all in: nothing (the section-4 tail may not be loaded) */
2:
 movbu (sl_done),d0
 cmp 0,d0
 beq 3f
 mov (sl_xtra),d0                  /* a second task this power-on: counted, nothing else */
 inc d0
 mov d0,(sl_xtra)
 jmp sl_end0                       /* (not sl_end: the first task may still be loading) */
3:
 mov 1,d0
 movbu d0,(sl_done)
 NOW d0
 mov d0,(sl_t1)
 mov ST_CARD,d0
 mov d0,(sl_st)
.ifdef OKSKIP
 mov KEY_OK,d0
 call key_state,[d2,d3,a2,a3],24   /* 1 released, 0 held */
 extbu d0
 cmp 0,d0
 bne 4f
 mov ST_OKHELD,d0
 jmp sl_set
4:
.endif
 mov SL_TRIES,d2
5:
 mov (sl_try),d0
 inc d0
 mov d0,(sl_try)
 mov sl_path,a0
 mov sl_mode,a1
 call OS_FOPEN,[],4
 cmp 0,a0
 bne 6f
 add -1,d2
 beq 51f
 mov 1000,d0
 call sdl_dly_tsk,[d2,a2,a3],16
 bra 5b
51:
 mov ST_NOFILE,d0
 jmp sl_set
6:
 mov a0,a3
 NOW d0
 mov d0,(sl_t2)
 mov ST_BADHDR,d0
 mov d0,(sl_st)
 mov sp,a0
 add 4,a0
 mov 1,d0
 mov 32,d1
 mov a3,a1
 call OS_FREAD,[d2,d3,a2,a3],24
 cmp 32,d0
 bne sl_close
 mov (4,sp),d0
 cmp SL_MAGIC,d0
 bne sl_close
 mov ST_BADABI,d0
 mov d0,(sl_st)
 mov (8,sp),d0
 cmp SL_ABI,d0
 bne sl_close
 mov (24,sp),d0
 cmp SL_FW,d0
 bne sl_close
 mov ST_BADLEN,d0
 mov d0,(sl_st)
 mov (12,sp),d3                    /* d3 = body length */
 mov d3,(sl_len)
 cmp 0,d3
 beq sl_close
 cmp SL_MAX,d3
 bhi sl_close
 btst 3,d3
 bne sl_close
 mov (20,sp),d0                    /* the entry inside the body */
 cmp d3,d0
 bcc sl_close
 mov ST_NOMEM,d0
 mov d0,(sl_st)
 mov d3,d0
 call malloc,[],4
 cmp 0,a0
 beq sl_close
 mov a0,a2
 mov a2,(sl_blk)
 mov ST_SHORT,d0
 mov d0,(sl_st)
 mov a2,a0
 mov 1,d0
 mov d3,d1
 mov a3,a1
 call OS_FREAD,[d2,d3,a2,a3],24
 mov d0,d2
 mov a3,a0
 call OS_FCLOSE,[d2,a2,a3],16
 cmp d3,d2
 bne sl_free
 mov ST_BADSUM,d0
 mov d0,(sl_st)
 clr d0                            /* the sum of the body's words */
 mov a2,a0
 mov d3,d1
7:
 mov (a0),d2
 add d2,d0
 inc4 a0
 add -4,d1
 bne 7b
 mov (16,sp),d1
 cmp d1,d0
 bne sl_free
 NOW d0
 mov d0,(sl_t3)
 mov ST_RUN,d0
 mov d0,(sl_st)
 mov (20,sp),a0
 add a2,a0                         /* the entry */
 mov d3,d0                         /* d0 body length, d1 body address, a1 sl_info */
 mov a2,d1
 mov sl_info,a1
 calls (a0)
 mov ST_BACK,d0
sl_set:
 mov d0,(sl_st)
sl_end:                            /* the card looked at, Caduceus not put in (sl_st says why): the hold lets go */
 mov 1,d0
 movbu d0,(sl_over)
sl_end0:
 call sdl_ext_tsk,[a2],8
 ret [],40
sl_close:                          /* the file open, no block yet (sl_st says why) */
 mov a3,a0
 call OS_FCLOSE,[d2,a2,a3],16
 jmp sl_end
sl_free:                           /* the file closed, the block taken (sl_st says why) */
 mov a2,a0
 call free,[],4
 clr d0
 mov d0,(sl_blk)
 jmp sl_end

/* ------------------------------------------------------------------ the hold (sd-load-wait sdw1, 2026-12-19)
 * Owner, 2026-12-19: "Build the hold": the camera's screen and buttons wait until Caduceus is in (crombach, #210:
 * live view came up stretched with XPan saved, because the camera set it up before our code was there).
 * Camera-measured (probe sdt1, 8 starts): the start-up task 0x60215aa2 starts live view at 0.18 s (viewfinder) /
 * 0.21 s (rear screen) through `call 0x6021609c,[],4` at 0x60215b60 ("Flg-ThroughStart"); the picture is up at
 * 0.41..0.49 s; FastEndCb comes after that (0.63..0.70 s); Caduceus is in at 1.21..1.29 s.
 * The hook at 0x60215b60 (`jmp sl_th` over that call) parks the start-up task until Caduceus is in, then makes the
 * camera's own call. While it waits, nothing of it may run from .ext1: the switch-over writes the release's .ext1
 * over this code. So sl_th copies the waiter (slw) into a heap block and jumps there; the waiter's far calls are
 * PC-relative and are moved by the copy's distance (slw_fx). Neither the waiter nor sl_th ever leaves a return
 * address in .ext1: the camera's call is made by hand (the CALL semantics, om-emu's ISA spec 4.10: mem32[SP] = ret,
 * MDR = ret, SP -= imm8) with 0x60215b65, the instruction after the hooked call, as its return address.
 * The waiter, every 10 ms:
 *  - lets go when the hook's first byte (uncached) is no longer 0xdc: CADUCEUS.BIN's records put the stock call back
 *    there in the switch-over (the camera image differs from the release at the hook, as at FastEndCb), so this is
 *    "Caduceus is in". Nothing of the loader's (.ext4) is read or written after that: it is the release's then;
 *  - once section 6 is ready (ready word bit 0x20, after its constructors; sections 1..6 copied in order, so .ext4 is
 *    the loader's and the heap allocator in section 6 works) and the task is not made yet: makes the task SLOAD
 *    through sl_hook, as FastEndCb would (FastEndCb only comes after live view, from the start-up flow);
 *  - lets go when the loader ends without hooks (sl_over, set where its task ends; sdw1 read the states 3..10 as
 *    that, but the task passes through them while it checks CORE.BIN, so it let go ~0.15 s early: camera, sdw1), or
 *    at its second open try (no card or no CORE.BIN), and at HOLD_MAX after power-on (HOLD_LONG while the body runs:
 *    it waits for a held shutter button), whatever happens (then the start goes on as before this hold).
 * Photo only (sdw3): with the photo / movie / S&Q switch elsewhere there is no hold at all (sl_psw records it).
 * Without the card the hold ends ~1 s after the first failed open (about 2 s after power-on). */
 .set TH_RET, 0x60215b65           /* after the start-up task's live view call */
 .set TH_LV, 0x6021609c            /* its live view start */
 .set TH_SITE, 0xa0215b60          /* the hook's first byte, uncached: 0xdc ours, 0xcd stock */
 .set READY, 0xa32de58c            /* bit id - 1 once a section's constructors ran (0x60046064) */
 .set HOLD_MAX, 4000000            /* microseconds after power-on */
 .set HOLD_LONG, 10000000          /* ... while the body runs (it waits for a held shutter button: sdw2 let go at
                                    * 4 s there, live view came up without Caduceus, 16:9 kept with XPan saved) */
 .set UI_PSW, 0xa32d9d0d           /* the photo / movie / S&Q switch byte, 2 = photo (editor.s UI_PSW) */

 .macro THCALL                     /* `call TH_LV,[],4` as at 0x60215b60, returning to TH_RET */
 mov TH_RET,d0
 mov d0,(0,sp)
 mov d0,mdr
 add -4,sp
 mov TH_LV,a0
 jmp (a0)
 .endm

/* sl_th: the hook's target, in the start-up task, sp as at the hooked call. Frame: (0) call slot, (4..19) d2, d3,
 * a2, a3 (the start-up loop keeps values in them across the call), (20) spare. */
sl_th:
 add -24,sp
 mov d2,(4,sp)
 mov d3,(8,sp)
 mov a2,(12,sp)
 mov a3,(16,sp)
 movbu (UI_PSW),d0                /* photo only: with the switch on movie or S&Q the camera starts video live view */
 inc d0                            /* from this call's other path, and holding it broke that (sdw2, camera: black */
 movbu d0,(sl_psw)                 /* screen, a movie stuck "saving", a battery pull); the start goes on as before */
 cmp 3,d0
 bne sl_thx
 NOW d0
 cmp HOLD_MAX,d0
 bcc sl_thx                        /* a later pass: no hold */
 mov slw_end - slw,d0
 call malloc,[],4
 cmp 0,a0
 beq sl_thx
 mov a0,a2                         /* a2 = the block */
 mov slw,a1
 mov slw_end - slw,d1
1:
 movbu (a1),d0
 movbu d0,(a0)
 inc a0
 inc a1
 add -1,d1
 bne 1b
 mov slw,d3                        /* the far calls' displacements grow by slw - block */
 sub a2,d3
 mov slw_fx,a3
2:
 mov (a3),d0
 cmp 0,d0
 beq 4f
 mov a2,a0
 add d0,a0
 movbu (3,a0),d1
 asl 8,d1
 movbu (2,a0),d0
 or d0,d1
 asl 8,d1
 movbu (1,a0),d0
 or d0,d1
 asl 8,d1
 movbu (a0),d0
 or d0,d1
 add d3,d1
 movbu d1,(a0)
 lsr 8,d1
 movbu d1,(1,a0)
 lsr 8,d1
 movbu d1,(2,a0)
 lsr 8,d1
 movbu d1,(3,a0)
 add 4,a3
 bra 2b
4:
 call FLUSH,[d2,d3],16             /* the copy out of the data cache before it runs */
 mov a2,a0
 jmp (a0)                          /* the waiter, with this frame */
sl_thx:
 mov (4,sp),d2
 mov (8,sp),d3
 mov (12,sp),a2
 mov (16,sp),a3
 add 24,sp
 THCALL

/* slw: the waiter (copied to the heap; position-free but for the two far calls, listed in slw_fx). sl_th's frame. */
 .balign 4
slw:
1:
 NOW d0
 cmp HOLD_LONG,d0
 bcc 8f
 cmp HOLD_MAX,d0
 bcs 0f
 mov (sl_st),d1                    /* past HOLD_MAX only while the body runs (a held shutter button) */
 cmp ST_RUN,d1
 bne 8f
0:
 movbu (TH_SITE),d0
 cmp 0xdc,d0
 bne 8f                            /* the stock call is back: Caduceus is in */
 mov (READY),d0
 btst 0x20,d0
 beq 5f
 movbu (sl_made),d0
 cmp 0,d0
 bne 2f
slw_c1:                            /* call sl_hook,[d2,d3,a2,a3],32 (the 32-bit form, moved by the copy) */
 .byte 0xdd
 .long sl_hook - slw_c1
 .byte 0xf0, 32
2:
 movbu (sl_over),d0                /* the loader ended without hooks (sdw1 read sl_st 3..10 as that: they are also */
 cmp 0,d0                          /* passed through while CORE.BIN is checked, so it let go ~0.15 s early, camera) */
 bne 8f
 mov (sl_st),d0
 cmp ST_CARD,d0
 bne 5f
 mov (sl_try),d0
 cmp 2,d0
 bcc 8f                            /* the first open failed */
5:
 mov 10,d0
slw_c2:                            /* call sdl_dly_tsk,[d2,a2,a3],16 */
 .byte 0xdd
 .long sdl_dly_tsk - slw_c2
 .byte 0xb0, 16
 bra 1b
8:
 mov (4,sp),d2
 mov (8,sp),d3
 mov (12,sp),a2
 mov (16,sp),a3
 add 24,sp
 THCALL
 .balign 4
slw_end:
slw_fx:                            /* the far calls' 32-bit fields, as offsets in the block; 0 ends */
 .long slw_c1 + 1 - slw, slw_c2 + 1 - slw, 0

sl_name:
 .asciz "SLOAD"
sl_path:
 .asciz "C:\\OM3MOD\\CORE.BIN"
sl_mode:
 .asciz "r"
 .balign 4
sl1_end:

/* ------------------------------------------------------------------ section-4 tail: the loader's state (written on
 * the camera: Film Rolls' fc_* words live here, camera-tested). Its image values come back at every start. */
 .section .ext4,"aw"
 .balign 4
sl_info:                           /* ABI 1, fixed address (the USB tool and the body read it) */
 .long 0x31444c53                  /* +0  'SLD1' */
sl_st:
 .long 0                           /* +4  state (ST_*) */
sl_nfe:
 .long 0                           /* +8  hooks seen this power-on */
sl_sb0:
 .long 0                           /* +12 the sections-loaded bits at the first hook */
sl_t0:
 .long 0                           /* +16 microseconds since power-on: the first hook */
sl_t1:
 .long 0                           /* +20 every section in */
sl_t2:
 .long 0                           /* +24 the file opened */
sl_t3:
 .long 0                           /* +28 the body checked, about to be called */
sl_try:
 .long 0                           /* +32 open tries */
sl_blk:
 .long 0                           /* +36 the body's address (0 none) */
sl_len:
 .long 0                           /* +40 the body's length */
sl_tid:
 .long 0                           /* +44 the task's id */
sl_xtra:
 .long 0                           /* +48 tasks that found the card already done this power-on */
sl_body:
 .long 0                           /* +52 the body's own word (it writes what it likes; the probe: 'PRB1') */
sl_made:
 .byte 0                           /* +56 the hook made the task */
sl_done:
 .byte 0                           /* +57 the task looked at the card */
sl_over:
 .byte 0                           /* +58 the task ended without Caduceus in (the hold, sdw2) */
sl_psw:
 .byte 0                           /* +59 the photo / movie / S&Q switch + 1 when the hold was reached (0 not; sdw3) */
 .balign 4
sl4_end:
