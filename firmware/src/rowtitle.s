/* ================================================================== the row pages' titles in the camera's font (#159)
 * Owner (2026-12-13): "lets fix the titles now but lets see if we can do it via issue #159". The camera draws its own
 * slider titles ("Contrast", "Sharpness") as text: DrawText 0x610e7818 (a0 the GUI's gc, d0 a 24-byte style, d1 a
 * UTF-16 string, a1 a box {x1, y1, x2, y2}; entered `call ..,[d2,d3,a2,a3],16`, as DrawTextById 0x610eaf25 does),
 * colour 13, edge 7, centred in a box of 409 x 61 at (245, 446) (om-emu's draw log). The wheel screen, where the row
 * pages live, has no text object (its 11 picture objects are built by a fixed loop, 0x61176e92), so the title is drawn
 * here: at the end of the camera's picture-object draw (0x610dabe4, reached after every picture it draws; (28,sp) the
 * gc, its origin the object's corner, (64..70,sp) the drawn rectangle in the object's own coordinates), when the
 * picture just drawn is our row page (pg_key set, the guide's descriptor GDESC holding our buffer hb_cur, the
 * rectangle the page's HB_W x HB_PH). The box (card/mkrowpage.py TITLE_BOX) lies inside the guide's object, so the
 * title is redrawn with every redraw of the page and goes with it. The wheel screen draws no other text, so the gc
 * keeps the menu's font (the slider titles'). DrawText's iterator skip count is never set by DrawText itself
 * (om-emu docs/om1-text-spec.md section 9, H-STACK): the stack below is zeroed first, as om-emu's harness does.
 * Elsewhere (every other picture of every screen): five compares and the stock instructions. */
/* RT_DT (DrawText 0x610e7818), RT_PE (the stock call at the hook, 0x610e59ef), RT_BACK (0x610dabee): editor.ld */

.section .hook_rt,"ax"
 jmp rt_draw                       /* stock 0x610dabe4: mov (36,sp),a0; mov a3,a1; call 0x610e59ef,[],4 */
 nop
 nop
 nop
 nop
 nop

.section .ext16,"ax"
 .balign 4
rt_d0:                            /* d0, d1 as they came (kept for the stock call) */
 .long 0
rt_d1:
 .long 0
rt_n:                             /* titles drawn, this power-on (the debug log) */
 .long 0
rt_style:                         /* colour 13, 15, 15, centred both ways, no margins, edge 7: the slider titles' */
 .long 13, 15, 15
 .byte 1, 1
 .short 0, 0, 0, 0
 .byte 7, 0
rt_draw:
 mov d0,(rt_d0)
 mov d1,(rt_d1)
 mov PG_CAMT,d0
 cmp 0,d0
 beq 9f
 mov (pg_key),d0                  /* a row page on screen */
 cmp -1,d0
 beq 9f
 movhu (68,sp),d0                 /* the drawn rectangle: the page's whole picture */
 cmp HB_W - 1,d0
 bne 9f
 movhu (70,sp),d0
 cmp HB_PH - 1,d0
 bne 9f
 mov GDESC,a0                     /* the guide holding our page */
 mov (16,a0),d0
 mov (hb_cur),d1
 cmp d0,d1
 bne 9f
 movbu (pg_key + 1),d0            /* the page */
 cmp PG_NP,d0
 bcc 9f
 mov sp,a1                        /* H-STACK: 1 KB below sp zeroed */
 mov a1,a0
 add -1024,a0
 clr d1
1:
 mov d1,(a0)
 add 4,a0
 cmp a1,a0
 bcs 1b
 asl2 d0
 mov pg_tptr,a0
 add d0,a0
 mov (a0),d1                      /* the title */
 mov rt_style,d0
 mov pg_tbox,a1
 mov (28,sp),a0                   /* the gc */
 call RT_DT,[d2,d3,a2,a3],16
 mov (rt_n),d0
 inc d0
 mov d0,(rt_n)
9:
 mov (rt_d0),d0
 mov (rt_d1),d1
 mov (36,sp),a0                   /* the stock instructions */
 mov a3,a1
 call RT_PE,[],4
 jmp RT_BACK
