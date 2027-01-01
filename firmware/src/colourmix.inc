/* ------------------------------------------------------------------ per-film colour mix (feature/rgb-curves)
 * A 3 x 3 colour matrix of ours per COLOR / film, put into the camera's own colour matrix for COLOR jobs.
 * The matrix function 0x605147a2 (research/NOTES.md, "Colour matrix per film") builds the job's matrix from the
 * camera's base matrix (a filter's, a picture mode's), then 0x605144ef scales each row to sum 128 and writes the job's
 * nine values. .hook_mx takes that last call (0x6051485a): for a COLOR job (key 11, or 12 with no filter, as split
 * toning) of the development function split toning runs in (its caller 0x605196f6: photos and live view, camera-tested
 * with probe m1; the other caller 0x6051a6fb is left stock), when COLOR k has a mix, ours x the matrix so far (the
 * camera's own 3 x 3 multiply 0x60514290: ours acts on the camera's colours), then the camera's row scaling, so greys
 * stay grey. Nothing before the films are read at the first half-press (cv_ok), as split toning.
 * The mix (owner's choice, mockup C, 2026-11-15): for each of red, green, blue (j) a hue h and a strength s, -7..+7,
 * in the 8 bytes each slot kept since test 1b (cv_ram slot + 18: h R, s R, h G, s G, h B, s B, then 2 bytes 0). Hue
 * moves colour j toward the next one (R -> G -> B -> R: red toward yellow, green toward cyan, blue toward purple),
 * strength makes it stronger: column j of ours gets M[next][j] = u (h - s), M[prev][j] = u (-h - s), u = MX_UNIT / 256;
 * each diagonal makes its row 256. All 0 = stock (research/colourmix/model.py is the model). */
 .set MX_UNIT, 8                  /* one step = 8 / 256 (~3 %) */
 .if MX_UNIT - 8
 .error "mx_go multiplies by 8 with asl 3"
 .endif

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
 mov KEY_COLOR_PROFILE,d0         /* effective COLOR profile number (as st_run) */
 clr d1
 mov 0,a0
 call getter,[d2,d3],12
 call fe_slot,[],0                /* #203: a film's Extras in slot 4 */
 cmp FL_FSLOT + 1,d0
 bcs 2f
 mov FL_FSLOT + 1,d0
2:
 mov d0,(28,sp)                   /* the slot, 5 = none */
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
 cmp FL_FSLOT + 1,d0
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
 movbu (a1),d0                    /* red: M[G][R] (+6), M[B][R] (+12) */
 extb d0
 movbu (1,a1),d1
 extb d1
 mov d0,d2
 sub d1,d2
 asl 3,d2
 movhu d2,(4 + 6,sp)
 mov d0,d2
 add d1,d2
 not d2
 inc d2
 asl 3,d2
 movhu d2,(4 + 12,sp)
 movbu (2,a1),d0                  /* green: M[B][G] (+14), M[R][G] (+2) */
 extb d0
 movbu (3,a1),d1
 extb d1
 mov d0,d2
 sub d1,d2
 asl 3,d2
 movhu d2,(4 + 14,sp)
 mov d0,d2
 add d1,d2
 not d2
 inc d2
 asl 3,d2
 movhu d2,(4 + 2,sp)
 movbu (4,a1),d0                  /* blue: M[R][B] (+4), M[G][B] (+10) */
 extb d0
 movbu (5,a1),d1
 extb d1
 mov d0,d2
 sub d1,d2
 asl 3,d2
 movhu d2,(4 + 4,sp)
 mov d0,d2
 add d1,d2
 not d2
 inc d2
 asl 3,d2
 movhu d2,(4 + 10,sp)
 movhu (4 + 2,sp),d0              /* the diagonals: each row 256 */
 exth d0
 movhu (4 + 4,sp),d1
 exth d1
 add d1,d0
 mov 256,d2
 sub d0,d2
 movhu d2,(4,sp)
 movhu (4 + 6,sp),d0
 exth d0
 movhu (4 + 10,sp),d1
 exth d1
 add d1,d0
 mov 256,d2
 sub d0,d2
 movhu d2,(4 + 8,sp)
 movhu (4 + 12,sp),d0
 exth d0
 movhu (4 + 14,sp),d1
 exth d1
 add d1,d0
 mov 256,d2
 sub d0,d2
 movhu d2,(4 + 16,sp)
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
 * 0x605196b4's call, a COLOR job), a0 = the context C, a1 = the request R, d0 = the active COLOR k (0..3, 4 none),
 * + LV_VIDEO outside the photo modes: only Blacks / Whites counts there, as only that changes video's tables. A
 * fingerprint of k and COLOR k's tone inputs (gs_look: Tone Balance, split toning, the curves, not the mix; Blacks /
 * Whites) is kept per output O (C+12) in lv_tab. When it differs from O's last one, or O is not in the table, C+60 |=
 * LV_TONE. The look also goes to this CPU's record for gs_c (livetone.s), O last. Still development
 * (R+14 0x1000) builds fresh: left alone. Locals (4) k, (8) the record.
 * Uses d0, d1, a0, a1. Stores: C+60, the record, lv_tab, lv_rr, lv_n. */
 .set LV_TONE, 8
 .set LV_VIDEO, 16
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
 cmp FL_FSLOT + 1,d0
 beq 3f
 clr d0
 mov d0,(8,sp)
 bra 2f
1:
 mov 1,d2
 cmp FL_FSLOT + 1,d0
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
 asl 6,d0
 add d0,a2
 mov (76,a2),d0
 lsr 24,d0
 mov (80,a2),d1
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
 * (hvbars.s hv_mx) in thirds, with a dot per color: angle = the middle of its third + MX_DEG x hue, radius MXR + 7.3 x
 * strength. */
.section .ext12,"ax"
 .set MXR, 87                     /* keep in sync with rgbpics.py MX_R, MX_RS64 */
 .set MXRS64, 467                 /* a strength step, x 64 */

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
 * Sh, the left one, each under its dial's symbol; mx_ev uses the same pairing. */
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
 ret [d2,d3],12

/* mx_ev: (jumped to from cv_ev on the Mix page, its frame; d0 the event, d3 the dials' clicks, -CV_CLK..CV_CLK): the
 * front dial (0x9031) the hue (+ clicks), the rear dial (0x9032) the strength (- clicks, as the RGB page's
 * offset), -7..+7, then cv_dty (saved at the next half-press, drawn again) -> cv_ev80; other events -> cv_ev5. */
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
 add d3,d2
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
 cmp -7,d2
 bge 4f
 mov -7,d2
4:
 cmp 7,d2
 ble 5f
 mov 7,d2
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
 call mx_c7,[],0
 mov MXRS64,d1
 mul d1,d0
 asr 6,d0
 add MXR,d0
 mov d0,d2
 movbu (a2),d0                    /* hue -> the angle's entry j x 15 + 7 + h */
 extb d0
 call mx_c7,[],0
 add 7,d0
 mov d0,a1
 mov d3,d0
 mov 15,d1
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
 asr 10,d0
 mov d0,(a3)
 mov mx_uy,a0
 add a1,a0
 movhu (a0),d0
 exth d0
 mul d2,d0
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

/* mx_c7: `call mx_c7,[],0`: d0 clamped to -7..+7 */
mx_c7:
 cmp -7,d0
 bge 1f
 mov -7,d0
1:
 cmp 7,d0
 ble 2f
 mov 7,d0
2:
 ret [],0

 .balign 4
 .include "mixtab.inc"            /* mx_ux / mx_uy (each colour's direction for hue -7..+7, x 1024, y up): firmware/rgbpics.py */
 .balign 4
 .include "rgbpics2.inc"          /* the Mix page's pictures ("Sat", "Hue", the "Mix" cell; rgbpics.py, cv_ent) */
 .balign 4
.section .ext12,"ax"
