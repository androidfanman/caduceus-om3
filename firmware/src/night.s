/* ---- Night Mode on a button (#182, 2026-12-28). A Button Function choice, "Night Mode" (code NI_CODE): one press
 * turns all text, icons and menus on the rear screen and in the viewfinder red and dims both screens, the next press
 * turns them back. The live picture and played back photos keep their colors, and nothing in a photo changes.
 *
 * - The colors (research/notes/2026-12-28-night-mode-the-palette-words.md). Everything the camera draws over the picture is made of
 *   palette entries. The display driver turns each entry into the screen's own word {see-through, Cr, Cb, Y} in one
 *   small routine (0x6020f248; its only callers are the three layers' palette uploads and the AF / face frames'), for
 *   the rear screen and the viewfinder alike. .hook_nip there -> ni_pal: with Night Mode on, the word is red at the
 *   entry's own brightness, so light on dark stays light on dark. The GUI's own palettes are never changed.
 * - The dimming (research/notes/2026-12-28-night-mode-the-screen-brightness.md): with Night Mode on, both screens run at the
 *   camera's own lowest brightness (what -7 gives). The brightness settings are never changed. Rear screen: .hook_nil at
 *   the backlight step (percent as a float) -> ni_lcd. Viewfinder: .hook_nie at its register writer -> ni_evf caps the
 *   panel level (brightness set by hand, automatic and at switch-on all go through it), .hook_nig at the OSD gain that
 *   the camera pairs with the panel level -> ni_gain.
 * - The switch: ni_press marks the GUI's palettes changed (its own bytes, NI_DIRTY), so the camera's next screen update
 *   sends them all again (an eye at the viewfinder sends them anyway), then sends the display its brightness command.
 * - ni_pal and the brightness hooks run while the camera starts, before section 6 is copied: they and ni_on are in
 *   section 1's tail (.ext1).
 * - Off at each power-on.
 * - The press: as Dial Swap's (dialswap.s ds_val -> ni_press).
 * - The menu: build.py dial_swap_menu puts NI_CODE just before Dial Swap in every Button Function list.
 * - The debug log: "night-mode: on=yes|no presses=N". */
 .set NI_CODE, 3992               /* our function code (Dial Swap is 3990, Picture Mode 3991) */
 .set NI_ST0, 0x7d06              /* our strings: the name, the help line (after pmbtn.s 0x7d04 / 0x7d05) */
 .set NI_IC, 0x7d04               /* the row's value picture "Night Mode" (after pmbtn.s 0x7d03) */
 .set NI_DIRTY, 0x62b77cb1        /* the GUI's palette flags: 2 sets x 3 layers x {colors, see-through} changed */
 .set NI_EBUF, 0xa32da6c6         /* the viewfinder's brightness registers to send; the panel level is byte 5 */
 .set NI_LMIN, 0x40200000         /* 2.5, the backlight percent of brightness -7 (table 0x602d4b44) */
 .set NI_LOFF, 0x437e0000         /* 254.0: backlight off */
 .set NI_EMIN, 7                  /* the viewfinder's panel level at -7 and its OSD gain (table 0x602d5638) */
 .set NI_GMIN, 128
 .set NI_GOFF, 32                 /* the OSD gain of the viewfinder's dark mode (0x601f4c1d): left alone */
 .set NI_GMODE, 0xa32da67d        /* the byte the stock OSD gain setter reads first (.hook_nig) */
 .set NI_LSET, 33401              /* the settings the camera itself restores the brightness from, -7..7: rear screen */
 .set NI_ESET, 55289              /* viewfinder */

.section .hook_nil,"ax"
 jmp ni_lcd                        /* stock 0x601f3ca9: mov d0,d2; mov 6,d0; mov 2,d1 (5 bytes) */
.section .hook_nie,"ax"
 jmp ni_evf                        /* stock 0x601f45fb: mov a1,(20,sp); mov (48,sp),a2; mov d1,d2 (5 bytes) */
.section .hook_nig,"ax"
 jmp ni_gain                       /* stock 0x601f3639: movbu (0xa32da67d),d1 (6 bytes) */
 nop

.section .hook_nip,"ax"
 jmp ni_pal                        /* stock 0x6020f248: movbu (12,sp),d3; mov a1,d2 (5 bytes) */

.section .ext1,"ax"
/* ni_pal <- jmp from 0x6020f248, the palette word's maker (entered by `call ..,[d2,d3],8`: d0 Y, d1 Cb, a1 Cr, (12,sp)
 * see-through 0..31, a0 where the word goes). Uses d0..d3, a1, as the stock routine. Red of brightness Y: its own Y is
 * 77 / 256 of it, Cb 128 - 43 / 256, Cr 128 + 1 / 2 (the camera's own RGB formulas with G = B = 0). */
ni_pal:
 movbu (ni_on),d2
 cmp 0,d2
 beq 9f
 mov mdr,d3                       /* mulu changes MDR, the return address of the stock retf */
 extbu d0
 mov d0,d2
 lsr 1,d2
 add 128,d2
 mov d2,a1                        /* Cr */
 mov 43,d2
 mulu d0,d2
 lsr 8,d2
 mov 128,d1
 sub d2,d1                        /* Cb */
 mov 77,d2
 mulu d2,d0
 lsr 8,d0                         /* Y */
 mov d3,mdr
9:
 movbu (12,sp),d3                 /* the stock two instructions */
 mov a1,d2
 jmp NI_PALR                      /* 0x6020f24d */
/* ni_lcd <- jmp from 0x601f3ca9 (d0 = the backlight percent, a float: positive floats compare as integers) */
ni_lcd:
 movbu (ni_on),d1
 cmp 0,d1
 beq 1f
 cmp NI_LOFF,d0
 beq 1f
 cmp NI_LMIN,d0
 bls 1f
 mov NI_LMIN,d0
1:
 mov d0,d2                        /* the stock three instructions */
 mov 6,d0
 mov 2,d1
 jmp NI_LCDR
/* ni_evf <- jmp from 0x601f45fb (d0 the register, d1, a0 the bytes, a1; d2 / a2 already saved by its frame) */
ni_evf:
 mov a1,(20,sp)                   /* the stock three instructions */
 mov (48,sp),a2
 movbu (ni_on),d2
 cmp 0,d2
 beq 1f
 cmp NI_EBUF,a0
 bne 1f
 movbu (5,a0),d2
 cmp NI_EMIN,d2
 bls 1f
 mov NI_EMIN,d2
 movbu d2,(5,a0)
1:
 mov d1,d2
 jmp NI_EVFR
/* ni_gain <- jmp from 0x601f3639 (d0 = the viewfinder's OSD gain) */
ni_gain:
 movbu (ni_on),d1
 cmp 0,d1
 beq 1f
 extbu d0
 cmp NI_GOFF,d0
 beq 1f
 mov NI_GMIN,d0
1:
 movbu (NI_GMODE),d1              /* the stock instruction */
 jmp NI_GAINR
ni_on:                            /* 1 = night colors and dim screens */
 .byte 0
 .balign 4

.section .ext16,"ax"
/* ni_press: `call ni_press,[d2,d3,a2,a3],24`, d0 = the dispatcher's caller (ds_val). As ds_press: only a press from the
 * key handler, one per 250 ms. */
ni_press:
 mov d0,d3
 mov (ds_ev),d1
 mov DS_KTAB,a0
 mov DS_KN,d2
2:
 mov (a0),d0
 cmp d1,d0
 beq 3f
 add 20,a0
 add -1,d2
 bne 2b
 bra 9f
3:
 mov (8,a0),d0
 cmp 0,d0
 bne 9f                           /* a release or a hold: nothing */
 cmp DS_KCALL,d3
 bne 9f                           /* not the key handler: a question, not a press */
 mov (USCLK),d0                   /* counts down */
 mov (ni_bt),d1
 mov d0,(ni_bt)
 sub d0,d1
 cmp DS_DEB,d1
 bcs 9f
 movbu (ni_on),d0
 xor 1,d0
 movbu d0,(ni_on)
 mov (ni_np),d0
 inc d0
 mov d0,(ni_np)
 mov NI_DIRTY,a0                  /* all the layers' palettes to the screen at the GUI's next update */
 mov 1,d0
 mov 6,d1
4:
 movbu d0,(a0)
 add 2,a0
 add -1,d1
 bne 4b
/* the brightness again: the display's own command 7 with the setting's index 0..14, as 0x601f34bf sends it (the hooks
 * above lower it while Night Mode is on) */
 call NI_AEFORCE,[],0             /* automatic viewfinder brightness: set again at its next step */
 call NI_DEV,[],0                 /* d0 bit 0: rear screen on, bit 1: viewfinder on */
 mov NI_LSET,d1
 btst 1,d0
 bne 5f
 btst 2,d0
 beq 9f
 mov NI_ESET,d1
5:
 mov d1,d0
 mov 0,a0
 clr d1
 call getter,[d2,d3],12          
 add 7,d0
 cmp 14,d0
 bhi 9f                           /* not -7..7 */
 mov d0,(4,sp)
 movhu (NI_DISPQ),d0
 exth d0
 mov 7,d1
 mov sp,a0
 inc4 a0
 call NI_SEND,[d2,d3,a2,a3],72    /* waits until the display has taken it */
9:
 ret [d2,d3,a2,a3],24

ni_str:                            /* jmp from pmbtn.s pm_str (its frame, ret [d2],8; d0 the id): our two strings, else on */
 cmp NI_ST0,d0
 beq 1f
 cmp NI_ST0 + 1,d0
 beq 2f
 jmp pk_str
1:
 mov ni_t_name,a0
 ret [d2],8
2:
 mov ni_t_help,a0
 ret [d2],8

ni_ic:                             /* jmp from pmbtn.s pm_ic (d1 the id): our row picture, else crop.s cr_ic */
 cmp NI_IC,d1
 beq 1f
 jmp cr_ic
1:
 mov ni_icp,a0
 retf [],0

/* ni_log: `call ni_log,[d2,d3,a2,a3],24` from the debug log's summary (uses d0, d1, a0, a1, MDR) */
ni_log:
 LGS ni_t1
 movbu (ni_on),d0
 LGY
 LGS ni_t2
 mov (ni_np),d0
 LGD
 ret [d2,d3,a2,a3],24

 .balign 4
ni_bt:
 .long 0                          /* USCLK at the last press */
ni_np:
 .long 0                          /* presses that switched it */
ni_t1:
 .asciz "\r\nnight-mode: on="
ni_t2:
 .asciz " presses="
 .balign 2
ni_t_name:                         /* "Night Mode" (UTF-16) */
 .short 78, 105, 103, 104, 116, 32, 77, 111, 100, 101, 0
ni_t_help:                         /* "Red menus and dim screens, / for shooting in the dark." (UTF-16; CR LF between) */
 .short 82, 101, 100, 32, 109, 101, 110, 117, 115, 32, 97, 110, 100, 32, 100, 105, 109, 32, 115, 99, 114, 101, 101, 110, 115
 .short 44, 13, 10, 102, 111, 114, 32, 115, 104, 111, 111, 116, 105, 110, 103, 32, 105, 110, 32, 116, 104, 101, 32, 100, 97
 .short 114, 107, 46, 0
 .balign 4
ni_icp:
 .long ni_icd                     /* ni_ic's answer: the descriptor's address */
ni_icd:                            /* the picture's descriptor (build.py dial_swap_menu: 6H 3I as ds_icd) */
 .short 14, 0, 0, 8, 0, 0
 .long 0, 0, 0
