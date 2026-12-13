/* ================================================================== In-camera editor e1 (2026-12-13, feature/incamera-editor)
 * RAW Data Edit develops a RAW with the Picture Mode the edit names (its Custom set, or Current). The camera hands that
 * choice to the development in the capture block CP: picture mode at CP+37689, its COLOR number at CP+37719 (the capture
 * population 0x603e7e1a copies them from the settings 38017 / 63153; ART BKT 0x605499b9 / 0x60549a03 from its own
 * records). Our film code took the COLOR from the live setting 63153 instead, so an edit on another COLOR than the
 * camera's got that COLOR's camera settings with the camera's COLOR's extras (curves, Color Mix, split toning, Blacks /
 * Whites, hue / lightness, grain, Halation, Border, Glow), and the camera's film name in its EXIF.
 * research/notes/2026-12-13-raw-data-edit-and-jpeg-edit-with-films.md.
 * - dv_note (from the code block's xb_cap, at the start of every still): dv_k = CP's COLOR when CP is on a COLOR and its
 *   number differs from the camera's; else 0. While shooting CP is a copy of the settings, so dv_k stays 0 and every
 *   reader answers as before.
 * - dv_col (the live-view-shared readers: hl_pp, tone, st_run, mx_go; a0 = the request R): dv_k for a still
 *   development (R+14 0x1000, the split-toning gate), else the getter 63153 as before.
 * - dv_cst (the code block's still-only readers through xb_slotc): dv_k, else the getter.
 * - dv_cp (ex_fill): CP's own COLOR when CP is on a COLOR, so the EXIF film name is the edit's.
 * - The half-press clears dv_k (lg_pr): a photo taken afterwards that skips xb_cap never sees an old edit's COLOR.
 * Debug log: one line, the last still's CP picture mode / COLOR, the camera's COLOR, and the grain path's marks (the
 * code block's xb_cap / xb_wl / xb_su / xb_tex), to find why RAW Data Edit gave no grain on 2026-11-27 (camera). */
.section .ext11,"ax"

/* dv_col: `call dv_col,[d2,d3],12`, a0 = the request R or 0 -> d0 = the COLOR number to use (as getter 63153 gives it).
 * Uses d1, a0 (and what the getter uses). */
dv_col:
 movbu (dv_k),d0
 cmp 0,d0
 beq 8f
 cmp 0,a0
 beq 8f
 movhu (14,a0),d1
 cmp 0x1000,d1
 bne 6f
 mov (re_u),d1                    /* a still development of the edit */
 inc d1
 mov d1,(re_u)
 ret [d2,d3],12
6:
 movhu d1,(re_r14)                /* live view, another pass: the camera's COLOR */
 mov (re_o),d1
 inc d1
 mov d1,(re_o)
8:
 mov 63153,d0
 clr d1
 mov 0,a0
 jmp getter                       /* its `ret [d2,d3],12` ends this call */

/* dv_cst: `call dv_cst,[d2,d3],12` (the code block's xb_slotc, still-only paths) -> d0 as dv_col for a still. */
dv_cst:
 movbu (dv_k),d0
 cmp 0,d0
 beq 8f
 mov (re_u),d1
 inc d1
 mov d1,(re_u)
 ret [d2,d3],12
8:
 mov 63153,d0
 clr d1
 mov 0,a0
 jmp getter

/* dv_cp: `call dv_cp,[],0`, a0 = the capture block CP -> d0 = CP's COLOR 1..4 when its picture mode is COLOR (11),
 * else 0. Uses d1, a1. */
dv_cp:
 mov 37689,a1
 add a0,a1
 movbu (a1),d1
 clr d0
 cmp 11,d1
 bne 9f
 mov 37719,a1
 add a0,a1
 movbu (a1),d1
 mov d1,d0
 add -1,d1
 cmp 4,d1
 bcs 9f
 clr d0
9:
 retf [],0

/* dv_note: `call dv_note,[d2,d3,a2,a3],20` from xb_cap, a0 = CP. dv_k (above); the log's last-still fields; the grain
 * marks start again. Uses d0, d1, a0, a1. */
dv_note:
 mov a0,a2
 clr d0
 movbu d0,(dv_k)
 movbu d0,(re_tr)
 movhu d0,(re_pt)
 mov 37689,a1
 add a2,a1
 movbu (a1),d2                    /* CP's picture mode */
 movbu d2,(re_pm)
 mov 37719,a1
 add a2,a1
 movbu (a1),d3                    /* CP's COLOR / MONO number */
 movbu d3,(re_cp)
 mov 63153,d0                     /* the camera's COLOR (one getter call, as xb_slot right after) */
 clr d1
 mov 0,a0
 call getter,[d2,d3],12
 extbu d0
 movbu d0,(re_lk)
 cmp 11,d2
 bne 9f
 mov d3,d1
 add -1,d1
 cmp 4,d1
 bcc 9f
 cmp d3,d0
 beq 9f                           /* the camera's own COLOR: nothing to do */
 movbu d3,(dv_k)
 mov (re_n),d0
 inc d0
 mov d0,(re_n)
9:
 ret [d2,d3,a2,a3],20

/* dv_hp: `call dv_hp,[],0` from lg_pr (every shutter event): no edit's COLOR any more. Uses d0. */
dv_hp:
 clr d0
 movbu d0,(dv_k)
 retf [],0

/* re_mk: `call re_mk,[],0` from the code block (RTR), d0 = a mark: re_tr |= d0. Uses d0, d1. */
re_mk:
 movbu (re_tr),d1
 or d1,d0
 movbu d0,(re_tr)
 retf [],0

/* re_log: `call re_log,[d2,d3],12` from lg_sum (uses d0, d1, a0, a1, MDR). */
re_log:
 LGS re_l1
 movbu (re_pm),d0
 LGD
 LGS re_l2
 movbu (re_cp),d0
 LGD
 LGS re_l3
 movbu (re_lk),d0
 LGD
 LGS re_l4
 mov (re_n),d0
 LGD
 LGS re_l5
 mov (re_u),d0
 LGD
 LGS re_l6
 mov (re_o),d0
 LGD
 LGS re_l7
 movhu (re_r14),d0
 LGD
 LGS re_l8
 movbu (re_tr),d0
 LGD
 LGS re_l9
 movhu (re_pt),d0
 LGD
 LGS re_la
 movbu (re_jk),d0
 LGD
 ret [d2,d3],12

 .balign 4
re_n:                             /* stills made on another COLOR than the camera's (dv_note) */
 .long 0
re_u:                             /* readers answered with the edit's COLOR */
 .long 0
re_o:                             /* ... asked while dv_k was set but not by a still development: the camera's */
 .long 0
re_r14:                           /* the last such pass's R+14 */
 .hword 0
re_pt:                            /* the code block's xb_tex: the still's parameter word (S+4+40) */
 .hword 0
dv_k:                             /* the COLOR 1..4 of the still being made when it is not the camera's, else 0 */
 .byte 0
re_pm:                            /* the last still: CP's picture mode, its COLOR, the camera's COLOR */
 .byte 0
re_cp:
 .byte 0
re_lk:
 .byte 0
re_tr:                            /* the last still's grain path (code block): 1 xb_cap COLOR look, 2 Grain on it, 4 xb_wl
                                   * COLOR job, 8 xb_wl asked for the texture, 16 xb_su COLOR job, 32 xb_tex Grain,
                                   * 64 xb_tex past the still-type checks, 128 texture made */
 .byte 0
re_jk:                            /* the last job key xb_wl saw (job+5352) */
 .byte 0
re_l1:
 .asciz "\r\nIn-camera editor (e1): last photo made: picture mode "
re_l2:
 .asciz ", COLOR "
re_l3:
 .asciz " (camera's COLOR "
re_l4:
 .asciz "); photos on another COLOR "
re_l5:
 .asciz ", film code on the photo's COLOR "
re_l6:
 .asciz ", other passes "
re_l7:
 .asciz " (last type "
re_l8:
 .asciz "); grain path "
re_l9:
 .asciz ", still type "
re_la:
 .asciz ", job key "
 .balign 4
