/* ------------------------------------------------------------------ per-film colour mix (feature/rgb-curves)
 * A 3 x 3 colour matrix of ours per COLOR / film, put into the camera's own colour matrix for COLOR jobs.
 * The matrix function 0x605147a2 (research/NOTES.md, "Colour matrix per film") builds the job's matrix from the
 * camera's base matrix (a filter's, a picture mode's), then 0x605144ef scales each row to sum 128 and writes the job's
 * nine values. .hook_mx takes that last call (0x6051485a): for a COLOR job (key 11, or 12 with no filter, as split
 * toning) of the development function split toning runs in (its caller 0x605196f6: photos and live view, camera-tested
 * with probe m1; the other caller 0x6051a6fb is left stock), when COLOR k has a mix, ours x the matrix so far (the
 * camera's own 3 x 3 multiply 0x60514290: ours acts on the camera's colours), then the camera's row scaling, so greys
 * stay grey. Nothing before the films are read at the first half-press (cv_ok), as split toning.
 * The mix (mockup C; #270: in Lightroom's steps): for each of red, green, blue (j) a hue h and a saturation s, -10..+10,
 * one step = 10 units of Lightroom's Calibration slider, in 6 of the 8 bytes each slot kept since test 1b (cv_ram slot
 * + 18: h R, s R, h G, s G, h B, s B). Hue moves color j toward the next one (R -> G -> B -> R: red toward yellow, green
 * toward cyan, blue toward purple), saturation makes it stronger. mx_mat makes ours from them: inv(S) . Sat . Hue . S,
 * with S the camera's light -> Lightroom's. All 0 = stock. research/sl-steps/color_mix.py is the model and makes the numbers
 * (mixnum.inc). Values from firmware up to v0.42 (-7..+7 of 8 / 256) go through mx_new once. */
 .include "mixnum.inc"            /* MX_MAX, MX_SHIFT, MX_HUE, MX_SAT, MX_MAPSH; the tables are in mixmat.inc */

.section .hook_mx,"ax"
 jmp mx_g                         /* stock 0x6051485a: call 0x605144ef,[d2,d3,a2,a3],20. mx_g (editor.s): mx_go once section 6 is in */

.section .ext16,"ax"                /* Channel Swap: mx_go moved from the full .ext12, with the Channel Swap (swaprow.s) */
/* mx_go <- .hook_mx, in the matrix function's frame F (84: (84,F) its return address, (96,F) the request R for the
 * caller 0x605196f6); d3 the key, a2 the matrix so far, a0 = d2 = F + 48 the output. Ends as the stock call, then
 * MX_BACK with d2, d3 as they came (the rest of the function uses them). Our frame: movm 16 B, then 32: (0) call slot,
 * (4..21) our matrix, (24) the matrix so far, (28) the free work matrix. Uses d0, d1, a0, a1, MDR. */
 .set MXF, 48                     /* (x, F) = (x + MXF, sp) */
mx_go:
 movm [d2,d3,a2,a3],(sp)
 add -32,sp
 mov a2,(24,sp)
 movbu (cv_ok),d0                 /* nothing before the films are read (first half-press) */
 cmp 0,d0
 beq 80f
 mov (84 + MXF,sp),d0             /* the development function split toning runs in */
 cmp MX_RET,d0
 bne 80f
 cmp 11,d3
 beq 1f
 cmp 12,d3
 bne 80f
 mov (96 + MXF,sp),a0             /* 12: only with no filter (as split toning) */
 movbu (1731,a0),d0
 cmp 0,d0
 bne 80f
1:
 call mx_photo,[],0               /* mix test 2 (owner: "Photos only"): video (recording, its live view) stays stock */
 mov d0,(8,sp)                    /* a photo mode (the matrix goes here at 8) */
 mov (96 + MXF,sp),a1             /* its request R */
 call jp_req,[d2,d3],12           /* #301: the photo's own slot */
 cmp SLOT_END,d0
 bcs 2f
 mov SLOT_END,d0
2:
 mov d0,(28,sp)                   /* the slot, SLOT_END = none */
 mov (8,sp),d1
 cmp 0,d1
 bne 2f
 add LV_VIDEO,d0
2:
 mov (108 + MXF,sp),a0            /* live look: the development function's (24,sp) is its context C + 12 */
 add -12,a0
 mov (96 + MXF,sp),a1             /* its request R */
 call lv_ref,[d2,d3,a2,a3],28
 mov (8,sp),d0
 cmp 0,d0
 beq 80f                          /* video: no mix */
 mov (28,sp),d0
 cmp SLOT_END,d0
 bcc 80f
 call mx_lk,[],4                  /* a0 = COLOR k's six values */
 mov a0,a1
 clr d0
 mov 6,d1
3:
 movbu (a0),d2
 or d2,d0
 inc a0
 add -1,d1
 bne 3b
 movbu (6,a1),d1                  /* swap-row: the flags' swap (bits 3..5 while bit 7 is set) counts too */
 btst 0x80,d1
 beq 4f
 and 0x38,d1
 or d1,d0
4:
 cmp 0,d0
 beq 80f                          /* no mix, no swap: stock */
 mov a1,a3
 mov a1,a0
 mov sp,a1
 add 4,a1
 call mx_mat,[d2,d3,a2,a3],128
 mov a3,a1
 movbu (6,a1),d1                  /* swap-row: ours = Mix x P (the swap first) */
 call sw_of,[],0
 cmp 0,d0
 beq 5f
 mov sp,a0
 add 4,a0
 cmp 6,d0                         /* black and white (6): every row of ours = w x ours, so R = G = B (sw_bw) */
 bcs 6f
 movbu (-17,a1),d1                /* its filter byte: the slot's +1 (a1 = +18) */
 call sw_flt,[],0
 mov d1,d0
 mov sp,a0
 add 4,a0
 call sw_bw,[d2,d3,a2,a3],36
 bra 5f
6:
 call sw_perm,[d2,d3,a2,a3],56
5:
 mov sp,a0                        /* the free work matrix of the function: F + 8, or F + 28 when the matrix so far */
 mov a0,d0                        /* is there */
 add MXF + 8,d0
 mov (24,sp),d1
 cmp d0,d1
 bne 8f
 add 20,d0
8:
 mov d0,(28,sp)
 mov d0,a0                        /* ours x the matrix so far (ours acts on the camera's colours) */
 mov sp,a1
 add 4,a1
 mov (24,sp),d0
 call mx_mul,[d2,d3,a2,a3],116
 mov (28,sp),d0
 mov d0,(24,sp)
 mov (mx_n),d0
 inc d0
 mov d0,(mx_n)
80:
 mov sp,a0                        /* the stock call: a0 = F + 48, a1 = the matrix */
 add MXF + 48,a0
 mov (24,sp),a1
 call mx_row,[d2,d3,a2,a3],20
 add 32,sp
 movm (sp),[d2,d3,a2,a3]
 jmp MX_BACK
.section .ext15,"ax"

/* mx_mat: `call mx_mat,[d2,d3,a2,a3],128`, a0 = a mix's six values (s8, -MX_MAX..MX_MAX), a1 = the 3 x 3 (s16, rows, 256 =
 * 1.0) it makes: color_mix.py matrix(), bit for bit. In steps of 1 << MX_SHIFT: change = (Sat . Hue) - 1, then change . S,
 * then inv(S) . change, each diagonal making its row 256. All on the stack: more than one CPU runs the image task.
 * Locals (4), (40), (76): 3 x 3 s32. Uses d0, d1, a0, a1, MDR. */
mx_mat:
 mov a0,a2
 mov a1,a3
 inc a0
 mov sp,a1
 add 4,a1
 mov -MX_SAT,d0
 mov d0,d1
 call mx_part,[d2,d3,a2],24
 mov a2,a0
 mov sp,a1
 add 40,a1
 mov MX_HUE,d0
 mov -MX_HUE,d1
 call mx_part,[d2,d3,a2],24
 mov sp,a0
 mov a0,a1
 mov a0,d0
 add 4,a0
 add 40,a1
 add 76,d0
 mov MX_SHIFT,d1
 call mx_times,[d2,d3,a2],28
 .irp o, 0, 16, 32
 mov (76 + \o,sp),d0
 add -(1 << MX_SHIFT),d0
 mov d0,(76 + \o,sp)
 .endr
 mov sp,a0
 mov a0,d0
 add 76,a0
 add 4,d0
 mov mx_scene,a1
 mov MX_SHIFT,d1
 call mx_times,[d2,d3,a2],28
 mov sp,a1
 mov a1,d0
 add 4,a1
 add 40,d0
 mov mx_back,a0
 mov 2 * MX_SHIFT - 8,d1
 call mx_times,[d2,d3,a2],28
 .macro MXROW i, a, b             /* row i: its two others as they are, its diagonal 256 - both */
 mov (40 + 12 * \i + 4 * \a,sp),d0
 movhu d0,(6 * \i + 2 * \a,a3)
 mov (40 + 12 * \i + 4 * \b,sp),d1
 movhu d1,(6 * \i + 2 * \b,a3)
 add d1,d0
 mov 256,d1
 sub d0,d1
 movhu d1,(8 * \i,a3)
 .endm
 MXROW 0, 1, 2
 MXROW 1, 0, 2
 MXROW 2, 0, 1
 ret [d2,d3,a2,a3],128

/* mx_part: `call mx_part,[d2,d3,a2],24`, a0 = every second of three values (s8), a1 = the 3 x 3 (s32) whose column j moves
 * color j by d0 x its value into the next one and by d1 x it into the one before; each row sums to 1 << MX_SHIFT.
 * Locals (4) d0, (8) d1. Uses d0, d1, a0, MDR. */
mx_part:
 mov d0,(4,sp)
 mov d1,(8,sp)
 mov mx_po,a2
 mov 3,d3
1:
 movbu (a0),d0
 extb d0
 mov d0,d2
 mov (4,sp),d1
 mul d1,d0
 movbu (a2),d1
 mov d0,(d1,a1)
 mov (8,sp),d1
 mul d1,d2
 movbu (1,a2),d1
 mov d2,(d1,a1)
 add 2,a0
 add 2,a2
 add -1,d3
 bne 1b
 .macro MXDIAG d, a, b
 mov 1 << MX_SHIFT,d1
 mov (\a,a1),d0
 sub d0,d1
 mov (\b,a1),d0
 sub d0,d1
 mov d1,(\d,a1)
 .endm
 MXDIAG 0, 4, 8
 MXDIAG 16, 12, 20
 MXDIAG 32, 24, 28
 ret [d2,d3,a2],24

/* mx_times: `call mx_times,[d2,d3,a2],28`, a0 x a1 (3 x 3, s32, rows) >> d1 -> d0, which is neither of them. Rounded to
 * the nearest for the last step's shift, down for MX_SHIFT (as the model). Locals (4) the shift, (8) the rounding, (12)
 * rows left. Uses d0, d1, a0, a1, MDR. */
mx_times:
 mov d0,a2
 mov d1,(4,sp)
 clr d0
 cmp MX_SHIFT,d1
 beq 1f
 mov 1 << (2 * MX_SHIFT - 9),d0
1:
 mov d0,(8,sp)
 mov 3,d0
2:
 mov d0,(12,sp)
 mov 3,d3
3:
 mov (8,sp),d2
 .irp k, 0, 1, 2
 mov (4 * \k,a0),d0
 mov (12 * \k,a1),d1
 mul d1,d0
 add d0,d2
 .endr
 mov (4,sp),d0
 asr d0,d2
 mov d2,(a2)
 add 4,a2
 add 4,a1
 add -1,d3
 bne 3b
 add -12,a1
 add 12,a0
 mov (12,sp),d0
 add -1,d0
 bne 2b
 ret [d2,d3,a2],28

/* mx_new: `call mx_new,[d2,d3,a2,a3],28`, a0 = a mix's six values (s8) from firmware up to v0.42 or a CURVES.BIN v1 / v2 ->
 * the nearest in today's steps, in place: color_mix.py mapped(), cut to -MX_MAX..MX_MAX. Local (4) the old ones. Uses d0, d1,
 * a0, a1, MDR. */
mx_new:
 mov a0,a3
 mov sp,a1
 add 4,a1
 mov 6,d1
1:
 movbu (a0),d0
 movbu d0,(a1)
 inc a0
 inc a1
 add -1,d1
 bne 1b
 mov mx_map,a2
 mov 6,d3
2:
 mov 1 << (MX_MAPSH - 1),d2
 .irp i, 0, 1, 2, 3, 4, 5
 movhu (2 * \i,a2),d0
 exth d0
 movbu (4 + \i,sp),d1
 extb d1
 mul d1,d0
 add d0,d2
 .endr
 mov d2,d0
 asr MX_MAPSH,d0
 call mx_cl,[],0
 movbu d0,(a3)
 inc a3
 add 12,a2
 add -1,d3
 bne 2b
 ret [d2,d3,a2,a3],28

mx_po:                            /* mx_part: color j's two places in the 3 x 3, its next row's and the one before's */
 .byte 12, 24, 28, 4, 8, 20
 .balign 4
 .include "mixmat.inc"            /* mx_scene, mx_back (s32), mx_map (s16) */

.section .ext12,"ax"

/* mx_photo: `call mx_photo,[],0` -> d0 1 in a photo mode (owner, mix test 1's clip: the mix and the curves are for
 * photos only): the mode's code 1..5 / 53..56 / 63 (C5, #116), or, while it is 0 (power-on, or the movie / S&Q position in om-emu),
 * the photo / movie / S&Q switch 0xa32d9d0d = 2. ss_photo's test (camera-tested, custom modes) without its diagnostic
 * write, so the image task only reads. Uses d0, a0. */
mx_photo:
 mov (rc_in),a0
 cmp 0,a0
 beq 3f
 movbu (24,a0),d0
 cmp 0,d0
 beq 3f
 cmp 6,d0
 bcs 1f
 cmp 53,d0
 bcs 8f
 cmp 58,d0
 bcs 1f
 cmp 63,d0                        /* #116: C5's code (MC_C5) */
 bne 8f
1:
 mov 1,d0
 ret [],0
3:
 movbu (UI_PSW),d0
 cmp 2,d0
 beq 1b
8:
 clr d0
 ret [],0

/* mx_lk: `call mx_lk,[],4`, d0 = k -> a0 = live[k]'s six values. mx_zk: `call mx_zk,[d2],8`, d0 = k: COLOR k's
 * mix off (the Mix page's reset, e_rst). Use d0, d1, a0, MDR. */
mx_lk:
 call cv_lk,[],0
 add 18,a0
 ret [],4
mx_zk:
 jmp ck_mzk                       /* v0.30 test 9: zero, or with CURVES.BIN the film's built-in */

 .balign 4
mx_n:                             /* matrices put in (a count, for om-emu) */
 .long 0

/* ------------------------------------------------------------------ live look (2026-11-18, feature/live-look-refresh)
 * The camera rebuilds a job's tone tables only when the job's context C asks for it (C+60, a mask per pass): the RGB
 * gamma stage 0x60516ad9 copies the picture mode's curve into O+1252.. (mask 0x2230001e), the luminance LUT 0x60518db2
 * (0x4134063e), the tone curve 0x60518fa4 (0x3024ae). Split toning, Tone Balance and the RGB curves (st_run) and
 * Blacks / Whites (tone) work on those tables, so live view showed a change of ours only when the camera rebuilt them
 * itself (a half-press, AF, its own tone settings). om-emu, the development function 0x605196b4 on a fake live-view
 * job: after a change, a pass with C+60 0 keeps the old tables (~3k instructions); with bit 3 (8, in all three masks)
 * it copies, bends and builds them anew (~50k). lv_ref sets that bit once per change and output, as the camera's own
 * tone settings do.
 * `call lv_ref,[d2,d3,a2,a3],28` from mx_go after its gates (section 6 in, the films read, the development function
 * 0x605196b4's call, a COLOR job), a0 = the context C, a1 = the request R, d0 = the photo's or active slot (SLOT_END none),
 * + LV_VIDEO outside the photo modes: only Blacks / Whites counts there, as only that changes video's tables. A
 * fingerprint of k and COLOR k's tone inputs (gs_look: Tone Balance, split toning, the curves, not the mix; Blacks /
 * Whites) is kept per output O (C+12) in lv_tab. When it differs from O's last one, or O is not in the table, C+60 |=
 * LV_TONE. The look also goes to this CPU's record for gs_c (livetone.s), O last. Still development
 * (R+14 0x1000) builds fresh: left alone. Locals (4) k, (8) the record.
 * Uses d0, d1, a0, a1. Stores: C+60, the record, lv_tab, lv_rr, lv_n. */
 .set LV_TONE, 8
 .set LV_VIDEO, 32                /* above every slot number */
 .set LV_UNC, 0x40000000          /* + this = the uncached alias: lv_tab, lv_rr, lv_n (livetone.s) are every CPU's */
 .set LV_N, 8                     /* outputs kept, a power of 2 */
 .macro LVH                       /* d2 = the fingerprint with d0 in it; each step one to one. Uses d3 */
 xor d0,d2
 mov 0x9e3779b1,d3
 mul d3,d2
 mov d2,d3
 lsr 15,d3
 xor d3,d2
 .endm
lv_ref:
 mov a0,a3                        /* a3 = C */
 movhu (14,a1),d1
 cmp 0x1000,d1
 beq 9f
 mov d0,(4,sp)
 mov (0x8050),d1                  /* this CPU's record (livetone.s) */
 and 3,d1
 asl 7,d1
 add gs_hd + 64,d1
 mov d1,a1
 clr d1
 mov d1,(a1)                      /* no look known for gs_c until it is whole */
 PVAL 9f                          /* a2 = P (uses d3, a2) */
 mov a1,(8,sp)
 btst LV_VIDEO,d0
 beq 1f
 mov d0,d2                        /* video: the COLOR and its Blacks / Whites (bits 0..15, so k above them) */
 asl 16,d2
 add -LV_VIDEO,d0
 mov d0,(4,sp)
 cmp SLOT_END,d0
 beq 3f
 clr d0
 mov d0,(8,sp)
 bra 2f
1:
 mov 1,d2
 cmp SLOT_END,d0
 beq 3f                           /* not COLOR 1-4: nothing of ours */
 add 8,a1
 call gs_look,[d2,d3,a2,a3],20
 mov (8,sp),a1
 mov d0,(4,a1)
 mov (4,sp),d2                    /* which COLOR, its look, Blacks / Whites (slot +47 / +48) */
 add 2,d2
 asl 8,d2                         /* the first word's free byte: no look cancels k */
 .irp o, 8, 12, 16, 20, 24, 28
 mov (\o,a1),d0
 LVH
 .endr
2:
 mov (4,sp),d0
 call slot_p,[],0
 mov (SLOT_BLACKS - 3,a0),d0
 lsr 24,d0
 mov (SLOT_WHITES,a0),d1
 and 0xff,d1
 asl 8,d1
 or d1,d0
 LVH
 mov (8,sp),a1
 cmp 0,a1
 beq 3f
 mov (12,a3),d0
 mov d0,(a1)
3:
 mov (12,a3),d3                   /* O */
 mov lv_tab + LV_UNC,a0
 mov LV_N,d1
4:
 mov (a0),d0
 cmp d3,d0
 beq 6f
 add 8,a0
 add -1,d1
 bne 4b
 movbu (lv_rr + LV_UNC),d0        /* an output not known: the next entry, round robin, and a build (a change may */
 mov d0,d1                        /* have been missed while it was out of the table) */
 inc d1
 and LV_N - 1,d1
 movbu d1,(lv_rr + LV_UNC)
 asl 3,d0
 mov lv_tab + LV_UNC,a0
 add d0,a0
 mov d3,(a0)
 bra 7f
6:
 mov (4,a0),d0
 cmp d2,d0
 beq 9f
7:
 mov d2,(4,a0)
 mov (60,a3),d0                   /* changed since O's last pass: this pass rebuilds O's tone tables */
 or LV_TONE,d0
 mov d0,(60,a3)
 mov (lv_n + LV_UNC),d0
 inc d0
 mov d0,(lv_n + LV_UNC)
9:
 ret [d2,d3,a2,a3],28

/* ------------------------------------------------------------------ the Mix page (mockup C, owner 2026-11-15)
 * Row MX_IT under the RGB row: the RGB page's machinery (rgbcurves.inc) with cv_on = 2. INFO = the colour (cv_c,
 * shared with the RGB page), the sub dial (event 0x9031) its hue (Hi, the right header slot under that dial's symbol,
 * label "Hue" in that colour), the main dial (0x9032) its strength (Sh, the left slot, "Sat"), as the camera's own page
 * pairs them (om-emu); hold OK = COLOR k's mix off. The picture is a wheel on the camera's color wheel view
 * (hvbars.s hv_mx) in thirds, with a dot per color: angle = the middle of its third + MX_DEG x hue, radius MXR + 4.9 x
 * strength. */
.section .ext12,"ax"
 .set MXR, 79                     /* keep in sync with rgbpics.py MX_R, MX_RS64 */
 .set MXRS64, 314                 /* a strength step, x 64 */

/* mx_case: the column's update switch for MX_IT: H&S's case (0x611d04e5) with our page marked on, and the word that asks
 * the display for the wheel's view (as the wheel's own case 0x611d1308) */
mx_case:
 mov 2,d0
 mov d0,(cv_on)
 mov (cv_gen),d0
 inc d0
 mov d0,(cv_gen)
 mov a3,a0
 mov a0,a1
 call HS_UPD,[],4
 mov (8,sp),a0
 mov 1,d0
 mov d0,(268,a0)
 jmp WH_END

/* lc_mx: the column's left-cell switch for MX_IT (our "Mix" cell) */
lc_mx:
 mov (20,sp),a3
 mov 1,d0
 add d1,a3
 movbu d0,(a3)
 inc4 a3
 mov mx_l1,a1
 mov 1,d1
 mov a3,(4,sp)
 mov (36,sp),a0
 clr d0
 call LC_PICK,[d2,d3,a2,a3],24
 jmp LC_DONE
 .balign 4
mx_l1:
 .long 0
 .short 3, CVI_MXC
 .long LABEL_TAIL

/* mx_star: the column's "row changed?" switch for MX_IT (as ck_star's other callers): d2 = 1 when COLOR k has no mix */
mx_star:
 mov 1,d2
 mov (12,sp),d0
 add -1,d0
 cmp 4,d0
 bcc 9f
 call fe_k4,[],12                 /* #203: its slot, a film's 4 */
 mov 1,d1                         /* v0.30 test 9: the mix against the film's built-in (off without CURVES.BIN) */
 call ck_star,[d3,a2,a3],16
9:
 jmp STAR_END

/* mx_val: (jumped to from cv_val, its frame `ret [d2,d3],12`) d1 = the slot (0 Hi, 1 Mid, 2 Sh), d2 = k -> d0 = the
 * Mix page's value: Hi (the right slot) = the chosen colour's hue, Sh (the left slot) = its strength, Mid = CV_MIDV.
 * As the camera's own page (om-emu): the sub dial (event 0x9031) changes Hi, the right value, the main dial (0x9032)
 * Sh, the left one, each under its dial's symbol; mx_ev uses the same pairing.
 * Stock knows -7..+7 here and draws a digit again only when its number changes. So a changed value never gets the
 * number last given: 8 after 7 is named 6. Only the sign is taken from it, cv_ic draws the digit from mx_hd. */
mx_val:
 cmp 1,d1
 bne 1f
 mov CV_MIDV,d0
 ret [d2,d3],12
1:
 mov d2,d0
 mov d1,d3
 call mx_lk,[],4
 movbu (cv_c),d0
 asl 1,d0
 add d0,a0
 cmp 0,d3
 beq 2f
 inc a0                           /* Sh: the strength (Hi: the hue) */
2:
 movbu (a0),d0
 extb d0
 mov mx_hd,a0                     /* as at the last read: as named then */
 add d3,a0
 movbu (a0),d1
 extb d1
 cmp d0,d1
 beq 7f
 movbu d0,(a0)
 movbu (1,a0),d1
 extb d1
 cmp -7,d0
 bge 3f
 mov -7,d0
3:
 cmp 7,d0
 ble 4f
 mov 7,d0
4:
 cmp d0,d1
 bne 6f
 add -1,d0                        /* named so already: one less, or one more below 2 */
 cmp 1,d1
 bgt 6f
 add 2,d0
 cmp 1,d1
 beq 6f
 cmp -1,d1
 bne 6f
 add -2,d0                        /* -1: -2, as 0 has no minus sign */
6:
 movbu d0,(1,a0)
 mov a0,d2
 call mx_wd,[a2],8
 mov d2,a0
7:
 movbu (1,a0),d0
 extb d0
 ret [d2,d3],12

/* mx_wd: `call mx_wd,[a2],8`: the header's two digit objects get boxes as wide as their pictures: HD_TENW for "10" on
 * the Mix page, else the stock HD_DIGW. Stock takes an object's box before it looks the picture up, so this runs when a
 * value changes (mx_val) and at each header object's draw (cv_ic; the digits come after the dials, names and signs).
 * mx_box is the header's container, 0 until the Mix page has drawn it and again once another page has. Uses d1, a0, MDR. */
 .macro MX_WD1 kid, val
 mov (HD_KIDS + 4 * \kid,a2),a0
 cmp 0,a0
 beq 98f
 mov (a0),d1
 cmp CV_OBVT,d1
 bne 98f
 movhu (6,a0),d1
 cmp HD_ID0 + \kid,d1
 bne 98f
 mov (cv_on),d1
 cmp 2,d1
 bne 96f
 movbu (\val),d1
 extb d1
 cmp MX_MAX,d1
 beq 95f
 cmp -MX_MAX,d1
 bne 96f
95:
 mov HD_TENW,d1
 bra 97f
96:
 mov HD_DIGW,d1
97:
 movhu d1,(12,a0)
98:
 .endm
mx_wd:
 mov (mx_box),a2
 cmp 0,a2
 beq 9f
 mov (a2),d1
 cmp HD_VT,d1
 bne 9f
 MX_WD1 3, mx_hd + 2
 MX_WD1 11, mx_hd
 mov (cv_on),d1
 cmp 2,d1
 beq 9f
 mov 0,a0
 mov a0,(mx_box)
9:
 ret [a2],8

/* What mx_val named for the right slot (Hi, +0) and the left one (Sh, +2): the value, then the number it gave stock. */
 .balign 4
mx_hd:
 .space 4
mx_box:
 .long 0
mx_gl:                            /* cv_ic: a digit's picture between its two lookups: 0 none, 1 "10", else its id */
 .long 0

/* mx_ev: (jumped to from cv_ev on the Mix page, its frame; d0 the event, d3 the dials' clicks, -CV_CLK..CV_CLK): the
 * front dial (0x9031) the hue (- clicks: the dot goes round the way the color wheel's cursor does), the rear dial
 * (0x9032) the strength (- clicks, as the RGB page's offset), -MX_MAX..+MX_MAX, then cv_dty (saved at the next
 * half-press, drawn again) -> cv_ev80; other events -> cv_ev5. */
mx_ev:
 cmp 0x9031,d0
 beq 1f
 cmp 0x9032,d0
 beq 2f
 jmp cv_ev5
1:
 mov (cv_k),d0
 call mx_lk,[],4
 movbu (cv_c),d0
 asl 1,d0
 add d0,a0
 movbu (a0),d2
 extb d2
 sub d3,d2
 bra 3f
2:
 mov (cv_k),d0
 call mx_lk,[],4
 movbu (cv_c),d0
 asl 1,d0
 add d0,a0
 inc a0
 movbu (a0),d2
 extb d2
 sub d3,d2
3:
 cmp -MX_MAX,d2
 bge 4f
 mov -MX_MAX,d2
4:
 cmp MX_MAX,d2
 ble 5f
 mov MX_MAX,d2
5:
 movbu d2,(a0)
 mov 2,d1                         /* v0.30 test 9: the mix is the user's own now */
 call ck_own,[d2,d3,a2,a3],20
 call cv_dty,[d2,d3,a2,a3],20
 jmp cv_ev80

/* cv_zx: `call cv_zx,[d2],8`, d0 = k: the open page's reset: the Mix page -> mx_zk; the Tone, Red, Green and
 * Blue pages -> the five tone points' Blacks / Whites and the RGB curves together (Sh / Mid / Hi: cv_sv, b5_df) */
cv_zx:
 mov (cv_on),d1
 cmp 2,d1
 bne 1f
 call mx_zk,[d2],8
 ret [d2],8
1:
 mov d0,d2
 call cv_zk,[d2],8
 mov d2,d0
 jmp b5_zk

/* mx_pub: `call mx_pub,[d2,d3,a2,a3],20` (cv_pu, on the Mix row, before the display update): each color's dot, from the
 * wheel's center (y up), and the chosen color -> hv_mxs, which CPU 1 reads (hv_mx). Uses d0, d1, a0, a1, MDR. */
mx_pub:
 mov (cv_k),d0
 cmp FL_FSLOT + 1,d0
 bcs 1f
 clr d0
1:
 call mx_lk,[],4
 mov a0,a2
 mov hv_mxs + 8 + HV_UC,a3
 clr d3                           /* j */
2:
 movbu (1,a2),d0                  /* strength -> the radius */
 extb d0
 call mx_cl,[],0
 mov MXRS64,d1
 mul d1,d0
 add 32,d0                        /* to the nearest pixel, so the lowest and highest are as far from 0 */
 asr 6,d0
 add MXR,d0
 mov d0,d2
 movbu (a2),d0                    /* hue -> the angle's entry j x 21 + 10 + h */
 extb d0
 call mx_cl,[],0
 add MX_MAX,d0
 mov d0,a1
 mov d3,d0
 mov 2 * MX_MAX + 1,d1
 mul d1,d0
 mov a1,d1
 add d1,d0
 add d0,d0
 mov d0,a1
 mov mx_ux,a0
 add a1,a0
 movhu (a0),d0
 exth d0
 mul d2,d0
 add 512,d0
 asr 10,d0
 mov d0,(a3)
 mov mx_uy,a0
 add a1,a0
 movhu (a0),d0
 exth d0
 mul d2,d0
 add 512,d0
 asr 10,d0
 mov d0,(4,a3)
 add 8,a3
 add 2,a2
 inc d3
 cmp 3,d3
 bcs 2b
 movbu (cv_c),d0
 mov d0,(hv_mxs + 4 + HV_UC)
 mov 1,d0
 mov d0,(hv_mxs + HV_UC)
 ret [d2,d3,a2,a3],20

/* mx_cl: `call mx_cl,[],0`: d0 clamped to -MX_MAX..+MX_MAX */
mx_cl:
 cmp -MX_MAX,d0
 bge 1f
 mov -MX_MAX,d0
1:
 cmp MX_MAX,d0
 ble 2f
 mov MX_MAX,d0
2:
 ret [],0

 .balign 4
 .include "mixtab.inc"            /* mx_ux / mx_uy (each colour's direction for hue -10..+10, x 1024, y up): firmware/rgbpics.py */
 .balign 4
 .include "rgbpics2.inc"          /* the Mix page's pictures ("Sat", "Hue", the "Mix" cell; rgbpics.py, cv_ent) */
 .balign 4
.section .ext12,"ax"
