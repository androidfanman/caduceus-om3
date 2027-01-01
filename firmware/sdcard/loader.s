/* Caduceus from the SD card: the flashed loader (feature/sd-card-loader, 2026-12-11). Everything flashed for the
 * card version of Caduceus is in this file: four start-up hooks, one in the key task and one at the power-off, the loader
 * task in the section-1 tail, and the hold and the loader's state in the section-4 tail. Everything else lives on the card in
 * OM3MOD/CORE.BIN.
 *
 * The method is OMKit's (github.com/necrostaz/omkit, Stanislav Kuzmin, Apache-2.0, for the OM-5 Mark II): a start-up
 * hook only makes a task, and that task waits for every section, reads the card file, checks it and calls it. OMKit
 * hooks the end of the fast start-up; we hook two places before it (below). This is our own code for the OM-3; no
 * OMKit code is copied. Thanks to OMKit.
 *
 * The hold (#223, 2026-12-28): the camera's start-up waits at two places until the card's code is in, so nothing is
 * drawn and no button counts before that:
 *   h_lv  the start-up task's live view call 0x60215b60 (`call 0x6021609c,[],4`), for photo, movie and S&Q
 *   h_ov  USTART4 at 0x6021920b, before SetPermit(5) hands the camera over to its app (every start, also those with no
 *         fast live view: playback, USB)
 * and a third place makes the camera mount the card during the hold:
 *   h_ev  USTART3 at 0x60219e22, where stock decides on its early card mount. Without that mount only the camera's app
 *         asks for the card, after the hold: the two would wait for each other. Stock asks early when the power switch
 *         started the camera, not when a card put in or a new battery did, even with the switch on (camera, 2026-12-30)
 * Taking the card out wakes the camera too, with the slot empty and the switch off. Nothing is drawn, and the same start
 * goes on when the camera is switched on, with no restart (camera, 2026-12-30). Such a start is not held. It is H_DARK:
 * the loader waits for a card, and a fourth hook
 *   ky    the key task at 0x6017892a, where it takes a key or switch change from its queue
 * keeps back the switch-on until our code is in, for HOLD_N passes at most, and not at all without a card (ky_wait).
 * A start with an empty slot stays stock. Switched off, given a card and switched on again before the power is cut, the
 * camera takes its power-off back and goes on with that same start (camera, 2026-12-31). So a fifth hook
 *   of  the power-off's last step at 0x60066966, where stock takes it back
 * restarts the camera instead (h_again), for a card put in during a start that is over without our code. That is a watchdog
 * start, as after a crash, and those stay stock (ev_first), so that a crash cannot repeat itself. A sixth hook
 *   rs  the start's event at 0x6017a5bc, where stock clears the word it keeps through a power-off
 * finds h_again's mark in that word and gives the start the event it would have had (of_mark).
 * IT FAILS OPEN as long as the processor runs: no stock signal is withheld. The wait (h_wait) ends by itself on the clock
 * (HOLD_US) and, apart from that, after HOLD_N passes, whatever the card, the heap or the loader do. With the card slot
 * empty it ends at once, and with a card that has no CORE.BIN about 0.1 s after the camera has mounted it. Once a wait
 * has ended without our code (h_st H_OVER) the loader never writes it: that start stays stock. The firmware update with OK held
 * does not come this way: the camera's boot program runs it before this firmware is loaded
 * (research/notes/2026-12-29-the-boot-program-and-the-ok-held-update.md). Should a start with OK held get here all the
 * same, it is stock at once.
 * h_* are in the hold region (sdcard.py HOLD), which the switch-over leaves alone: a task may sleep there through it.
 * It is in section 4, so h_lv waits for that section first, with the camera's own wait.
 *
 * om-emu runs neither place, so the emulator build (EMU=1) also makes the task at the shutter handler's call 0x60415216
 * (`call trig,[d2,d3,a2,a3],36`): the task, the card read, the checks and the payload are the same code.
 *
 * sl_hook (from h_make): makes the task SLOAD (priority 56, a 4 KiB stack from the heap: the debug log writer's way,
 * camera-run) once.
 * sl_task (SLOAD):
 *   1. waits until every section is in and its constructors have run (10 ms steps, 30 s at most);
 *   2. opens C:\OM3MOD\CORE.BIN, every 50 ms, until the hold ends or SL_NOFILE opens in a row failed on a mounted
 *      card (it has no such file). With H_DARK it has no such limit in time, and opens only on a mounted card;
 *   3. reads its 32-byte header and checks it (below), takes one heap block for the body (16 KiB at most: the camera's
 *      largest heap block, camera-proven), reads the body, checks the sum of its 32-bit words;
 *   4. calls the body's entry (`calls`) with d0 = body length, d1 = body address, a1 = sl_info; when it returns, the
 *      task ends. A body may also keep running in this task.
 * Any failure: the hold ends, the task ends, the camera stays as stock.
 *
 * CORE.BIN, loader ABI 3: +0 'OM3C', +4 u16 ABI 3, +6 u16 header length 32, +8 u32 body length (4..16384, a multiple
 * of 4), +12 u32 the sum of the body's 32-bit words, +16 u32 the entry's offset in the body (below the length, a
 * multiple of 2... any byte), +20 u32 0x01471100 (OM-3 = E147, firmware 1.1), +24 8 bytes 0; +32 the body, which
 * relocates itself (it gets its address in d1).
 *
 * sl_info (section-4 tail, fixed address; its layout is part of ABI 3): see the words below. sl_st's values: */
 .am33_2
 .set ST_WAIT, 1                   /* the task runs, waiting for the sections */
 .set ST_CARD, 2                   /* every section in: looking at the card */
 .set ST_NOFILE, 4                 /* CORE.BIN not opened: not on the mounted card, the hold over, or SL_TRIES tries */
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
 .set SL_SECTRIES, 3000            /* x 10 ms */
 .set SL_TRIES, 60                 /* x 50 ms: as long as the hold */
 .set SL_MAX, 16384                /* the body, at most: one heap block */
 .set SL_MAGIC, 0x43334d4f         /* 'OM3C' */
 .set SL_ABI, 0x00200003           /* u16 ABI 3 (1: before the hold; 2: h_st 2 for H_DONE), u16 header length 32 */
 .set SL_FW, 0x01471100
 .set OK_PIN, 0x9b880680           /* bit 4 low = OK held. The pin itself, as the boot program reads it: key_state's */
 .set OK_BIT, 16                   /* copy in RAM is still 0 (= held) this early */
 .set KEY_CARD, 0x1506             /* the card switch for key_state: 0 = a card is in. Never read its register, 0x98e000b0: */
                                   /* it is in the sub-processor's window, and stock start-up asks key_state (0x60219b0c) */
 .set DCF_STATE, 0xa33c9c20        /* the card driver's state (0x608b7ca3): 0x10000 from the middle of the mount (0x608b81e6), */
 .set DCF_IN, 0x20000              /* this one near its end, after the file system is read without an error (0x608b82a8) */
 .set CARD_IN, 0xa31ff5b4          /* u16, drive C: 1 = the card driver sees a card. If not, stock's open fails at once */
 .set MOUNTING, 0xa33c507c         /* u16, bit 0: drive C is being mounted (0x608b8054 to 0x608b8384, so past DCF_IN) */
 .set SL_NOFILE, 3                 /* failed opens in a row on a mounted card: it has no CORE.BIN. One is not enough (camera) */
/* The event that started the camera, a key code (ev_get, 0xa32d9c98): the ones stock mounts the card early for: */
 .set EV_POWER, 12                 /* the power switch */
 .set EV_3, 0x100
 .set EV_2, 0x1223
 .set EV_7, 0x1229
                                   /* and the ones it does not, though the camera may go on to a normal start: */
 .set EV_CARD, 0x1506              /* a card was put in (KEY_CARD) */
 .set EV_COLD, 0x1000001           /* none: the first start with a battery */
 .set EV_RESET, 0x1000002          /* the watchdog: after a crash, or our own restart (h_again) */
 .set START_EVENT, 0xa32d9c98      /* where ev_get reads it */
 .set AGAIN, 0x0cad0000            /* h_again's mark in the word stock keeps (kept_get), its low half the event */
 .set READY, 0xa32de58c            /* bit id - 1 once a section's constructors have run (0x60046064) */
 .set OVL_DONE, 0xa32de552         /* CPU 2: every section copied (read by USTART4) */
 .set UNC, 0x40000000              /* the uncached view */
 .set HOLD_US, 3000000             /* the hold's end, microseconds after power-on */
 .set HOLD_N, 300                  /* and its passes, 10 ms each */
 .set H_LOADER, 1                  /* h_st, bits: the loader task was made */
 .set H_OVER, 2                    /* the hold is over: our code is in, or this start stays stock */
 .set H_DARK, 4                    /* the camera is awake with the switch off: our code goes in once a card is mounted */
 .set H_GONE, 8                    /* live view's start went on without our code: h_ov makes this H_DARK or H_OVER */
 .set KP_OLD, 0xa32da088           /* key port group 0 as the camera knows it: the key task stores a change after ky_hold */
 .set KP_START, 0x47               /* its bits, 0 = on: the keys for EV_POWER, EV_2, EV_3, EV_7 */
 .set KP_CARD, 0x10                /* and the card switch, 0 = a card is in */
 .set PWR_KEPT, 4                  /* what the power-off tells the drivers when it is taken back (its local at +12) */
 .set CARD_REST, 100               /* ms for the card driver to finish before a restart */
.ifdef EMU
 .set INWORD, SECBITS              /* (om-emu's sessions fill only the copied bits) */
.else
 .set INWORD, READY
.endif

 .macro NOW reg                    /* \reg = microseconds since power-on */
 mov (USCLK),\reg
 not \reg
 and 0x7fffffff,\reg
 .endm

/* ------------------------------------------------------------------ the hooks */
 .section .hook_lv,"ax"
 jmp h_lv
 .section .hook_ov,"ax"
 jmp h_ov
 nop                               /* (the stock instruction is 6 bytes) */

 .section .hook_ev,"ax"
 jmp ev_first
 nop                               /* (the stock instruction, call ev_get,[],0, is 7 bytes) */
 nop

 .section .hook_ky,"ax"
 jmp ky_pop                        /* (the stock instruction: call kq_pop,[d2,d3,a2,a3],28) */

 .section .hook_of,"ax"
 jmp h_again                       /* (the stock instructions: mov PWR_KEPT,d0; movhu d0,(12,sp)) */

 .section .hook_rs,"ax"
 call of_mark,[],4                 /* (the stock instruction: call kept_set,[],0, with d0 = 0) */

/* ------------------------------------------------------------------ the hold region (kept through the switch-over) */
 .section .hold,"ax"
/* h_live: the start-up task's live view call (from h_lv). */
h_live:
 clr d0
 call h_wait,[d2,d3,a2,a3],24
 call lv_start,[],4
 jmp lv_back
/* h_ov: USTART4's look at OVL_DONE (it comes back here every 2 ms until that is set). */
h_ov:
 mov 1,d0
 call h_wait,[d2,d3,a2,a3],24
 movbu (OVL_DONE),d0
 jmp ov_back
/* h_wait: `call h_wait,[d2,d3,a2,a3],24`, d0 = 1 at the last hook (h_ov): returns when this start need not wait any
 * more, at the latest HOLD_US after power-on or after HOLD_N passes. Never two callers at once: USTART4 waits for live
 * view (0x60215e42) before it gets to h_ov. A wait that ends without our code is H_GONE at h_lv. The start's event is
 * certain only at h_ov, which then waits no more and makes it H_DARK or H_OVER.
 * h_make is called only before there is a loader task, so before anything could write over the section-1 tail. A wait
 * that ended before section 6 was in gets its task at h_ov. */
h_wait:
 mov d0,d3
 mov HOLD_N,d2
1:
 mov (h_st + UNC),d0
 btst H_LOADER,d0
 bne 2f
 call h_make,[d2,d3,a2,a3],32
2:
 mov (h_st + UNC),d0
 btst H_OVER,d0
 bne 9f
 btst H_GONE + H_DARK,d0
 bne 7f
 mov (OK_PIN),d0
 btst OK_BIT,d0
 beq 8f
 mov KEY_CARD,d0
 call key_state,[d2,d3,a2,a3],24
 cmp 0,d0
 beq 3f
 mov 1,d0                          /* no card */
 mov d0,(ky_empty + UNC)
 bra 7f
3:
 mov (USCLK),d0                    /* counts down from 0x7fffffff */
 cmp 0x7fffffff - HOLD_US,d0
 blt 7f
 mov 10,d0
 call sdl_dly_tsk,[d2,a2,a3],16
 add -1,d2
 bne 1b
7:
 bset H_GONE,(h_st + UNC)
 cmp 0,d3
 beq 9f
 mov (h_st + UNC),d0
 btst H_DARK,d0
 bne 9f                            /* (h_ov comes by every 2 ms) */
 call ev_get,[],0
 cmp EV_CARD,d0
 beq 71f
 cmp EV_COLD,d0
 bne 8f
71:
 mov 1,d0                          /* first: a switch-on from here on waits in ky_wait for what this decides */
 mov d0,(ky_dark + UNC)
 call sw_on,[],4
 cmp 0,d0
 bne 8f
 bset H_DARK,(h_st + UNC)
 bra 9f
8:
 bset H_OVER,(h_st + UNC)
9:
 ret [d2,d3,a2,a3],24
/* ky_hold: the key task has taken an entry (from ky_pop): (5,sp) the port group, (8,sp) its new value. */
ky_hold:
 movbu (8,sp),d0
 movbu (5,sp),d1
 call ky_wait,[d2,d3,a2,a3],24
 clr d0
 jmp ky_back
/* ky_wait: `call ky_wait,[d2,d3,a2,a3],24`, d0 = the value, d1 = the group. If a key that starts the camera goes on with
 * this change, returns when our code is in or this start is stock: after HOLD_N passes, or at once if no card was in
 * before the change (the app has not been told of one, so nothing mounts it). */
ky_wait:
 cmp 0,d1
 bne 9f
 movbu (KP_OLD),d3
 not d0
 and d3,d0                         /* the keys that go on now: one that stays on, such as a lever, is no switch-on */
 btst KP_START,d0
 beq 9f
 mov HOLD_N,d2
1:
 mov (h_st + UNC),d0
 btst H_OVER,d0
 bne 9f                            /* our code is in, or this card has none */
 btst KP_CARD,d3
 bne 8f                            /* no card */
 mov 10,d0
 call sdl_dly_tsk,[d2,a2,a3],16
 add -1,d2
 bne 1b
8:
 bset H_OVER,(h_st + UNC)
9:
 ret [d2,d3,a2,a3],24
/* h_again: the power-off (0x60066827) is about to be taken back: a key came on before the power was cut. Restarts the
 * camera if this start is over without our code (once our code is in, this hook is gone), its slot was empty and a card
 * is in now: the next start finds the card. Only for a key that also starts the camera (a2). One restart per card put in.
 * Everything is saved by here, as for the power cut, and the card driver is told the same way. Keeps d2 and a2.
 * The mark is safe in the kept word: stock's flash guard (0x600217b4) leaves a word in the same registers through the
 * same restart, and nothing in the boot program writes this one. */
h_again:
 mov (h_st + UNC),d0
 btst H_OVER,d0
 beq 9f                            /* still waiting for a card (H_DARK) */
 mov (ky_empty + UNC),d0
 cmp 0,d0
 beq 9f
 mov KEY_CARD,d0
 call key_state,[d2,d3,a2,a3],24
 cmp 0,d0
 bne 9f
 mov a2,d0
 cmp EV_POWER,d0
 beq 1f
 cmp EV_CARD,d0
 beq 1f
 cmp EV_3,d0
 beq 1f
 cmp EV_2,d0
 bne 9f                            /* (stock cuts the power for EV_7) */
1:
 call card_off,[d2,d3],12
 mov CARD_REST,d0
 call sdl_dly_tsk,[d2,a2,a3],16
 mov a2,d0
 or AGAIN,d0
 call kept_set,[],0
 call restart,[],4                 /* never comes back */
9:
 mov PWR_KEPT,d0
 movhu d0,(12,sp)
 jmp of_back
 .balign 4
h_st:
 .long 0
h_end:

/* ------------------------------------------------------------------ section-1 tail: read and run only */
.ifdef EMU
 .section .hook_fe,"ax"
 jmp sl_fe
.endif
 .section .ext1,"ax"
h_lv:
 mov 4,d0
 call wait_section,[d2],8
 jmp h_live
/* ev_first: 0x60219e0f reads the start's event and looks at the power switch. EV_CARD and EV_COLD go straight to its
 * battery check and mount request, also with the switch off: the camera may be switched on later in the same start.
 * A start stock will not mount the card early for is not held. Uses d2, as 0x60219e0f does. */
ev_first:
 call ev_get,[],0
 cmp EV_CARD,d0
 beq 8f
 cmp EV_COLD,d0
 beq 8f
 mov d0,d2
 cmp EV_POWER,d2
 beq 3f
 cmp EV_3,d2
 beq 3f
 cmp EV_2,d2
 beq 3f
 cmp EV_7,d2
 bne 4f
3:
 call sw_on,[],4
 cmp 0,d0
 bne 9f
4:
 bset H_OVER,(h_st + UNC)          /* in one step: other tasks write this word too */
9:
 mov d2,d0
 jmp ev_back
8:
 jmp ev_mount
/* of_mark: `call of_mark,[],4`: the start's event has been found. After h_again's restart it is the key h_again saw. Then
 * clears the kept word, as stock does here. */
of_mark:
 mov (START_EVENT),d0
 cmp EV_RESET,d0
 bne 9f
 call kept_get,[],0
 mov d0,d1
 and 0xffff0000,d1                 /* not an address */
 cmp AGAIN,d1
 bne 9f
 exthu d0
 mov d0,(START_EVENT)
9:
 clr d0
 call kept_set,[],0
 ret [],4
/* ky_pop: the key task's next entry. Notes a card taken out (ky_empty). The key task runs from before section 4 is in,
 * so this looks at a word of its own. Its priority (44) goes before the loader's and nothing in here sleeps, so it is
 * never in here while the section-1 tail is written over. It sleeps only in ky_wait. */
ky_pop:
 call kq_pop,[d2,d3,a2,a3],28
 extbu d0
 cmp 0,d0
 bne 1f                            /* no entry */
 movbu (5,sp),d1                   /* the port group */
 cmp 0,d1
 bne 3f
 movbu (8,sp),d1                   /* its new value */
 btst KP_CARD,d1
 beq 3f
 mov 1,d1
 mov d1,(ky_empty + UNC)
3:
 mov (ky_dark + UNC),d1
 cmp 0,d1
 bne 2f
1:
 jmp ky_back
2:
 jmp ky_hold
/* h_make: `call h_make,[d2,d3,a2,a3],32`: the loader task, once section 6 (the heap) is in. */
h_make:
 movbu (READY),d0
 btst 0x20,d0
 beq 9f
 bset H_LOADER,(h_st + UNC)
 call sl_hook,[d2,d3,a2,a3],32
9:
 ret [d2,d3,a2,a3],32
.ifdef EMU
/* sl_fe: the emulator hook's trampoline: the hold's first step, then the call it replaced. */
sl_fe:
 add -20,sp                        /* (0) our call slot, (4..19) d0, d1, a0, a1 */
 mov d0,(4,sp)
 mov d1,(8,sp)
 mov a0,(12,sp)
 mov a1,(16,sp)
 mov (h_st + UNC),d0
 btst H_LOADER,d0
 bne 1f
 or H_LOADER,d0
 mov d0,(h_st + UNC)
 call sl_hook,[d2,d3,a2,a3],32
1:
 mov (4,sp),d0
 mov (8,sp),d1
 mov (12,sp),a0
 mov (16,sp),a1
 add 20,sp
 call trig,[d2,d3,a2,a3],36
 jmp trig_resume
.endif

/* sl_hook: `call sl_hook,[d2,d3,a2,a3],32`, once per power-on (H_LOADER): notes the time, makes the task. Local (4..12)
 * for the task call's arguments. Section 4 is in: h_wait runs there. */
sl_hook:
 NOW d0
 mov d0,(sl_t0)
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
 mov d0,(sl_tid)
 call sdl_task_start,[d2,d3,a2],16
9:
 ret [d2,d3,a2,a3],32

/* sl_task: the task SLOAD. Local: (0) call slot, (4..35) the header. d2 tries, a3 the file, a2 the body. */
sl_task:
 add -40,sp
 mov SL_SECTRIES,d2
1:
 mov (INWORD),d0
 and 0x3ff,d0
 cmp 0x3ff,d0
 beq 2f
 mov 10,d0
 call sdl_dly_tsk,[d2,a2,a3],16
 add -1,d2
 bne 1b
 jmp sl_end                        /* never all in: nothing */
2:
 NOW d0
 mov d0,(sl_t1)
 mov ST_CARD,d0
 mov d0,(sl_st)
 mov SL_TRIES,d2
 clr d3                            /* opens in a row with the card mounted before the open */
5:
 mov (h_st + UNC),d0
 btst H_DARK,d0
 bne 50f
 btst H_GONE,d0
 bne 54f                           /* live view is starting: h_ov decides first */
50:
 mov (sl_try),d0
 inc d0
 mov d0,(sl_try)
 inc d3
 movhu (CARD_IN),d0
 cmp 1,d0
 bne 52f
 movhu (MOUNTING),d0
 btst 1,d0
 bne 52f
 mov (DCF_STATE),d0
 btst DCF_IN,d0
 bne 53f
52:
 clr d3                            /* not mounted: this open does not count */
 mov (h_st + UNC),d0
 btst H_DARK,d0
 bne 54f                           /* and with no hold to end it can wait */
53:
 mov sl_path,a0
 mov sl_mode,a1
 call OS_FOPEN,[],4
 cmp 0,a0
 bne 6f
 cmp SL_NOFILE,d3
 bge 51f
 mov (h_st + UNC),d0
 btst H_DARK,d0
 bne 54f
 add -1,d2
 beq 51f
54:
 mov (h_st + UNC),d0
 btst H_OVER,d0
 bne 51f                           /* the start went on: this session is stock */
 mov 50,d0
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
sl_fin:                            /* every section in, the card looked at, our code not in: the hold ends */
 bset H_OVER,(h_st + UNC)
 mov 1000,d0                       /* and once the camera is up, the crops without our code */
 call sdl_dly_tsk,[d2,a2,a3],16
 call sl_crx,[d2,d3,a2,a3],24
sl_end:
 call sdl_ext_tsk,[a2],8
 ret [],40
sl_close:                          /* the file open, no block yet (sl_st says why) */
 mov a3,a0
 call OS_FCLOSE,[d2,a2,a3],16
 jmp sl_fin
sl_free:                           /* the file closed, the block taken (sl_st says why) */
 mov a2,a0
 call free,[],4
 clr d0
 mov d0,(sl_blk)
 jmp sl_fin

/* sl_crx (crop built-in, #204; review 2026-12-19, owner: "Yes, go ahead"): `call sl_crx,[d2,d3,a2,a3],24` once the
 * card was looked at, every section in, our code not in. Caduceus saves the crops (Image Aspect 5 = 5:4, 6 = XPan, 7 = 21:9) as the
 * camera's own setting; without our code (no card, no card files, the load refused) the
 * stock firmware does not know them. Then: Image Aspect to 4:3 (1, the camera's default) through the camera's own
 * setter, in a photo mode only (the switch byte, as fnl_el's fallback: #53, no setting writes while video live view
 * starts). */
 .set CR_A1, 0x629209c2            /* Image Aspect in the camera's settings (crop.s) */
 .set UI_PSW, 0xa32d9d0d           /* the photo / movie / S&Q switch byte, 2 = photo (as stock.inc) */
sl_crx:
 movbu (CR_A1),d0
 cmp 5,d0
 bcs 9f
 cmp 8,d0
 bcc 9f
 movbu (UI_PSW),d0
 cmp 2,d0
 bne 9f
 mov 269,d0
 mov 1,d1
 call ar_setv,[d2,a2],20
9:
 ret [d2,d3,a2,a3],24

 .balign 4
ky_dark:                           /* 1: ky_pop goes to ky_hold. Uncached only, as everything written in this tail */
 .long 0
ky_empty:                          /* 1: the card slot was empty in this start (h_wait, ky_pop). Uncached only */
 .long 0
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
sl_info:                           /* ABI 3, fixed address (the body gets it in a1) */
 .long 0x31444c53                  /* +0  'SLD1' */
sl_st:
 .long 0                           /* +4  state (ST_*) */
sl_t0:
 .long 0                           /* +8  microseconds since power-on: the task made */
sl_t1:
 .long 0                           /* +12 every section in */
sl_t2:
 .long 0                           /* +16 the file opened */
sl_t3:
 .long 0                           /* +20 the body checked, about to be called */
sl_try:
 .long 0                           /* +24 open tries */
sl_blk:
 .long 0                           /* +28 the body's address (0 none) */
sl_len:
 .long 0                           /* +32 the body's length */
sl_tid:
 .long 0                           /* +36 the task's id */
sl_body:
 .long 0                           /* +40 the body's own word (it writes what it likes; the probe: 'PRB1') */
sl_hst:
 .long h_st + UNC                  /* +44 the hold's word: the body writes the camera's code only under LOCK, while it is */
                                   /* H_LOADER alone or has H_DARK without H_OVER, and then sets H_OVER */
sl4_end:
