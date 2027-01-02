/* ================================================================== full-colour bars (feature/hsl-swatches)
 * The H / S / L and Split toning bars' sliders, each a gradient through its 11 steps' colours (each at its step's
 * middle; owner: "more in line with Lightroom"), painted by the camera's graphics engine (OpenVG) on Picture Mode's
 * view (the 928 x 600 surface the colour wheel is drawn on), under the guide's band: the bars' pictures (card/mkhbar.py)
 * leave a window (index 127, see-through) over each slider. The swatch is palette 62's entry HB_SLOT0 (hv_sw), so it
 * changes with the picture: INFO on the Split toning row sends the view no redraw (om-emu, 2026-12-14). The colours:
 * LookLab's camera model (card/mkhbar.py hsl_colours), Lightroom's split toning sliders (card/mkstwheel.py
 * split_colours); the tables hv_* in bars.inc.
 *
 * CPU 0 (hb_rd, st_rd; om-emu: before the camera sends the view's UPDATE, on every step) writes the stops into the
 * array not published (hv_sa / hv_sb; 3 sliders x 11 x {offset, R, G, B, A}, floats; mkhbar.hv_body), then publishes
 * through the uncached alias: +8 the array, +4 the stream buffer it goes with, +0 the kind (0 nothing, 1 H / S / L, 2
 * Split toning; pg_rd's pages 0). CPU 1 (C3D_MAIN) paints them at the end of command 13's renderer, before its frame
 * swap, when the guide shows that buffer. */
.section .ext15,"ax"
 .set HV_UC, 0x40000000           /* cached -> uncached alias */
 .set HV_SLEN, 4 * 5 * HV_NB      /* a slider's stops */
 .balign 4
hv_buf:
 .long 0, 0, 0
hv_style:                         /* bz_evq's answer at the bar's last new picture (hv_pub): 1 = viewfinder Styles 1 / 2, */
 .long 0                          /* whose windows are at the rear screen's places on the view (camera, 2026-12-15) */
hv_fld:                           /* the H / S / L page's step (hv_hsl): 0 Hue, 1 Saturation, 2 Luminance */
 .long 0
hv_sp:                            /* the Split toning page's (hv_split): st_v, then st_fv (stwheel.s) */
 .long 0, 0
hv_sa:
 .space 3 * HV_SLEN
hv_sb:
 .space 3 * HV_SLEN
hv_seg:                           /* a rectangle: MOVE_TO_ABS, 3 x LINE_TO_ABS, CLOSE_PATH */
 .byte 2, 4, 4, 4, 0
 .balign 2

/* HV_NEXT: the stops' array not published (uncached) -> (4,sp) where and (28,sp) its start. Uses d0, d1. */
 .macro HV_NEXT
 mov (hv_buf + 8 + HV_UC),d1
 mov hv_sa + HV_UC,d0
 cmp d0,d1
 bne 81f
 mov hv_sb + HV_UC,d0
81:
 mov d0,(4,sp)
 mov d0,(28,sp)
 .endm

/* HV_PUT: d0 = a step's colour, (8,sp) the step -> its stop at (4,sp), which moves on. Uses d1, a0, a1. */
 .macro HV_PUT
 mov (4,sp),a0
 mov (8,sp),d1
 call hv_put,[d2],8
 mov a0,(4,sp)
 .endm

/* hv_put: `call hv_put,[d2],8`, d0 = RGBA, d1 = the step (0..10), a0 = where -> {offset, R, G, B, 1.0} as floats
 * there, a0 past them. Uses d1, a1. */
 .macro HV_CH sh, at
 mov d2,d1
 lsr \sh,d1
 and 255,d1
 asl 2,d1
 add hv_f255,d1
 mov d1,a1
 mov (a1),d1
 mov d1,(\at,a0)
 .endm
hv_put:
 mov d0,d2
 asl 2,d1
 add hv_stop,d1
 mov d1,a1
 mov (a1),d1
 mov d1,(a0)
 HV_CH 24, 4
 HV_CH 16, 8
 HV_CH 8, 12
 mov 0x3f800000,d1
 mov d1,(16,a0)
 add 20,a0
 ret [d2],8

/* hv_hsl: `call hv_hsl,[d2,d3,a2,a3],48` after hb_rd's join: hb_val's colours (the swatch, then H, S, L's steps) ->
 * hv_sw, hv_buf, kind 1. Locals: (4) where, (8) the step, (12) h + 5, (16) s + 5, (20) l + 5, (24) the slice, (28) the
 * array. */
hv_hsl:
 HV_NEXT
 movbu (hb_val),d0
 extb d0
 add 5,d0
 mov d0,(12,sp)
 movbu (hb_val + 1),d0
 extb d0
 add 5,d0
 mov d0,(16,sp)
 movbu (hb_val + 2),d0
 extb d0
 add 5,d0
 mov d0,(20,sp)
 movbu (hb_val + 4),d0
 mov d0,(24,sp)
 mov 5,d0                         /* the swatch: the slice at H, S, L 0 */
 mov d0,d1
 mov d0,a0
 mov (24,sp),a1
 call hv_pix,[d2,d3],12
 call hv_sw,[d2,d3,a2,a3],20
 movbu (hb_val + 3),d0
 mov d0,(hv_fld + HV_UC)
 clr d0
1:                                /* H: v, s, l */
 mov d0,(8,sp)
 mov (16,sp),d1
 mov (20,sp),a0
 mov (24,sp),a1
 call hv_pix,[d2,d3],12
 HV_PUT
 mov (8,sp),d0
 inc d0
 cmp 11,d0
 bne 1b
 clr d0
2:                                /* S: h, v, l */
 mov d0,(8,sp)
 mov d0,d1
 mov (12,sp),d0
 mov (20,sp),a0
 mov (24,sp),a1
 call hv_pix,[d2,d3],12
 HV_PUT
 mov (8,sp),d0
 inc d0
 cmp 11,d0
 bne 2b
 clr d0
3:                                /* L: h, s, v */
 mov d0,(8,sp)
 mov d0,a0
 mov (12,sp),d0
 mov (16,sp),d1
 mov (24,sp),a1
 call hv_pix,[d2,d3],12
 HV_PUT
 mov (8,sp),d0
 inc d0
 cmp 11,d0
 bne 3b
 mov 1,d1
 bra hv_pub

/* hv_pub: d1 = the kind (hv_hsl / hv_split's end, their frame): the array ((28,sp)), hb_cur, then the kind */
hv_pub:
 mov d1,d3                        /* d3 is restored by the ret */
 calls bz_evq
 mov d0,(hv_style + HV_UC)
 mov (28,sp),d0
 mov d0,(hv_buf + 8 + HV_UC)
 mov (hb_cur),d0
 mov d0,(hv_buf + 4 + HV_UC)
 mov d3,(hv_buf + HV_UC)
 ret [d2,d3,a2,a3],48

/* hv_sw: `call hv_sw,[d2,d3,a2,a3],20`, d0 = RGBA: the swatch's colour into palette 62's entry HB_SLOT0, in its table
 * (0x614a67f0, so the camera's own palette loads keep it) and on the screen through GPISetPalette (the call every GUI
 * palette load ends in: calls; a0 = a GUI layer, its (72) -> the layer number 1; d0 = the first entry, d1 = how many,
 * a1 = the colours), as rowpages.s pg_spal. Uses d0, d1, a0, a1, mdr. */
hv_sw:
 lsr 8,d0
 or 0xff000000,d0
 mov d0,(HB_PALT)
 mov HB_SLOT0,d0
 mov 1,d1
 mov hb_lobj,a0
 mov HB_PALT,a1
 calls gpi_setpal
 mov 1,d0                         /* the swatch beside "Color" in the same entry */
 call hv_top,[d2,d3,a2],16
 ret [d2,d3,a2,a3],20

/* hv_top: `call hv_top,[d2,d3,a2],16`, d0 = 1: our picture (wl_tab's XL_SW, mkhbar.top_swatch: the colour is entry
 * HB_SLOT0) in the camera's 6 pictures of the swatch beside "Color" (one per two colours, so never the bar's colour), 0:
 * the camera's back. As sp_mark: only a descriptor of that kind and size that holds the camera's picture or ours, and
 * our pictures in the heap. From hv_sw (each new bar) and hb_gsel (every page change, the editor's opening, ed_trig).
 * Uses d0, d1, a0, a1. */
.set TSW_D, 0xa4cf6ac4            /* the first descriptor; each one's stream is the TSW_S bytes before it */
.set TSW_S, 260
.set TSW_N, 6
hv_top:
 mov d0,d3
 mov (wl_blk),a1
 cmp 0,a1
 beq 9f
 mov TSW_D,a2
 mov TSW_N,d2
1:
 mov (a2),d0                      /* kind 14, width 30 */
 cmp 0x001e000e,d0
 bne 3f
 mov (4,a2),d0                    /* height 30, 8 */
 cmp 0x0008001e,d0
 bne 3f
 mov (XL_SW,a1),d1                /* ours */
 add a1,d1
 mov a2,a0                        /* the camera's */
 add -TSW_S,a0
 mov (16,a2),d0
 cmp d1,d0
 beq 2f
 cmp a0,d0
 bne 3f
2:
 mov TSW_S,d0
 cmp 0,d3
 beq 4f
 mov (XL_SW + 4,a1),d0
 mov d1,a0
4:
 mov d0,(12,a2)
 mov a0,(16,a2)
3:
 add TSW_S + 24,a2
 add -1,d2
 bne 1b
9:
 ret [d2,d3,a2],16

/* hv_pix: `call hv_pix,[d2,d3],12`, d0 = h + 5, d1 = s + 5, a0 = l + 5, a1 = the slice -> d0 = the colour, RGBA:
 * hv_s[slice][h][s] + hv_dy[slice][l] per channel, 0..255 (mkhbar.rgba). Uses d1, a0, a1, mdr. */
hv_pix:
 mov a1,d2
 mov 121,d3
 mul d3,d2
 mov 11,d3
 mul d3,d0
 add d0,d2
 add d1,d2                        /* d2 = slice * 121 + h * 11 + s */
 mov a1,d1
 mov 11,d3
 mul d3,d1
 add a0,d1
 asl 1,d1
 add hv_dy,d1
 mov d1,a0
 movhu (a0),d3
 exth d3                          /* d3 = the Luminance change */
 mov d2,d0
 asl 1,d0
 mov d0,d1
 asl 1,d1
 add d1,d0
 add hv_s,d0
 mov d0,a0
 clr d1
 mov 3,d2
1:
 movhu (a0),d0
 exth d0
 add d3,d0
 cmp 0,d0
 bge 2f
 clr d0
2:
 cmp 255,d0
 ble 3f
 mov 255,d0
3:
 asl 8,d1
 or d0,d1
 add 2,a0
 add -1,d2
 bne 1b
 asl 8,d1
 or 0xff,d1
 mov d1,d0
 ret [d2,d3],12

/* hv_split: `call hv_split,[d2,d3,a2,a3],48` after st_rd's join: the Split toning bar's colours (mkstwheel.split_colours:
 * the swatch the colour the dials are on, S grey -> the Shadows tint, B the Shadows tint -> the Highlights tint, H grey -> the
 * Highlights tint; st_v's colours, ST_NONE grey) -> hv_sw, hv_buf, kind 2. Locals: (4) where, (8) the step, (12) /
 * (16) the Shadows / Highlights tint, (20) grey, (24) the swatch, (28) the array. */
 .macro HV_TINT at                /* d0 = a colour (0..ST_NONE; anything else: ST_NONE) -> its tint at (at,sp) */
 cmp ST_NONE,d0
 bls 82f
 mov ST_NONE,d0
82:
 asl 2,d0
 add hv_tint,d0
 mov d0,a0
 mov (a0),d0
 mov d0,(\at,sp)
 .endm
hv_split:
 HV_NEXT
 movbu (st_v),d0
 HV_TINT 12
 movbu (st_v + 1),d0
 HV_TINT 16
 mov ST_NONE,d0
 HV_TINT 20
 mov (20,sp),d0                   /* the swatch: the colour the dials are on (Balance: grey) */
 movbu (st_v + 2),d1
 cmp 2,d1
 beq 1f
 movbu (st_v + 3),d0
 HV_TINT 24
1:
 call hv_sw,[d2,d3,a2,a3],20
 clr d0
1:                                /* S: grey -> the Shadows tint */
 mov d0,(8,sp)
 mov d0,a0
 mov (20,sp),d0
 mov (12,sp),d1
 call hv_mix,[d2,d3],24
 HV_PUT
 mov (8,sp),d0
 inc d0
 cmp 11,d0
 bne 1b
 clr d0
2:                                /* B: the Shadows tint -> the Highlights tint */
 mov d0,(8,sp)
 mov d0,a0
 mov (12,sp),d0
 mov (16,sp),d1
 call hv_mix,[d2,d3],24
 HV_PUT
 mov (8,sp),d0
 inc d0
 cmp 11,d0
 bne 2b
 clr d0
3:                                /* H: grey -> the Highlights tint */
 mov d0,(8,sp)
 mov d0,a0
 mov (20,sp),d0
 mov (16,sp),d1
 call hv_mix,[d2,d3],24
 HV_PUT
 mov (8,sp),d0
 inc d0
 cmp 11,d0
 bne 3b
 mov (st_v),d0
 mov d0,(hv_sp + HV_UC)
 mov (st_fv),d0
 mov d0,(hv_sp + 4 + HV_UC)
 mov 2,d1
 bra hv_pub

/* hv_mix: `call hv_mix,[d2,d3],24`, d0 = RGBA a, d1 = RGBA b, a0 = the step n (0..10) -> d0 = a + (b - a) n / 10 per
 * channel, RGBA (mkstwheel.mix). Locals: (4) n, (8) the colour, (12) a's channel. Uses d1, a0, mdr. */
 .macro HV_MX sh
 mov d2,d0
 lsr \sh,d0
 and 255,d0
 mov d0,(12,sp)
 mov d3,d1
 lsr \sh,d1
 and 255,d1
 sub d0,d1
 mov (4,sp),d0
 mul d0,d1
 mov HV_TENTH,d0
 mul d0,d1
 add 32768,d1
 asr 16,d1
 mov (12,sp),d0
 add d1,d0
 mov (8,sp),d1
 asl 8,d1
 or d0,d1
 mov d1,(8,sp)
 .endm
hv_mix:
 mov d0,d2
 mov d1,d3
 mov a0,(4,sp)
 clr d0
 mov d0,(8,sp)
 HV_MX 24
 HV_MX 16
 HV_MX 8
 mov (8,sp),d0
 asl 8,d0
 or 0xff,d0
 ret [d2,d3],24

/* hv_off: `call hv_off,[],0`: nothing to paint (pg_rd's page). Uses d0. */
hv_off:
 clr d0
 mov d0,(hv_buf + HV_UC)
 retf [],0

/* hv_c13 <- the hook at 0x61050bbb: command 13's renderer (CPU 1, C3D_MAIN; the colour wheel), after all of its
 * drawing, just before its frame swap (stock: call 0x610502fc,[],16, then ret [a2,a3],28 at 0x61050bc0). The sliders'
 * gradients when the guide shows the buffer they were published with, then the swap and the stock return. d0..a1 are
 * not read after the swap. The renderer sets its own state at each frame's start (0x61050b66..: the clear colour,
 * vgClear, MATRIX_MODE). */
hv_c13:
 mov (hv_mxs + HV_UC),d0          /* the Color Mix page has no sliders */
 cmp 0,d0
 bne 9f
 mov (hv_buf + HV_UC),d0
 cmp 0,d0
 beq 9f
 mov (hv_buf + 4 + HV_UC),d0
 mov (GDESC + 16),d1
 cmp d0,d1
 bne 9f
 call hv_draw,[d2,d3,a2,a3],20
9:
 call hv_mem,[d2],8
 call cc_swap,[],16
 ret [a2,a3],28

/* hv_mem: `call hv_mem,[d2],8` (CPU 1): the largest free block of the graphics engine's memory, now and at its lowest -> gm_now, gm_low,
 * in bytes. Its areas, by address: +4 the next one, +24 the bytes, +28 1 if free (its own search, 0x617b7036). Uses d0, d1, a0, a1. */
 .set GM_MOST, 1024               /* areas looked at, at most */
 .balign 4
gm_now:
 .long 0
gm_low:                           /* -1: not looked at yet */
 .long -1
hv_mem:
 mov GFX_HEAP,a1
 mov (4,a1),a0
 clr d1
 mov GM_MOST,d2
1:
 cmp 0,a0
 beq 3f
 cmp a1,a0
 beq 3f
 mov (28,a0),d0
 cmp 1,d0
 bne 2f
 mov (24,a0),d0
 cmp d0,d1
 bcc 2f
 mov d0,d1
2:
 mov (4,a0),a0
 add -1,d2
 bne 1b
3:
 mov d1,(gm_now + HV_UC)
 mov (gm_low + HV_UC),d0
 cmp d0,d1
 bcc 4f
 mov d1,(gm_low + HV_UC)
4:
 ret [d2],8

/* gm_log: `call gm_log,[d2,d3,a2,a3],24` from lg_diag: hv_mem's two, in KB, "-" before a wheel was on the screen. */
gm_log:
 LGS gm_l1
 mov (gm_now + HV_UC),d0
 mov (gm_low + HV_UC),d1
 cmp -1,d1
 beq 1f
 lsr 10,d0
 LGD
 LGS gm_l2
 mov (gm_low + HV_UC),d0
 lsr 10,d0
 LGD
 ret [d2,d3,a2,a3],24
1:
 LGS gm_l3
 ret [d2,d3,a2,a3],24
gm_l1:
 .asciz "\r\ngraphics-memory: block_kb="
gm_l2:
 .asciz " low_kb="
gm_l3:
 .asciz "- low_kb=-"
 .balign 2

/* hv_draw: `call hv_draw,[d2,d3,a2,a3],20` (CPU 1): each slider's rectangle (hv_xy) filled with its gradient (hv_grad,
 * the published stops, read once). VG_MATRIX_MODE 0x1100: FILL_PAINT_TO_USER 0x1402 and PATH_USER_TO_SURFACE 0x1400,
 * both identity (the surface's pixels). d2 the stops, d3 the rectangle, a2 the gradient. */
hv_draw:
 mov 0x1100,d0
 mov 0x1402,d1
 call vg_seti,[d2,d3],12
 call vg_ident,[],4
 mov 0x1100,d0
 mov 0x1400,d1
 call vg_seti,[d2,d3],12
 call vg_ident,[],4
 mov (hv_buf + 8 + HV_UC),d2
 call hv_view,[],0
 mov HV_N,a3
1:
 mov d2,d0
 mov a2,d1
 mov d3,a1
 call hv_grd,[d2,d3,a2,a3],56
 add HV_SLEN,d2
 add 16,d3
 add 16,a2
 add -1,a3
 bne 1b
 ret [d2,d3,a2,a3],20

/* hv_view: `call hv_view,[],0` -> d3 = the rectangles, a2 = the gradients' ends, for the display being drawn: the
 * viewfinder's picture sits 50 px left of the rear screen's (mkhbar.VIEW_XF), its tables after the rear's; at Styles
 * 1 / 2 (hv_style) the rear's. Uses d0. */
hv_view:
 mov hv_xy,d3
 mov hv_grad,a2
 mov (DISP_DEVS),d0
 and DISP_EVF,d0
 beq 9f
 mov (hv_style + HV_UC),d0
 cmp 1,d0
 beq 9f                           /* Styles 1 / 2: the rear screen's */
 add 16 * HV_N,d3
 add 16 * HV_N,a2
9:
 retf [],0

/* hv_grd: `call hv_grd,[d2,d3,a2,a3],56` (CPU 1; as frblock.s fb_one): d0 the stops (HV_NB x 5 floats), d1 the
 * gradient's x0, y0, x1, y1 (floats), a1 the rectangle (hv_seg's 5 segments, S_16 quarter pixels): a path and a paint,
 * filled, destroyed (a failed create: nothing drawn). Arguments as the firmware's own calls (0x61051715 / 24): whole numbers d0, d1, pointers a0, a1,
 * then the free registers. VG_PAINT_TYPE 0x1a00 = LINEAR_GRADIENT 0x1b01, VG_PAINT_LINEAR_GRADIENT 0x1a04 (4 floats),
 * VG_PAINT_COLOR_RAMP_STOPS 0x1a03 (5 floats a stop); spread PAD (the default). Locals (4..12) vgCreatePath's stack
 * arguments, (16) the stops, (20) the gradient, (28) the rectangle, (32) the path, (36) the paint */
hv_grd:
 mov d0,(16,sp)
 mov d1,(20,sp)
 mov a1,(28,sp)
 clr d0
 mov d0,(4,sp)
 mov d0,(8,sp)
 mov 0xfff,d0                     /* VG_PATH_CAPABILITY_ALL */
 mov d0,(12,sp)
 clr d0
 mov 1,d1                         /* VG_PATH_DATATYPE_S_16, scale 0.25 */
 mov 0x3e800000,a0
 mov 0,a1
 call vg_cpath,[d2,d3,a2,a3],40
 cmp 0,d0                         /* VG_INVALID_HANDLE (out of memory): nothing */
 beq 9f
 mov d0,(32,sp)
 mov 5,d1
 mov hv_seg,a0
 mov (28,sp),a1
 call vg_append,[d2,d3,a2,a3],28
 call vg_cpaint,[d2],8
 cmp 0,d0
 beq 8f
 mov d0,(36,sp)
 mov 0x1a00,d1
 mov 0x1b01,a0
 call vg_setpi,[d2,d3,a2],28
 mov (36,sp),d0
 mov 0x1a04,d1
 mov (20,sp),a0
 mov 4,a1
 call vg_setpfv,[d2,d3,a2,a3],32
 mov (36,sp),d0
 mov 0x1a03,d1
 mov (16,sp),a0
 mov 5 * HV_NB,a1
 call vg_setpfv,[d2,d3,a2,a3],32
 mov (36,sp),d0
 mov 2,d1                         /* VG_FILL_PATH */
 call vg_setpaint,[d2,d3],12
 mov (32,sp),d0
 mov 2,d1
 call vg_draw,[d2,d3,a2],20
 mov (36,sp),d0
 call vg_dpaint,[d2],8
8:
 mov (32,sp),d0
 call vg_dpath,[d2,d3,a2,a3],28
9:
 ret [d2,d3,a2,a3],56

/* hv_wbg <- command 13's wheel drawing (0x61050dbf: the background picture's `call wh_sprite,[d2,d3,a2],32`): that call,
 * except on the pages that draw a wheel of their own instead: Color Mix (hv_mx), and with one color chosen H / S / L (hv_hs)
 * and Split toning (hv_st), its Balance step always. Not hv_c13's test of the guide's buffer: it fails while a new bar is made and at the half-press, and the
 * camera's wheel would show for a frame. d0, d1, a0, a1, a2 are the call's or read after it, d2, d3, a3 are not. */
hv_wbg:
 mov (hv_mxs + HV_UC),d2
 cmp 0,d2
 bne hv_mx
 mov (hv_buf + HV_UC),d2
 cmp 0,d2
 beq 1f
 mov (36,sp),a3
 movbu (a3),d3
 cmp 1,d2
 beq 2f
 movbu (hv_sp + 2 + HV_UC),d2
 cmp 2,d2
 beq hv_st
 cmp 12,d3
 bcs hv_st
1:
 call wh_sprite,[d2,d3,a2],32
 jmp c3d_wheel_bg
2:
 cmp 12,d3
 bcs hv_hs
 bra 1b

 .include "mixwheel.inc"          /* firmware/rgbpics.py mixwheel, hslwheel */

/* The wheels draw on the renderer's own frame: (28,sp) the center's x, (32,sp) the horizontal scale, (36,sp) -> the
 * chosen color, (40,sp) -> the 12 colors' values (0..10), (204..307,sp) the 13 points of its path; (4..24,sp) free. The
 * surface's y runs up, the center at 300. */
 .set HV_MXPT, 204
 .set HV_MXSEL, 12                /* a dot picture's selected look: this many on */
 .set HV_DOT0, 351                /* the 12 colors' dots, yellow first, clockwise */
 .set HV_STEP, 375                /* the small dot of a step */
 .equ HV_DOTX, 0xc1200000         /* -10.0, -14.0: a dot's picture from its middle */
 .equ HV_DOTY, 0xc1600000
 .equ HV_STEPX, 0xc0a00000        /* -5.0, -11.0: a step's */
 .equ HV_STEPY, 0xc1300000
 .equ HV_MWY, 0x430c0000          /* 140.0 = 300 - MW_SIZE / 2 */
 .equ HV_MWX, 0xc3200000          /* -160.0 */
 .equ HV_EDGEW, 0x40a00000        /* 5.0, the line with its black edge */
 .equ HV_LINEW, 0x40000000        /* 2.0, its white */
 .equ SP_MID, 0xc1a00000          /* -20.0 = -SP_CELL / 2 */
 .equ SP_MIDX, 0x42f00000         /* 120.0 = MW_SIZE / 2 - SP_CELL, and back */
 .equ SP_MIDBACK, 0xc2f00000
 .set HV_WHITE, 0xffffffff
 .set HV_FILL, 0xffffff80         /* the fill's own color, as the view opens: white, half see-through */
 .set VG_JOIN, 0x1112
 .set VG_JOIN_MITER, 0x1800
 .set VG_JOIN_BEVEL, 0x1802       /* no spikes past the dots where two lines meet at a sharp angle */

/* hv_mx <- hv_wbg (CPU 1) on the Color Mix page: our wheel's picture, a line joining the three dots, then the camera's own
 * red, green and blue dots, the chosen one last in its selected look; on to the drawing's epilogue. */
hv_mx:
 clr d0
 clr d1
 call hv_pic,[d2,d3,a2,a3],28
 mov sp,a2                        /* red, green, blue */
 add HV_MXPT,a2
 mov hv_mxs + 8 + HV_UC,a3
 mov 3,d2
2:
 mov (a3),d0
 mov (4,a3),d1
 call hv_at,[d2,d3],16
 add 8,a3
 add -1,d2
 bne 2b
 mov 10,d2                        /* the path's other points: round again, and to its start */
1:
 mov (-24,a2),d0
 mov d0,(a2)
 mov (-20,a2),d0
 mov d0,(4,a2)
 add 8,a2
 add -1,d2
 bne 1b
 mov sp,a0
 add HV_MXPT,a0
 call hv_line,[d2],8
 mov (hv_mxs + 4 + HV_UC),d0      /* the chosen color (0..2): the one after it first, itself last */
 cmp 3,d0
 bcs 3f
 clr d0
3:
 mov d0,(12,sp)
 mov d0,(16,sp)
 mov 3,d0
 mov d0,(20,sp)
4:
 mov (16,sp),d0
 inc d0
 cmp 3,d0
 bcs 5f
 clr d0
5:
 mov d0,(16,sp)
 mov d0,d2
 asl 3,d2
 mov sp,a2
 add HV_MXPT,a2
 add d2,a2
 add d0,d0
 mov hv_mxid,a0
 add d0,a0
 movhu (a0),d3
 mov (16,sp),d0
 mov (12,sp),d1
 cmp d1,d0
 bne 6f
 add HV_MXSEL,d3
6:
 mov d3,d0
 mov HV_DOTX,d1
 mov HV_DOTY,a0
 call hv_dot,[d2,d3],20
 mov (20,sp),d0
 add -1,d0
 mov d0,(20,sp)
 bne 4b
 jmp c3d_wheel_end

/* hv_hs <- hv_wbg (CPU 1) on the H / S / L page (#307): the step's wheel, then what the camera draws on its own
 * with a shorter reach, so that no dot covers the rim (hs_xy): a line joining the 12 dots, the dots, the chosen color's
 * 11 steps and its dot in its selected look; on to the drawing's epilogue. */
hv_hs:
 mov (hv_fld + HV_UC),d0
 cmp 3,d0
 bcs 1f
 clr d0
1:
 inc d0
 mov d0,d1
 mov 1,d0
 call hv_pic,[d2,d3,a2,a3],28
 mov (40,sp),a3
 mov sp,a2
 add HV_MXPT,a2
 mov hs_unit,d2
2:
 movbu (a3),d0
 mov d2,a1
 call hs_xy,[d2,d3],12
 call hv_at,[d2,d3],16
 inc a3
 add 4,d2
 cmp hs_unit + 48,d2
 bne 2b
 mov (-96,a2),d0                  /* and to its start */
 mov d0,(a2)
 mov (-92,a2),d0
 mov d0,(4,a2)
 mov sp,a0
 add HV_MXPT,a0
 call hv_line,[d2],8
 mov sp,a2
 add HV_MXPT,a2
 mov HV_DOT0,d2
3:
 mov d2,d0
 mov HV_DOTX,d1
 mov HV_DOTY,a0
 call hv_dot,[d2,d3],20
 add 8,a2
 inc d2
 cmp HV_DOT0 + 12,d2
 bne 3b
hv_sel:                           /* the chosen color's steps, then its dot, at its point of the path */
 mov (36,sp),a0
 movbu (a0),d3
 asl 2,d3
 add hs_unit,d3
 clr d2
4:
 mov sp,a2                        /* a step's place: (8,sp) */
 add 8,a2
 mov d2,d0
 mov d3,a1
 call hs_xy,[d2,d3],12
 call hv_at,[d2,d3],16
 add -8,a2
 mov HV_STEP,d0
 mov HV_STEPX,d1
 mov HV_STEPY,a0
 call hv_dot,[d2,d3],20
 inc d2
 cmp 11,d2
 bne 4b
 mov (36,sp),a0
 movbu (a0),d0
 mov d0,d1
 asl 3,d1
 mov sp,a2
 add HV_MXPT,a2
 add d1,a2
 add HV_DOT0 + HV_MXSEL,d0
 mov HV_DOTX,d1
 mov HV_DOTY,a0
 call hv_dot,[d2,d3],20
 jmp c3d_wheel_end

/* hv_st <- hv_wbg (CPU 1) on the Split toning page (hv_sp): its wheel. Shadows and Highlights: the other tint
 * as a ring, the page's own as its color's dot if another color is chosen, then the chosen one's steps and dot (hv_sel), at
 * strength 0 unless it is the tint. Balance: the line between the two tints' rings (not one too short to show), the rings, and the
 * white dot at the value, -5 on Shadows, +5 on Highlights. Locals: (4), (8) Shadows' x, y from the wheel's middle, (12), (16)
 * from there to Highlights', in pixels. */
hv_st:
 mov 1,d0
 mov 4,d1
 call hv_pic,[d2,d3,a2,a3],28
 mov sp,a2
 add HV_MXPT,a2
 movbu (hv_sp + 2 + HV_UC),d3
 cmp 2,d3
 beq 3f
 mov 1,d2                         /* the other tint */
 sub d3,d2
 mov d2,d0
 call sp_xy,[d2,d3],12
 call hv_at,[d2,d3],16
 mov d2,d0
 call sp_ring,[d2,d3],16
 mov hv_sp + HV_UC,a0             /* the page's own */
 add d3,a0
 movbu (a0),d2
 mov (36,sp),a1
 movbu (a1),d1
 clr d0
 cmp d1,d2
 bne 1f
 add d3,a0
 movbu (4,a0),d0                  /* its strength */
 bra 2f
1:
 cmp 12,d2
 bcc 2f
 mov d3,d0
 call sp_xy,[d2,d3],12
 call hv_at,[d2,d3],16
 add -8,a2
 mov d2,d0
 add HV_DOT0,d0
 mov HV_DOTX,d1
 mov HV_DOTY,a0
 call hv_dot,[d2,d3],20
 clr d0
2:
 mov (36,sp),a1
 movbu (a1),d1
 asl 2,d1
 mov d1,d2
 add hs_unit,d1
 mov d1,a1
 call hs_xy,[d2,d3],12
 mov sp,a2
 add HV_MXPT,a2
 add d2,a2
 add d2,a2
 call hv_at,[d2,d3],16
 jmp hv_sel
3:
 clr d0
 call sp_xy,[d2,d3],12
 mov d0,(4,sp)
 mov d1,(8,sp)
 mov 1,d0
 call sp_xy,[d2,d3],12
 mov (4,sp),d2
 sub d2,d0
 mov d0,(12,sp)
 mov (8,sp),d2
 sub d2,d1
 mov d1,(16,sp)
 mul d0,d0                        /* how far apart */
 mul d1,d1
 add d1,d0
 clr d2
4:
 inc d2
 mov d2,d1
 mul d1,d1
 cmp d0,d1
 bcs 4b
 cmp 2 * SP_RING,d2
 bls 6f                           /* the rings meet: no line */
 mov SP_RING * 1024,d3            /* from ring to ring */
 clr d0
 mov d0,mdr
 divu d2,d3
 call sp_on,[d2,d3],16
 mov 1024,d0
 sub d3,d0
 mov d0,d3
 call sp_on,[d2,d3],16
 mov 11,d2                        /* the path's other points: there and back */
5:
 mov (-16,a2),d0
 mov d0,(a2)
 mov (-12,a2),d0
 mov d0,(4,a2)
 add 8,a2
 add -1,d2
 bne 5b
 mov sp,a0
 add HV_MXPT,a0
 call hv_line,[d2],8
 mov sp,a2
 add HV_MXPT,a2
6:
 clr d3
 call sp_on,[d2,d3],16
 clr d0
 call sp_ring,[d2,d3],16
 mov 1024,d3
 call sp_on,[d2,d3],16
 mov 1,d0
 call sp_ring,[d2,d3],16
 movbu (hv_sp + 5 + HV_UC),d3     /* Balance, 0..10 */
 mov HV_TENTH,d0
 mul d0,d3
 add 32,d3
 lsr 6,d3
 call sp_on,[d2,d3],16
 mov SP_DOT,d0
 call hv_cell,[d2,d3],16
 jmp c3d_wheel_end

/* sp_on: `call sp_on,[d2,d3],16` from hv_st on Balance (its locals, 16 further on), d3 = how far from Shadows' tint to
 * Highlights', of 1024 -> that point, as hv_at (its frame). */
sp_on:
 mov (16 + 16,sp),d1
 mul d3,d1
 add 512,d1
 asr 10,d1
 mov (8 + 16,sp),d0
 add d0,d1
 mov (12 + 16,sp),d0
 mul d3,d0
 add 512,d0
 asr 10,d0
 mov (4 + 16,sp),d2
 add d2,d0
 jmp hv_at

/* sp_xy: `call sp_xy,[d2,d3],12`, d0 = a tint, 0 Shadows, 1 Highlights -> d0, d1 = its x, y from the wheel's middle, as hs_xy
 * (its frame), 0, 0 without a strength. Uses a0, a1. */
sp_xy:
 mov hv_sp + HV_UC,a0
 add d0,a0
 movbu (a0),d1
 cmp 12,d1
 bcc 1f
 add d0,a0
 movbu (4,a0),d0                  /* its strength */
 asl 2,d1
 add hs_unit,d1
 mov d1,a1
 jmp hs_xy
1:
 clr d0
 clr d1
 ret [d2,d3],12

/* sp_ring: `call sp_ring,[d2,d3],16` from hv_st, d0 = a tint, 0 Shadows, 1 Highlights: its ring at the point before a2, as
 * hv_cell (its frame): its color's, white without a strength. */
sp_ring:
 mov hv_sp + HV_UC,a0
 add d0,a0
 movbu (a0),d0                    /* ST_NONE is the white one's place too */

/* hv_cell: `call hv_cell,[d2,d3],16` from hv_st (its frame, 16 further on): the picture's small part d0 (mw_cell), its middle at the
 * point before a2. Leaves the matrix mode at the pictures'. a2 back at that point. Uses d0, d1, a0, a1, MDR. */
hv_cell:
 mov d0,d3
 add -8,a2
 mov 0x1100,d0
 mov 0x1401,d1
 call vg_seti,[d2,d3],12
 call vg_ident,[],4
 mov (a2),d0
 mov (4,a2),d1
 call vg_trans,[d2,d3],12
 mov (32 + 16,sp),d0
 mov 0x3f800000,d1
 call vg_scale,[d2,d3],12
 mov SP_MID,d0
 mov d0,d1
 call vg_trans,[d2,d3],12
 mov (WH_IMG0 + HS_SLOT),d0
 cmp 0,d0
 beq 9f
 mov SP_CELL,a1
 mov a1,(4,sp)
 mov d3,d1
 and 7,d1
 lsr 3,d3
 mov SP_CELL,d2
 mul d2,d1
 mul d2,d3
 add MW_SIZE,d3
 mov d3,a0
 call vg_dsub,[d2,d3,a2,a3],32
9:
 ret [d2,d3],16

/* hs_xy: `call hs_xy,[d2,d3],12`, d0 = a value's step (0..10), a1 = its color's hs_unit -> d0, d1 = the dot's x, y from
 * the wheel's middle, in pixels: HS_R0 + HS_RS64 / 64 a step out. Keeps the rest but MDR. */
hs_xy:
 mov HS_RS64,d1
 mul d1,d0
 add 32,d0
 asr 6,d0
 add HS_R0,d0
 mov d0,d2
 movhu (2,a1),d0
 exth d0
 mul d2,d0
 add 512,d0
 asr 10,d0
 mov d0,d3
 movhu (a1),d0
 exth d0
 mul d2,d0
 add 512,d0
 asr 10,d0
 mov d3,d1
 ret [d2,d3],12

/* hv_at: `call hv_at,[d2,d3],16` from a wheel's routine (its frame, 16 further on), d0, d1 = x, y from the wheel's middle ->
 * the point on the view at a2 (two floats), a2 past it. Uses d0, d1, a0, a1, MDR. */
hv_at:
 mov d1,d2
 call f_i2f,[],0
 mov (32 + 16,sp),d1
 call f_mul,[],0
 mov (28 + 16,sp),d1
 call f_add,[],0
 call f_round,[d2,d3],12
 mov d0,(a2)
 mov d2,d0
 add 300,d0
 call f_i2f,[],0
 mov d0,(4,a2)
 add 8,a2
 ret [d2,d3],16

/* hv_dot: `call hv_dot,[d2,d3],20` from hv_mx / hv_hs (their frame, 20 further on), after hv_line: the camera's picture d0
 * at the point a2, moved by d1, a0 (floats: its corner from its middle). Keeps a2. Uses d0, d1, a0, a1, MDR. */
hv_dot:
 mov d0,d2
 mov a0,(8,sp)
 mov (32 + 20,sp),d0
 mov d0,(4,sp)
 call f_mul,[],0
 mov (a2),d1
 call f_add,[],0
 mov d0,d3
 mov (4,a2),d0
 mov (8,sp),d1
 call f_add,[],0
 mov d0,a1
 mov d3,a0
 mov d2,d1
 mov 2,d0
 call wh_sprite,[d2,d3,a2],32
 ret [d2,d3],20

/* hv_pic: `call hv_pic,[d2,d3,a2,a3],28` from hv_mx / hv_hs / hv_st (their frame, 28 further on), d0 = the wheel: 0 Color Mix's, 1 the
 * H / S / L page's, d1 = what goes with its first part: 0 nothing, 1..3 a step of that page, 4 Split toning, its gray under it, for the clear middle:
 * the wheel in its place, nothing if there is no picture. Leaves the matrix mode at the paths', reset. */
hv_pic:
 mov d1,d3
 call mw_img,[d2,d3,a2,a3],40
 cmp 0,d0
 beq 1f                           /* no memory for it: the lines and dots alone */
 mov d0,d2
 mov 0x1100,d0
 mov 0x1401,d1
 call vg_seti,[d2,d3],12
 call vg_ident,[],4
 mov (32 + 28,sp),d0
 mov HV_MWX,d1
 call f_mul,[],0
 mov (28 + 28,sp),d1
 call f_add,[],0
 mov HV_MWY,d1
 call vg_trans,[d2,d3],12
 mov (32 + 28,sp),d0
 mov 0x3f800000,d1
 call vg_scale,[d2,d3],12
 cmp 4,d3
 bne 2f
 mov SP_MIDX,d0                   /* the gray one, twice as large: its corners are under the colors */
 mov d0,d1
 call vg_trans,[d2,d3],12
 mov 0x40000000,d0                /* 2.0 */
 mov d0,d1
 call vg_scale,[d2,d3],12
 mov SP_CELL,a1
 mov a1,(4,sp)
 mov SP_GRAYX,d1
 mov SP_GRAYY,a0
 mov d2,d0
 call vg_dsub,[d2,d3,a2,a3],32
 mov 0x3f000000,d0                /* 0.5, and back */
 mov d0,d1
 call vg_scale,[d2,d3],12
 mov SP_MIDBACK,d0
 mov d0,d1
 call vg_trans,[d2,d3],12
2:
 mov MW_SIZE,a1
 mov a1,(4,sp)
 clr d1
 mov 0,a0
 mov d2,d0
 call vg_dsub,[d2,d3,a2,a3],32
1:
 mov 0x1100,d0
 mov 0x1400,d1
 call vg_seti,[d2,d3],12
 call vg_ident,[],4
 ret [d2,d3,a2,a3],28

/* hv_line: `call hv_line,[d2],8`, a0 = 13 points: the line through them, white on black, in the view's own path, its dark
 * line paint, and its white fill's paint, opaque while the line is drawn. Leaves the matrix mode at the pictures'.
 * Uses d0, d1, a0, a1, MDR. */
hv_line:
 mov (WH_PATH),d0
 clr d1
 mov 13,a1
 call vg_modify,[d2,d3,a2,a3],28
 mov VG_JOIN,d0
 mov VG_JOIN_BEVEL,d1
 call vg_seti,[d2,d3],12
 mov (WH_LINE),d2
 mov HV_EDGEW,d1
 call hv_mxl,[],4
 mov (WH_FILL),d0
 mov HV_WHITE,d1
 call vg_setcolor,[d2,d3],12
 mov (WH_FILL),d2
 mov HV_LINEW,d1
 call hv_mxl,[],4
 mov (WH_FILL),d0                 /* the Split toning page fills its shape with it */
 mov HV_FILL,d1
 call vg_setcolor,[d2,d3],12
 mov VG_JOIN,d0
 mov VG_JOIN_MITER,d1
 call vg_seti,[d2,d3],12
 mov 0x1100,d0
 mov 0x1401,d1                    /* IMAGE_USER_TO_SURFACE */
 call vg_seti,[d2,d3],12
 ret [d2],8

/* hv_mxl: `call hv_mxl,[],4`, d1 = the width (a float), d2 = the paint: the view's 13-point path as a line.
 * Keeps d2. Uses d0, d1, a0, a1, MDR. */
hv_mxl:
 mov 0x1110,d0                    /* VG_STROKE_LINE_WIDTH */
 call vg_setf,[d2,d3],12
 mov d2,d0
 mov 1,d1                         /* VG_STROKE_PATH */
 call vg_setpaint,[d2,d3],12
 mov (WH_PATH),d0
 mov 1,d1
 call vg_draw,[d2,d3,a2],20
 ret [],4

/* mw_img: `call mw_img,[d2,d3,a2,a3],40` (CPU 1), d0 = the wheel: 0 Color Mix's, 1 the H / S / L page's, d1 = 1..3 that page's
 * step, 4 Split toning -> d0 = its picture, 0 if there is none. That picture holds one of the four's colors (hs_now): for another they are painted again, in the same memory. The first call after the graphics open, or after the other wheel, frees the other one (on the camera the second found
 * no memory until the menu closed) and paints it (mw_gen) into memory of the graphics engine's and leaves both
 * in the camera's tables, as the camera does with its own art, so the camera frees them as it closes the graphics. The memory
 * without a picture: the engine refused it, no second try until then. The two places are the only ones of the 15 that no
 * page of this graphics mode uses: 2 is the mode's own, 1 the wheel's, 3 to 13 the Color Filter page's. */
 .set WH_MEMS, 15 * 4            /* from a picture's place in the camera's table to its memory's: WH_MEM0 - WH_IMG0 */
 .balign 4
hs_now:                           /* whose colors are in the picture: 0 Hue, 1 Saturation, 2 Luminance, 3 Split toning */
 .long 0
mw_img:
 mov d0,(12,sp)
 add -1,d1
 mov d1,(20,sp)
 mov MW_SIZE,d1
 cmp 0,d0
 beq 1f
 mov HS_H,d1                      /* the small ones over it */
 mov HS_SLOT,d0
1:
 mov d1,(16,sp)
 add WH_IMG0,d0
 mov d0,a3
 mov (a3),d0
 cmp 0,d0
 beq 6f
 mov (12,sp),d1
 cmp 0,d1
 beq 9f
 mov (20,sp),d1
 mov (hs_now),d2
 cmp d2,d1
 beq 9f
 call vg_fin,[d2,a2],12           /* other colors: the last frame may still be drawn from it */
 mov (a3),d0
 call vg_dimg,[d2,a2],12
 clr d0
 mov d0,(a3)
 mov (WH_MEMS,a3),a2
 mov 2,d0
 mov d0,(12,sp)
 bra 5f
6:
 mov (WH_MEMS,a3),d1
 cmp 0,d1
 bne 9f
 mov HS_SLOT,d0                   /* the other wheel's: there is no memory for both */
 mov (12,sp),d1
 cmp 0,d1
 beq 4f
 clr d0
4:
 add WH_IMG0,d0
 mov d0,a2
 mov (a2),d0
 cmp 0,d0
 beq 2f
 call vg_fin,[d2,a2],12           /* the last frame may still be drawn from it */
 mov (a2),d0
 call vg_dimg,[d2,a2],12
 clr d0
 mov d0,(a2)
2:
 mov (WH_MEMS,a2),d0
 cmp 0,d0
 beq 3f
 mov d0,a0
 call vg_free,[],4
 clr d0
 mov d0,(WH_MEMS,a2)
3:
 mov (16,sp),d0
 mov 4 * MW_SIZE,d1
 mul d1,d0
 mov (12,sp),d1
 cmp 0,d1
 beq 4f
 add HS_TABN,d0                   /* past the picture, the painter's own */
4:
 mov 128,d1
 call vg_mem,[d2],8
 mov a0,a2
 cmp 0,a2
 beq 8f
5:
 mov a2,d0                        /* the cached view -> the uncached */
 cmp 0xa0000000,d0
 bcc 1f
 add HV_UC,d0
1:
 mov d0,a0
 mov (12,sp),d0
 mov (20,sp),d1
 cmp 0,d0
 beq 4f
 mov d1,(hs_now)
4:
 call mw_gen,[d2,d3,a2,a3],104
 mov a2,(WH_MEMS,a3)
 mov MW_SIZE,d2
 mov (16,sp),d0
 mul d2,d0
 asl 2,d0
 mov d0,(4,sp)
 mov 7,d0
 mov d0,(8,sp)
 mov 1,d0                         /* VG_sRGBA_8888: A, B, G, R in memory, the bottom row first */
 mov d2,d1
 mov (16,sp),a1
 mov a2,a0
 call vg_cimgd,[d2,d3,a2,a3],36
 cmp 0,d0                         /* the loader's own checks (0x6105161a): none, or an error's number */
 beq 9f
 cmp 0x1004,d0
 beq 8f
 cmp 0x1001,d0
 beq 8f
 mov d0,(a3)
 bra 9f
8:
 clr d0
9:
 ret [d2,d3,a2,a3],40

/* mw_gen: `call mw_gen,[d2,d3,a2,a3],104`, a0 = where, d0 = the wheel, 0 Color Mix's, 1 the H / S / L page's, 2 that one's colors alone, over
 * one painted before, d1 = whose, 0 Hue, 1 Saturation, 2 Luminance, 3 Split toning: paints it, words (alpha
 * the low byte, then B, G, R), y up. A pixel is hue x K / 256 + W / 256. Color Mix, MW_SIZE x MW_SIZE: the background between gray
 * and the angle's full color by the radius, clear inside the inner ring, then the rim, the two rings, the lines between the
 * thirds and the ticks over it (mw_ln), then the outer edge and its shadow. Locals, x and y in half pixels from the middle:
 * (4) x, (8) y, (12) the radius in 1/16 pixels, (16) alpha, (20) K, (24) W, (28) the hue's place, (32) the wheel.
 * H / S / L and Split toning: one wheel, as little memory as it takes: the band on the outside, inside it the colors of one step or of Split
 * toning, and over the wheel Split toning's small ones (mw_cells). A step's colors are the bars' own (hv_s, hv_dy), the
 * other two sliders at 0, Split toning's go from gray to 3 / 4 of the band's: worked
 * out once for each pixel of radius, 12 sections x 4 words (the steps', Split toning's), behind the picture (HS_TAB), all four's. One pass over the
 * upper right quarter paints the wheel, mirrored. The 12 colors' sections, no ticks. (36) a color, alpha 255, (40) the distance from the line
 * between two sections, in 1/8 pixels, (44) the pixel's color where the band begins, (48) the section's colors at this radius, (52) the radius's, (56) the
 * band's color, (60) 4 x whose colors, (68) what is here: 1 more than the colors, 3 the band's color alone, (72) the quarter: 1 left,
 * 2 down, (76) the section in the upper right one, (80) the pixel there, (84) the radii. While those are made, (80) whose, (56) Split toning's way to the full tint, of 256, (48) the color at
 * 0 in hv_s, (52) the way to the next step, of 256, (60) the step, -5..5, (64) Luminance's change, (76) the section. */
 .macro MW_CIRCLE at              /* a white ring at radius \at, in 1/16 pixels */
 mov (12,sp),d0
 add -(\at),d0
 bge 84f
 not d0
 inc d0
84:
 lsr 1,d0
 cmp MW_RINGN,d0
 bcc 85f
 asl 2,d0
 add mw_ring,d0
 mov d0,a0
 call mw_ln,[],4
85:
 .endm
 .macro MW_FARAX to               /* d0 = the distance across from an axis (mw_ax) -> d2, or on to \to: no line or tick near */
 mov d0,d2
 add MW_TICKN - 1,d0
 cmp 2 * MW_TICKN - 1,d0
 bcc \to
 .endm
 .macro MW_CH at                  /* the hue's channel \at -> d0 */
 movbu (\at,a2),d0
 mul d2,d0
 add d3,d0
 lsr 8,d0
 .endm
/* HS_CH: the channel \at (0 R, 1 G, 2 B) of the colors at a0 and a1, d2 of 256 of the way, d3 brighter, 0..255 -> the pixel's. */
 .macro HS_CH at
 movhu (2 * \at,a0),d0
 exth d0
 movhu (2 * \at,a1),d1
 exth d1
 sub d0,d1
 mul d2,d1
 asr 8,d1
 add d1,d0
 add d3,d0
 cmp 255,d0
 bls 86f
 asr 31,d0                        /* below 0: 0, above 255: 255 */
 not d0
86:
 movbu d0,(39 - \at,sp)
 .endm
/* HS_ONE: color d0's pixel at a2, from this radius's colors at a1. Uses d0, a0. */
 .macro HS_ONE
 asl 4,d0
 add a1,d0
 mov d0,a0
 mov (a0),d0
 mov d0,(a2)
 .endm
/* HS_INTO: the channel \at of the pixels at a0 and a1, d2 of 16 of the way -> (44 + \at,sp). Uses d0, d1. */
 .macro HS_INTO at
 movbu (\at,a0),d0
 movbu (\at,a1),d1
 sub d0,d1
 mul d2,d1
 asr 4,d1
 add d1,d0
 movbu d0,(44 + \at,sp)
 .endm
mw_gen:
 mov a0,a3
 mov d0,(32,sp)
 mov d1,(80,sp)
 mov 16,d0
 mov d0,(12,sp)
 mov -MW_HALF,d0
 mov d0,(8,sp)
 mov (32,sp),d1
 cmp 0,d1
 beq 1f
 jmp 70f
1:
 mov -MW_HALF,d0
 mov (32,sp),d1
 cmp 0,d1
 beq 22f
 mov 1,d0
22:
 mov d0,(4,sp)
2:
 mov (4,sp),d0
 mov d0,d1
 mul d0,d1
 mov (8,sp),d0
 mov d0,d2
 mul d0,d2
 add d1,d2
 clr d1
 cmp MW_NEAR,d2                   /* inside the inner ring, or past the shadow: clear */
 bcs 23f
 cmp MW_FAR,d2
 bcs 20f
23:
 mov (32,sp),d0
 cmp 0,d0
 beq 26f
 jmp 29f                          /* nothing here: it is clear */
26:
 jmp 19f
20:
 asl 6,d2                         /* the radius: Newton's square root from the last pixel's */
 mov (12,sp),d3
3:
 mov d2,d0
 clr d1
 mov d1,mdr
 divu d3,d0
 mov d0,d1
 sub d3,d1
 inc d1
 cmp 2,d1
 bls 4f
 add d0,d3
 lsr 1,d3
 bra 3b
4:
 mov d3,(12,sp)
 mov (32,sp),d0
 cmp 0,d0
 beq 30f
 jmp 40f
30:
 mov (4,sp),d2                    /* the angle, 512 a turn: |y| / |x| or its inverse, then the octant */
 cmp 0,d2
 bge 5f
 not d2
 inc d2
5:
 mov (8,sp),d3
 cmp 0,d3
 bge 6f
 not d3
 inc d3
6:
 cmp d2,d3
 bhi 7f
 asl 8,d3
 clr d1
 mov d1,mdr
 divu d2,d3
 add mw_atan,d3
 mov d3,a0
 movbu (a0),d0
 bra 8f
7:
 asl 8,d2
 clr d1
 mov d1,mdr
 divu d3,d2
 add mw_atan,d2
 mov d2,a0
 movbu (a0),d1
 mov 128,d0
 sub d1,d0
8:
 mov (4,sp),d1
 cmp 0,d1
 bge 9f
 mov 256,d1
 sub d0,d1
 mov d1,d0
9:
 mov (8,sp),d1
 cmp 0,d1
 bge 10f
 mov 512,d1
 sub d0,d1
 mov d1,d0
10:
 and 511,d0
 mov d0,d1
 add d0,d0
 add d1,d0
 add mw_hue,d0
 mov d0,(28,sp)
 mov (12,sp),d0                   /* the background: K, W, alpha */
 add -MW_LOW,d0
 mov MW_SATK,d1
 mul d1,d0
 asr 10,d0
 add MW_SAT0,d0
 cmp MW_SAT0,d0
 bge 11f
 mov MW_SAT0,d0
11:
 cmp MW_SAT1,d0
 ble 12f
 mov MW_SAT1,d0
12:
 mov d0,(20,sp)
 mov MW_GREYK,d1
 mul d1,d0
 mov MW_GREY0,d1
 sub d0,d1
 mov d1,(24,sp)
31:
 mov (12,sp),d0                   /* its alpha: none to all over the pixel at the inner ring */
 add 8 - MW_IN,d0
 bge 13f
 clr d0
13:
 asl 4,d0
 cmp 255,d0
 ble 14f
 mov 255,d0
14:
 mov d0,(16,sp)
 mov (32,sp),d0                   /* its rim is a part of its own */
 cmp 0,d0
 bne 15f
 mov (12,sp),d0
 lsr 1,d0
 add -MW_RIM,d0
 blt 15f
 cmp MW_RIMN - 1,d0
 bls 16f
 mov MW_RIMN - 1,d0
16:
 asl 2,d0
 add mw_rim,d0
 mov d0,a0
 call mw_ln,[],4
15:
 MW_CIRCLE MW_IN
 MW_CIRCLE MW_ZERO
 mov (32,sp),d0
 cmp 0,d0
 beq 32f
 mov (40,sp),d0
 cmp MW_DIVN,d0
 bcc 26f
 mov (12,sp),d1
 cmp MW_IN,d1                     /* not into the clear middle */
 bcs 26f
 asl 2,d0
 add mw_div,d0
 mov d0,a0
 call mw_ln,[],4
 jmp 26f
32:
 mov (4,sp),d0                    /* blue's tick, and up from the middle the line across from it */
 asl 2,d0
 MW_FARAX 24f
 mov (8,sp),d1
 call mw_ax,[],4
24:
 mov (8,sp),d0                    /* red's: 0.866 y - 0.5 x across, -0.866 x - 0.5 y along */
 mov 3547,d1
 mul d1,d0
 mov (4,sp),d1
 asl 11,d1
 sub d1,d0
 asr 10,d0
 MW_FARAX 25f
 mov (4,sp),d1
 mov -887,d0
 mul d0,d1
 mov (8,sp),d0
 asl 9,d0
 sub d0,d1
 call mw_ax,[],4
25:
 mov (8,sp),d0                    /* green's: 0.866 y + 0.5 x across, 0.866 x - 0.5 y along */
 mov 3547,d1
 mul d1,d0
 mov (4,sp),d1
 asl 11,d1
 add d1,d0
 asr 10,d0
 MW_FARAX 26f
 mov (4,sp),d1
 mov 887,d0
 mul d0,d1
 mov (8,sp),d0
 asl 9,d0
 sub d0,d1
 call mw_ax,[],4
26:
 mov (12,sp),d0                   /* the outer edge: its alpha, and the color's part in it, of 256; the rest is the shadow */
 lsr 1,d0
 add -MW_EDGE,d0
 blt 18f
 asl 2,d0
 add mw_edge,d0
 mov d0,a0
 mov (a0),d0
 mov d0,d1
 and 255,d1
 mov d1,(16,sp)
 lsr 8,d0
 mov (20,sp),d1
 mul d0,d1
 lsr 8,d1
 mov d1,(20,sp)
 mov (24,sp),d1
 mul d0,d1
 lsr 8,d1
 mov d1,(24,sp)
18:
 mov (28,sp),a2
 mov (20,sp),d2
 mov (24,sp),d3
 MW_CH 2
 mov d0,d1
 asl 8,d1
 MW_CH 1
 or d0,d1
 asl 8,d1
 MW_CH 0
 or d0,d1
 asl 8,d1
 mov (16,sp),d0
 or d0,d1
19:
 mov d1,(a3)
 mov (32,sp),d0
 cmp 0,d0
 beq 29f
 jmp 69f
29:
 add 4,a3
 mov (4,sp),d0
 add 2,d0
 mov d0,(4,sp)
 cmp MW_HALF,d0
 bgt 21f
 jmp 2b
21:
 mov (32,sp),d0
 cmp 0,d0
 beq 27f
 add 2 * MW_SIZE,a3               /* to the middle of the next row */
27:
 mov (8,sp),d0
 add 2,d0
 mov d0,(8,sp)
 cmp MW_HALF,d0
 bgt 22f
 jmp 1b
22:
 ret [d2,d3,a2,a3],104
40:                               /* H / S / L */
 cmp 2,d0
 bne 41f
 cmp HS_BACK,d3
 bcs 41f
 jmp 29b                          /* the band is there */
41:                               /* the section, from the first 45 degrees' (a line at 15 and one at 45) */
 mov (4,sp),d2
 mov (8,sp),d3
 mov 0,a0
 cmp d2,d3
 bls 43f
 mov d2,d0
 mov d3,d2
 mov d0,d3
 mov 1,a0
43:
 mov d2,d0                        /* the distance from the one at 45: 0.707 (x - y) */
 sub d3,d0
 mov 724,d1
 mul d1,d0
 asr 8,d0
 mov d0,(40,sp)
 mov 989,d1                       /* from the one at 15: 0.966 y - 0.259 x, above 0 past it */
 mul d1,d3
 mov 265,d1
 mul d1,d2
 sub d2,d3
 mov 1,d1                         /* d1 = the section, counted from the right, counterclockwise */
 asr 8,d3
 bge 44f
 clr d1
 not d3
 inc d3
44:
 cmp d0,d3
 bge 45f
 mov d3,(40,sp)
45:
 cmp 0,a0
 beq 46f
 mov 3,d0
 sub d1,d0
 mov d0,d1
46:
 mov d1,(76,sp)
 mov (12,sp),d2
 mov d2,d0                        /* the radius's colors */
 add -HS_RAD0,d0
 bge 47f
 clr d0
47:
 lsr 4,d0
 mov 12 * 16,d1
 mul d1,d0
 mov (84,sp),d1
 add d1,d0
 mov d0,(52,sp)
 mov 1,d3                         /* what is here */
 mov (40,sp),d0
 cmp MW_DIVN,d0
 bcs 51f
 mov d2,d0
 add -HS_BACK,d0
 cmp 2 * MW_EDGE - HS_BACK,d0
 bcc 48f
 mov 3,d3
 bra 51f
48:
 mov d2,d0
 add -(MW_IN + 2 * MW_RINGN),d0
 cmp HS_RIM - MW_IN - 2 * MW_RINGN,d0
 bcc 51f
 mov d2,d0
 add 2 * MW_RINGN - MW_ZERO,d0
 cmp 4 * MW_RINGN,d0
 bcs 51f
 mov (52,sp),d0
 mov (60,sp),d1
 add d1,d0
 mov d0,a1
 mov (76,sp),d1
 mov 3,d0                         /* upper right */
 sub d1,d0
 mov a3,a2
 HS_ONE
 mov (4,sp),d2
 asl 2,d2
 mov 9,d0                         /* upper left: 12 is 0 */
 add d1,d0
 cmp 12,d0
 bne 52f
 clr d0
52:
 sub d2,a2
 HS_ONE
 mov (8,sp),d0
 mov 4 * MW_SIZE,d3
 mul d3,d0
 mov a3,a2
 sub d0,a2
 mov 3,d0                         /* lower right */
 add d1,d0
 HS_ONE
 sub d2,a2
 mov 9,d0                         /* lower left */
 sub d1,d0
 HS_ONE
 jmp 29b
51:
 mov d3,(68,sp)
60:                               /* the four quarters' pixels: 3, 2, 1, 0 */
 mov a3,(80,sp)
 mov 3,d0
 mov d0,(72,sp)
61:
 mov (76,sp),d1
 mov (80,sp),a3
 mov (72,sp),d2
 btst 1,d2
 beq 62f
 mov 6,d0
 sub d1,d0
 mov d0,d1
 mov (4,sp),d0
 asl 2,d0
 sub d0,a3
62:
 btst 2,d2
 beq 63f
 mov 12,d0
 sub d1,d0
 mov d0,d1
 mov (8,sp),d0
 mov 4 * MW_SIZE,d3
 mul d3,d0
 sub d0,a3
63:
 mov 15,d0                        /* the colors: from the top, clockwise */
 sub d1,d0
 cmp 12,d0
 bcs 64f
 add -12,d0
64:
 asl 2,d0
 mov d0,d1
 add hs_rim,d1
 mov d1,(56,sp)
 asl 2,d0
 mov (52,sp),d1
 add d1,d0
 mov d0,(48,sp)
 mov (68,sp),d2
 cmp 1,d2
 beq 54f
 mov (56,sp),a0
 mov (a0),d0
 mov d0,(a3)
69:
 mov (72,sp),d0
 add -1,d0
 mov d0,(72,sp)
 bge 61b
 mov (80,sp),a3
 jmp 29b
54:                               /* more than the colors */
 mov 255,d0
 mov d0,(16,sp)
 inc d0
 mov d0,(20,sp)
 clr d0
 mov d0,(24,sp)
 mov (48,sp),d0
 mov (60,sp),d1
 add d1,d0
 mov d0,a0
 inc d0
 mov d0,(28,sp)
 mov (12,sp),d2
 add -HS_RIM,d2
 bgt 56f
 jmp 31b
56:                               /* over a pixel, into the band's color */
 mov (56,sp),a1
 cmp 16,d2
 blt 58f
 inc a1
 mov a1,(28,sp)
 jmp 15b
58:
 HS_INTO 1
 HS_INTO 2
 HS_INTO 3
 mov sp,a0
 add 45,a0
 mov a0,(28,sp)
 jmp 15b

70:                               /* the colors by the radius */
 mov a3,a2
 add HS_TAB,a2
 mov a2,(84,sp)
 cmp 2,d1
 bne 79f
 jmp 77f
79:
 mov 255,d0
 mov d0,(36,sp)
 mov a3,a0
 call mw_cells,[d2,d3,a2,a3],32
 mov HS_RAD0 + 8,d0
 mov d0,(12,sp)
71:
 mov (12,sp),d2                   /* how far out: the step, and the way to the next of 256 */
 add -MW_LOW,d2
 bge 72f
 clr d2
72:
 mov HS_STEPK,d0
 mul d0,d2
 lsr 10,d2
 cmp 2560,d2
 bls 73f
 mov 2560,d2
73:
 mov d2,d0                        /* a tenth of it */
 mov 205,d1
 mul d1,d0
 lsr 11,d0
 mov d0,(56,sp)
 mov d2,d0
 lsr 8,d0
 add -5,d0
 mov d0,(60,sp)
 and 255,d2
 mov d2,(52,sp)
 clr d0
74:
 mov d0,(76,sp)
 mov d0,d3
 mov 11 * 11 * 6,d1
 mul d1,d0
 add hv_s + (5 * 11 + 5) * 6,d0
 mov d0,(48,sp)
 mov 11,d1                        /* Luminance's change there */
 mul d1,d3
 mov (60,sp),d0
 add d0,d3
 add d3,d3
 add hv_dy + 5 * 2,d3
 mov d3,a0
 mov (52,sp),d2
 movhu (a0),d0
 exth d0
 movhu (2,a0),d1
 exth d1
 sub d0,d1
 mul d2,d1
 asr 8,d1
 add d1,d0
 mov d0,(64,sp)
 mov 4,d0
75:
 mov d0,(44,sp)
 clr d3                           /* d1 = from a step's color to the next one's */
 mov 11 * 6,d1
 cmp 4,d0
 beq 76f
 mov 6,d1
 cmp 8,d0
 beq 76f
 clr d1
 mov (64,sp),d3
76:
 mov (60,sp),d0
 mul d1,d0
 mov (48,sp),d2
 add d2,d0
 mov d0,a0
 add d1,d0
 mov d0,a1
 mov (52,sp),d2
 HS_CH 0
 HS_CH 1
 HS_CH 2
 mov (36,sp),d0
 mov d0,(a2)
 add 4,a2
 mov (44,sp),d0
 add 4,d0
 cmp 16,d0
 bne 75b
 mov (76,sp),d0                   /* Split toning's: from gray to 3 / 4 of the band's */
 asl 2,d0
 add hs_rim,d0
 mov d0,a0
 mov sp,a1
 add 36,a1
 mov 3,d3
78:
 inc a0
 inc a1
 movbu (a0),d0
 mov 3,d1
 mul d1,d0
 lsr 2,d0
 add -SP_GRAY,d0
 mov (56,sp),d1
 mul d1,d0
 asr 8,d0
 add SP_GRAY,d0
 movbu d0,(a1)
 add -1,d3
 bne 78b
 mov (36,sp),d0
 mov d0,(a2)
 add 4,a2
 mov (76,sp),d0
 inc d0
 cmp 12,d0
 bne 74b
 mov (12,sp),d0
 add 16,d0
 mov d0,(12,sp)
 cmp HS_BACK + 16,d0
 bge 77f
 jmp 71b
77:
 mov (80,sp),d0
 asl 2,d0
 mov d0,(60,sp)
 mov 16,d0
 mov d0,(12,sp)
 mov 1,d0
 mov d0,(8,sp)
 add 2 * MW_SIZE * MW_SIZE + 2 * MW_SIZE,a3
 jmp 1b

/* mw_cells: `call mw_cells,[d2,d3,a2,a3],32` from mw_gen, a0 = the H / S / L page's picture: clears it and paints its small ones, SP_CELL
 * pixels square (mw_cell, by the distance from the middle), eight in a row over the wheel, then the rest: 0..11 a ring in each of the band's
 * colors, ST_NONE the white one, SP_DOT the white dot, SP_GRAYN all Split toning's gray. Locals: (4) which one, (8) its color. Uses d0, d1, a0, a1, MDR. */
 .macro SP_CH at                  /* the color's channel \at, with the black and white round it */
 movbu (\at,a1),d0
 movbu (2,a0),d1
 mul d1,d0
 lsr 8,d0
 movbu (1,a0),d1
 add d1,d0
 movbu d0,(\at,a2)
 .endm
mw_cells:
 mov a0,a3
 mov a3,a2
 clr d0
 mov HS_TAB / 32,d1
1:
 mov d0,(a2)
 mov d0,(4,a2)
 mov d0,(8,a2)
 mov d0,(12,a2)
 mov d0,(16,a2)
 mov d0,(20,a2)
 mov d0,(24,a2)
 mov d0,(28,a2)
 add 32,a2
 add -1,d1
 bne 1b
 add 4 * MW_SIZE * MW_SIZE,a3
 mov d0,(4,sp)
 mov hs_rim,d0
 mov d0,(8,sp)
2:
 mov a3,a2
 mov 1 - SP_CELL,d3               /* in half pixels */
3:
 mov 1 - SP_CELL,d2
4:
 mov (4,sp),d0
 cmp SP_GRAYN,d0
 bne 8f
 mov SP_GRAY * 0x1010100 + 255,d0
 mov d0,(a2)
 bra 7f
8:
 mov d2,d0
 mul d0,d0
 mov d3,d1
 mul d1,d1
 add d1,d0
 lsr 3,d0
 cmp SP_CELLN,d0
 bcc 7f
 mov (4,sp),d1
 cmp SP_DOT,d1
 beq 5f
 cmp SP_DOTN,d0                   /* a ring */
 bcs 7f
 bra 6f
5:
 cmp SP_DOTN,d0
 bcc 7f
6:
 asl 2,d0
 add mw_cell,d0
 mov d0,a0
 mov (8,sp),a1
 SP_CH 1
 SP_CH 2
 SP_CH 3
 movbu (a0),d0
 movbu d0,(a2)
7:
 add 4,a2
 add 2,d2
 cmp SP_CELL,d2
 blt 4b
 add 4 * MW_SIZE - 4 * SP_CELL,a2
 add 2,d3
 cmp SP_CELL,d3
 blt 3b
 mov (8,sp),d0
 add 4,d0
 mov d0,(8,sp)
 mov (4,sp),d0
 inc d0
 mov d0,(4,sp)
 mov 4 * SP_CELL,d1
 cmp 8,d0
 bne 1f
 mov 4 * (MW_SIZE * SP_CELL - 7 * SP_CELL),d1     /* the second row */
1:
 add d1,a3
 cmp SP_GRAYN,d0
 bls 2b
 ret [d2,d3,a2,a3],32

/* mw_ax: `call mw_ax,[],4` from mw_gen (its locals, 4 further on): Color Mix's line between two thirds and the tick across from
 * it. d2 = the distance across from both, in 1/8 pixels, signed, below MW_TICKN either way, d1 = along, above 0 on the
 * line's side. Uses d0..d3, a0, a2. */
mw_ax:
 mov d2,d0
 cmp 0,d0
 bge 1f
 not d0
 inc d0
1:
 cmp 0,d1
 ble 2f
 cmp MW_DIVN,d0
 bcc 9f
 mov (16,sp),d1
 cmp MW_IN,d1                     /* not into the clear middle */
 bcs 9f
 asl 2,d0
 add mw_div,d0
 mov d0,a0
 jmp mw_ln
2:
 mov (16,sp),d1                   /* the tick: how far past its middle line, lengthwise too */
 add -MW_ZERO,d1
 bge 3f
 not d1
 inc d1
3:
 lsr 1,d1
 add -MW_TICKL,d1
 cmp d1,d0
 bge 4f
 mov d1,d0
4:
 cmp MW_TICKN,d0
 bcc 9f
 asl 2,d0
 add mw_tick,d0
 mov d0,a0
 jmp mw_ln
9:
 ret [],4

/* mw_ln: `call mw_ln,[],4` from mw_gen (its locals, 4 further on): a line's word at a0 over the pixel: what it leaves
 * uncovered of 255, its gray, its share of the hue's full color. Keeps a0. Uses d0..d3, a2. */
mw_ln:
 mov (a0),d0
 and 255,d0
 cmp 255,d0
 beq 1f                           /* nothing of the line here */
 mov (20,sp),d2
 mov 255,d1
 sub d2,d1
 mul d0,d1
 lsr 8,d1
 mov 255,d3
 sub d1,d3                        /* the alpha with the line over it */
 mov d3,(20,sp)
 mul d2,d0
 clr d1
 mov d1,mdr
 divu d3,d0                       /* the color's part in it, of 256 */
 mov d0,a2
 mov (a0),d1
 lsr 16,d1
 asl 8,d1
 clr d0
 mov d0,mdr
 divu d3,d1
 mov a2,d0
 mov (24,sp),d2
 mul d0,d2
 lsr 8,d2
 add d1,d2
 mov d2,(24,sp)
 mov (a0),d1
 and 0xff00,d1
 mov 255,d0
 mul d0,d1
 clr d0
 mov d0,mdr
 divu d3,d1
 mov a2,d0
 mov (28,sp),d2
 mul d0,d2
 lsr 8,d2
 add d1,d2
 mov d2,(28,sp)
1:
 ret [],4

 .balign 4
hv_mxid:                          /* the color wheel's red, green and blue dots */
 .short 353, 361, 357
 .balign 32                       /* cache lines of its own: written and read uncached only */
hv_mxs:                           /* the Color Mix page, CPU 0 to CPU 1 (mx_pub): 1 = on it, the chosen color, then x, y a dot */
 .space 32

.section .hook_hvw,"ax"
 jmp hv_wbg                       /* stock 0x61050dbf: call 0x61051804,[d2,d3,a2],32 (5 B) */
.section .hook_hv,"ax"
 jmp hv_c13                       /* stock 0x61050bbb: call 0x610502fc,[],16 (5 B) */
