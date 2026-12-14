/* ================================================================== our pages' titles in the camera's font (#159)
 * Owner (2026-12-13): "lets fix the titles now but lets see if we can do it via issue #159"; then (camera-titles-1,
 * "the titles work"): "Can we update all the custom titles? also the new sliders (halation, grain, noise) they should
 * go screen edge to screen edge like all the other color profile adjustments" (and the H/S/L, Split Tone hints too).
 * The camera draws its own slider titles ("Contrast", "Sharpness") as text: DrawText 0x610e7818 (a0 the GUI's gc, d0 a
 * 24-byte style, d1 a UTF-16 string, a1 a box {x1, y1, x2, y2}; entered `call ..,[d2,d3,a2,a3],16`, as DrawTextById
 * 0x610eaf25 does), colour 13, edge 7, centred in a box of 409 x 61 at (245, 446) (om-emu's draw log). The screens our
 * pictures are on have no text object of ours, so the text is drawn here: at the end of the camera's picture-object
 * draw (0x610dabe4, reached after every picture it draws; (28,sp) the gc, its origin the object's corner negated
 * (gc + 12), its clip the object's box on the screen (gc + 24: x1, y1, x2, y2); (68,sp), (70,sp) the object's width and
 * height less 1; (32,sp) / (20,sp) the object's picture table and state: the picture id at (12, table + 16 state)).
 * The wheel screen's guide (HB_W x HB_PH, GDESC holding our buffer hb_cur):
 *   - a row page (pg_key): its title (pg_tptr), centred on the screen's middle (rear 450 of 900, viewfinder 400 of 800,
 *     as the camera's titles), 6 rows under the camera's title box so its letters stay inside the object (redrawn with
 *     it); then the slider band (card/mkrowpage.py GROUND) out to the screen's edges and under the page to the screen's
 *     bottom (y 510..599, as the camera's own band; the camera does not draw the wheel screen's frame there, owner's
 *     camera 2026-12-13): the tile rt_bandd drawn by the camera's picture draw 0x610eaf3d (a0 gc, d0 / d1 x / y in the
 *     object, a1 -> -> the picture's descriptor, (4,sp) / (8,sp) w / h, (12,sp) 0) with the clip set to each part in
 *     turn, then put back;
 *   - the H / S / L bar (hb_key) and the Split toning bar (st_key): the INFO hint's word ("H/S/L", "Split Tone"),
 *     right-aligned to the INFO key (card/mkhbar.py hint_layout; the picture leaves the word's place clear).
 * The H&S screen's guide (object 180 x 120) on our curve pages (cv_on 1..3, the picture 16247 / 16248): "Curves" (Tone,
 * RGB) or "Color Mix" (Mix), where rgbpics.titled had it (its title rows left clear).
 * Every page redraw starts with a whole-screen clear (om-emu's draw log), so nothing drawn here outlives its page.
 * DrawText's iterator skip count is never set by DrawText itself (om-emu docs/om1-text-spec.md section 9, H-STACK):
 * the stack below is zeroed first, as om-emu's harness does. d2, d3, a2, a3 kept (static words: the GUI task only).
 * A `call f,[d2,d3,a2,a3],N` frame has N - 16 bytes free at (0,sp) (the registers above them).
 * Elsewhere (every other picture of every screen): a few compares and the stock instructions. */
/* RT_DT, RT_PD, RT_PE, RT_BACK: editor.ld */
.set RT_SCRH, 600                  /* the screen's height (rear and viewfinder) */
.set RT_LIFT, 24                   /* rows the clip's top is lifted for the text */
.set RT_XSPLIT, 30                 /* the page object's x: the viewfinder's 5 below this, the rear's 55 above (build.py) */

.section .hook_rt,"ax"
 jmp rt_draw                       /* stock 0x610dabe4: mov (36,sp),a0; mov a3,a1; call 0x610e59ef,[],4 */
 nop
 nop
 nop
 nop
 nop

.section .ext16,"ax"
 .balign 4
rt_sv:                            /* d2, d3, a2, a3 as they came */
 .long 0, 0, 0, 0
rt_clip:                          /* the gc's clip, while the band is drawn */
 .long 0, 0
rt_box:
 .short 0, 0, 0, 0
rt_ctop:                          /* the clip's top, while rt_text draws */
 .long 0
rt_rg:                            /* the band's three parts: x1, y1, x2, y2 each */
 .short 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
rt_style:                         /* colour 13, 15, 15, centred both ways, no margins, edge 7: the slider titles' */
 .long 13, 15, 15
 .byte 1, 1
 .short 0, 0, 0, 0
 .byte 7, 0
rt_styler:                        /* the same, right-aligned (the hints) */
 .long 13, 15, 15
 .byte 2, 1
 .short 0, 0, 0, 0
 .byte 7, 0
rt_cbox:                          /* the curve pages' title: the camera's title box (y 446) over the object (x 360 / 310, y 458) */
 .short -115, -12, 294, 49
rt_s_curves:
 .short 'C', 'u', 'r', 'v', 'e', 's', 0
rt_s_mix:
 .short 'C', 'o', 'l', 'o', 'r', ' ', 'M', 'i', 'x', 0
rt_s_hsl:
 .short 'H', '/', 'S', '/', 'L', 0
rt_s_st:
 .short 'S', 'p', 'l', 'i', 't', ' ', 'T', 'o', 'n', 'e', 0
 .balign 2

rt_draw:
 mov d2,(rt_sv)
 mov d3,(rt_sv + 4)
 mov a2,(rt_sv + 8)
 mov a3,(rt_sv + 12)
 mov PG_CAMT,d0
 cmp 0,d0
 beq 99f
 mov (28,sp),a2                   /* the gc */
 movhu (68,sp),d0
 movhu (70,sp),d1
 cmp HB_W - 1,d0                  /* the wheel screen's guide */
 bne 50f
 cmp HB_PH - 1,d1
 bne 99f
 mov GDESC,a0
 mov (16,a0),d0
 mov (hb_cur),d1
 cmp d0,d1
 bne 99f
 movhu (12,a2),d2                 /* d2 = the object's x on the screen, d3 its y */
 exth d2
 not d2
 inc d2
 movhu (14,a2),d3
 exth d3
 not d3
 inc d3
 mov (pg_key),d0
 cmp -1,d0
 bne 10f
 mov (hb_key),d0
 cmp -1,d0
 bne 20f
 mov (st_key),d0
 cmp -1,d0
 bne 30f
 bra 99f
10:                               /* a row page: its title, then the band */
 movbu (pg_key + 1),d0
 cmp PG_NP,d0
 bcc 99f
 asl2 d0
 mov pg_tptr,a0
 add d0,a0
 mov (a0),a3
 mov 400,d0                       /* the screen's middle: the viewfinder's 800 or the rear's 900 */
 cmp RT_XSPLIT,d2
 blt 11f
 mov 450,d0
11:
 sub d2,d0
 add -205,d0
 movhu d0,(rt_box)
 add 409,d0
 movhu d0,(rt_box + 4)
 mov pg_tbox,a0                   /* its rows */
 movhu (2,a0),d0
 movhu d0,(rt_box + 2)
 movhu (6,a0),d0
 movhu d0,(rt_box + 6)
 mov rt_style,d0
 mov rt_box,d1
 call rt_text,[d2,d3,a2,a3],20
 mov PG_CAMN,d0                   /* its note ("not shown live"), right-aligned at the page's right edge */
 cmp 0,d0
 beq 12f
 movbu (pg_key + 1),d0
 asl2 d0
 mov pg_nptr,a0
 add d0,a0
 mov (a0),a3
 cmp 0,a3
 beq 12f
 mov RT_NOTE_R,d0
 movhu d0,(rt_box + 4)
 add -500,d0
 movhu d0,(rt_box)
 mov rt_styler,d0
 mov rt_box,d1
 call rt_text,[d2,d3,a2,a3],20
12:
 call rt_band,[d2,d3,a2,a3],48
 bra 99f
20:                               /* the H / S / L bar's hint */
 mov rt_s_hsl,a3
 mov RT_HSL_R,d0
 bra 31f
30:                               /* the Split toning bar's hint */
 mov rt_s_st,a3
 mov RT_ST_R,d0
31:
 movhu d0,(rt_box + 4)
 add -400,d0
 movhu d0,(rt_box)
 mov -7,d0                        /* its baseline at the hint's row 40 (screen y 504) */
 movhu d0,(rt_box + 2)
 mov 54,d0
 movhu d0,(rt_box + 6)
 mov rt_styler,d0
 mov rt_box,d1
 call rt_text,[d2,d3,a2,a3],20
 bra 99f
50:                               /* the H&S screen's guide on our curve pages */
 cmp 179,d0
 bne 99f
 cmp 119,d1
 bne 99f
 mov (cv_on),d2
 cmp 0,d2
 beq 99f
 mov (32,sp),a0                   /* the picture: 16247 / 16248 (our titled guides, cv_ic) */
 mov (a0),a0
 mov (20,sp),a1
 movbu (a1),d1
 asl 4,d1
 add d1,a0
 movhu (12,a0),d1
 cmp 16247,d1
 beq 51f
 cmp 16248,d1
 bne 99f
51:
 mov rt_s_curves,a3
 cmp 2,d2
 bne 52f
 mov rt_s_mix,a3
52:
 mov rt_style,d0
 mov rt_cbox,d1
 call rt_text,[d2,d3,a2,a3],20
99:
 mov (rt_sv),d2
 mov (rt_sv + 4),d3
 mov (rt_sv + 8),a2
 mov (rt_sv + 12),a3
 mov (36,sp),a0                   /* the stock instructions */
 mov a3,a1
 call RT_PE,[],4
 jmp RT_BACK

/* rt_text: `call rt_text,[d2,d3,a2,a3],20`: a2 the gc, a3 the string, d0 the style, d1 the box: DrawText, the stack
 * below zeroed first (H-STACK); the clip's top lifted RT_LIFT rows for it (the camera's title box starts 18 rows over
 * our page; owner's camera-titles-2 photo: the letters' tops cut at the object's top), then put back. What is drawn
 * over the object is drawn again the same at its next draw, and a page change clears the whole screen. */
rt_text:
 mov d0,d2
 mov d1,d3
 movhu (26,a2),d0
 mov d0,(rt_ctop)
 add -RT_LIFT,d0
 movhu d0,(26,a2)
 mov sp,a1
 mov a1,a0
 add -1024,a0
 clr d1
1:
 mov d1,(a0)
 add 4,a0
 cmp a1,a0
 bcs 1b
 mov d2,d0
 mov d3,a1
 mov a3,d1
 mov a2,a0
 call RT_DT,[d2,d3,a2,a3],16
 mov (rt_ctop),d0
 movhu d0,(26,a2)
 ret [d2,d3,a2,a3],20

/* rt_band: `call rt_band,[d2,d3,a2,a3],48`: a2 the gc, d2 / d3 the page object's x / y on the screen. The band (from
 * the page's row RT_BTOP to the screen's bottom) left of the page, right of it to the screen's edge, and under it:
 * each part as the clip, the tile drawn over it in rows and columns (in object coordinates), then the clip put back.
 * Frame: (4..12) the draw's arguments, (16) x, (20) y, (28) the part. */
rt_band:
 mov (24,a2),d0
 mov d0,(rt_clip)
 mov (28,a2),d0
 mov d0,(rt_clip + 4)
 mov rt_rg,a3
 mov d3,d1                        /* the band's top */
 add RT_BTOP,d1
 clr d0                           /* left: 0 .. x - 1 */
 movhu d0,(a3)
 movhu d1,(2,a3)
 mov d2,d0
 add -1,d0
 movhu d0,(4,a3)
 mov RT_SCRH - 1,d0
 movhu d0,(6,a3)
 mov d2,d0                        /* right: x + HB_W .. the screen's edge */
 add HB_W,d0
 movhu d0,(8,a3)
 movhu d1,(10,a3)
 mov 799,d0
 cmp RT_XSPLIT,d2
 blt 1f
 mov 899,d0
1:
 movhu d0,(12,a3)
 mov RT_SCRH - 1,d0
 movhu d0,(14,a3)
 movhu d2,(16,a3)                 /* under: x .. x + HB_W - 1, from the page's bottom */
 mov d3,d0
 add HB_PH,d0
 movhu d0,(18,a3)
 mov d2,d0
 add HB_W - 1,d0
 movhu d0,(20,a3)
 mov RT_SCRH - 1,d0
 movhu d0,(22,a3)
 clr d0
 mov d0,(28,sp)                   /* the part */
2:
 mov (28,sp),d0
 asl 3,d0
 mov rt_rg,a3
 add d0,a3
 movhu (a3),d0                    /* x1 > x2 or y1 > y2: nothing */
 movhu (4,a3),d1
 exth d0
 exth d1
 cmp d0,d1
 blt 7f
 movhu (2,a3),d0
 movhu (6,a3),d1
 exth d0
 exth d1
 cmp d0,d1
 blt 7f
 mov (a3),d0                      /* the clip */
 mov d0,(24,a2)
 mov (4,a3),d0
 mov d0,(28,a2)
 movhu (2,a3),d0
 exth d0
 mov d0,(20,sp)                   /* y */
3:
 movhu (a3),d0
 exth d0
 mov d0,(16,sp)                   /* x */
4:
 mov RT_TW,d0
 mov d0,(4,sp)
 mov RT_TH,d0
 mov d0,(8,sp)
 clr d0
 mov d0,(12,sp)
 mov (20,sp),d1
 sub d3,d1
 mov (16,sp),d0
 sub d2,d0
 mov rt_bandp,a1
 mov a2,a0
 call RT_PD,[d2,d3,a2,a3],40      /* a3 (the part) kept */
 mov (16,sp),d0
 add RT_TW,d0
 mov d0,(16,sp)
 movhu (4,a3),d1
 exth d1
 cmp d1,d0
 ble 4b
 mov (20,sp),d0
 add RT_TH,d0
 mov d0,(20,sp)
 movhu (6,a3),d1
 exth d1
 cmp d1,d0
 ble 3b
7:
 mov (28,sp),d0
 inc d0
 mov d0,(28,sp)
 cmp 3,d0
 bne 2b
 mov (rt_clip),d0
 mov d0,(24,a2)
 mov (rt_clip + 4),d0
 mov d0,(28,a2)
 ret [d2,d3,a2,a3],48
