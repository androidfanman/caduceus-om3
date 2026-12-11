/* One card file for the films (FILMS.BIN). OM3MOD/FILMS.BIN holds LookLab's film files as parts:
 *   'OMFS' | u16 1 | u16 n (1..16) | n entries {char name[12] (NUL-padded, e.g. "LOOKS.BIN"), u32 offset, u32 size}
 *   | the parts (card/mkfilms.py; LookLab writes the same).
 * A read of C:\OM3MOD\<name> whose <name> is a part of FILMS.BIN gets a handle on that part; a name it does not hold
 * (or no FILMS.BIN, or a FILMS.BIN that is not one) goes to the card's own file as before. So every reader (LOOKS.BIN,
 * CURVES.BIN, FILMISO.BIN, NAMES.BIN, ...) works unchanged, and a card with the separate files still works.
 * fopen (ext12) calls fs_open after the built-in files and the early load's no-card rule; fread (ext12) jumps to
 * fs_read for a part's handle; fseek / ftell work on the handle's own size and position as for a built-in file; fclose
 * (here, moved from ext13, which is full) closes the part's card file. A part's handle is one of vf's slots:
 * {offset in FILMS.BIN (>= 28, so never 1, a built-in file's mark), the card file's handle, size, position}. */
.section .ext11,"ax"
 .set FS_MAGIC, 0x53464d4f        /* 'OMFS' */

fs_path:
 .asciz "C:\\OM3MOD\\FILMS.BIN"
 .balign 4

/* fs_open: `call fs_open,[d2,d3,a2,a3],64` from fopen: a0 path, a1 mode -> a0 handle or 0. Locals (4) the card
 * file's handle, (8) path, (12) mode, (24..47) the header (8 B) or one entry (20 B). */
fs_open:
 mov a0,(8,sp)
 mov a1,(12,sp)
 movbu (a1),d0
 cmp 114,d0                       /* 'r' only */
 bne 90f
 mov fs_path,a2                   /* "C:\OM3MOD\" in front */
 mov 10,d2
1:
 movbu (a0),d0
 movbu (a2),d1
 cmp d0,d1
 bne 90f
 inc a0
 inc a2
 add -1,d2
 bne 1b
 mov fs_path,a0
 mov gd_mode,a1
 call OS_FOPEN,[],4
 cmp 0,a0
 beq 90f
 mov a0,(4,sp)
 mov sp,a0
 add 24,a0
 mov 1,d0
 mov 8,d1
 mov (4,sp),a1
 call OS_FREAD,[d2,d3,a2,a3],24
 cmp 8,d0
 bne 80f
 mov (24,sp),d0
 cmp FS_MAGIC,d0
 bne 80f
 mov (28,sp),d3
 mov d3,d0
 exthu d0
 cmp 1,d0                         /* version 1 */
 bne 80f
 lsr 16,d3                        /* d3 = n */
 cmp 17,d3
 bcc 80f
 clr d2
2:
 cmp d3,d2                        /* every entry read: not a part */
 bcc 80f
 mov sp,a0
 add 24,a0
 mov 1,d0
 mov 20,d1
 mov (4,sp),a1
 call OS_FREAD,[d2,d3,a2,a3],24
 cmp 20,d0
 bne 80f
 inc d2
 mov (8,sp),a0
 add 10,a0
 mov sp,a1
 add 24,a1
 mov sp,a2
 add 36,a2
3:
 movbu (a0),d0
 movbu (a1),d1
 cmp d0,d1
 bne 2b
 cmp 0,d0
 beq 4f
 inc a0
 inc a1
 cmp a2,a1
 bne 3b
 bra 2b                           /* 12 letters without an end: not a name */
4:
 mov (36,sp),d0
 cmp 28,d0                        /* a part starts after the header and an entry at least */
 bcs 80f
 clr d0                           /* a free slot, taken with dispatch held (as vf_new) */
 call LOCK,[d2],8
 mov d0,d3
 mov bf_pool,a2
 mov VF_SLOTS,d1
5:
 mov (a2),d0
 cmp 0,d0
 beq 6f
 add 16,a2
 add -1,d1
 bne 5b
 mov 0,a2
 bra 7f
6:
 mov (36,sp),d0
 mov d0,(a2)
7:
 mov d3,d0
 call UNLOCK,[d2],8
 cmp 0,a2
 beq 80f
 mov (4,sp),d0
 mov d0,(4,a2)
 mov (40,sp),d0
 mov d0,(8,a2)
 clr d0
 mov d0,(12,a2)
 mov a2,a0
 ret [d2,d3,a2,a3],64
80:
 mov (4,sp),a0
 call OS_FCLOSE,[d2,a2,a3],16
90:
 mov (8,sp),a0
 mov (12,sp),a1
 call OS_FOPEN,[],4
 ret [d2,d3,a2,a3],64

/* fs_read <- jmp from fread (its frame [d2,d3,a2,a3],24) for a part's handle: a0 buffer, d0 item size, d1 count,
 * a1 handle -> d0 items read */
fs_read:
 mov a1,a2
 mov a0,a3
 mov d0,d2
 cmp 0,d2
 beq 8f
 mul d1,d0                        /* bytes wanted */
 mov (8,a2),d3
 mov (12,a2),d1
 sub d1,d3                        /* bytes left */
 cmp d3,d0
 bhi 1f
 mov d0,d3
1:
 cmp 0,d3
 beq 7f
 mov (a2),d0                      /* the part's offset + the position, from the file's start (2) */
 add d1,d0
 mov 2,d1
 mov (4,a2),a0
 call OS_FSEEK,[d2,d3,a2,a3],20
 cmp 0,d0
 bne 7f
 mov a3,a0
 mov 1,d0
 mov d3,d1
 mov (4,a2),a1
 call OS_FREAD,[d2,d3,a2,a3],24
 cmp 0,d0
 blt 7f
 mov (12,a2),d1
 add d0,d1
 mov d1,(12,a2)
 cmp 1,d2
 beq 8f
 clr d1
 mov d1,mdr
 divu d2,d0
8:
 ret [d2,d3,a2,a3],24
7:
 clr d0
 ret [d2,d3,a2,a3],24

fclose:                           /* `call fclose,[d2,a2,a3],16`: a0 handle (moved here from ext13) */
 VFCHK a0, 1f
 mov (a0),d0
 cmp 1,d0
 beq 2f
 mov a0,a2                        /* a part: its card file closed */
 mov (4,a2),a0
 call OS_FCLOSE,[d2,a2,a3],16
 mov a2,a0
2:
 clr d0
 mov d0,(a0)
 ret [d2,a2,a3],16
1:
 call OS_FCLOSE,[d2,a2,a3],16
 ret [d2,a2,a3],16
