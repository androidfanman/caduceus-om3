/* #216, diagnostic: the Picture Mode timing's marks (crashnote.s, tm_buf). */
 .set TM_N, 24
 .macro TMS d, a, b                /* a step starts, d0 = its code: the next entry once this one's page is done */
 mov (tm_p),\a
 mov (8,\a),\d
 cmp 0,\d
 beq 97f
 mov tm_end - 16,\b
 cmp \b,\a
 bcc 98f
 add 16,\a
 mov \a,(tm_p)
97:
 mov d0,(\a)
 mov (USCLK),\d
 mov \d,(4,\a)
 mov \d,(12,\a)
98:
 .endm
 .macro TMP                        /* the page's update is done. Uses d0, a0 */
 mov (tm_p),a0
 mov (8,a0),d0
 cmp 0,d0
 bne 97f
 mov (USCLK),d0
 mov d0,(8,a0)
97:
 .endm
 .macro TMI                        /* a picture is looked up. Uses d1, a0 */
 mov (tm_p),a0
 mov (USCLK),d1
 mov d1,(12,a0)
 .endm
