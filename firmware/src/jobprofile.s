/* Whose look a photo takes (#301). ART BKT develops one exposure once per ticked profile, while another profile is on, so a
 * step that asks the camera for the profile that is on gives the photo the wrong look. xb_cap (xblock.s) puts the photo's own
 * profile in the top byte of its job's flags (S+16), which the camera leaves 0 and tests by single bits only. Every step that
 * needs the look asks here. No number (live view, video, a job the camera makes another way): the profile that is on.
 * Result of all three: d0 = the slot (slot_at): 0..3 COLOR 1..4, FL_FSLOT the film in slot 4, SLOT_FILM + j another film
 * (its entry of bktfilms.s), else SLOT_END or more.
 *   jp_on:  the profile that is on.                        jp_req: a1 = a development request.       jp_job: a0 = a job, S.
 * `call jp_..,[d2,d3],12`. d2, d3, a2, a3 kept. Clobbers d1, a0, a1. */
 .set JOB_REQUEST, 0x604b6d86      /* at +0 of every request made for a photo's job: the camera's own callback */
 .set JOB_PROFILE, 16 + 3          /* S + ... */

.section .ext15,"ax"
 .global jp_on, jp_req, jp_job
jp_req:
 cmp 0,a1
 beq jp_on
 mov (a1),d0
 cmp JOB_REQUEST,d0
 bne jp_on
 mov (4,a1),a0
 cmp 0,a0
 beq jp_on
 mov (a0),a0
 cmp 0,a0
 beq jp_on
jp_job:
 movbu (JOB_PROFILE,a0),d0
 cmp 0,d0
 beq jp_on
 call jp_n,[d3,a2],12
 ret [d2,d3],12
jp_on:
 mov KEY_COLOR_PROFILE,d0         /* effective COLOR profile number (as capture population) */
 clr d1
 mov 0,a0
 call getter,[d2,d3],12
 extbu d0
 call fe_slot,[],0                /* #203: a film's Extras in slot 4 */
 cmp FL_FSLOT + 1,d0
 bcs 1f
 mov -1,d0
1:
 ret [d2,d3],12

/* jp_n: `call jp_n,[d3,a2],12`, d0 = a photo's COLOR number -> d0 = its slot, as above. Clobbers d1, a0. */
 .global jp_n
jp_n:
 add -FE_COLOR0,d0
 cmp FE_N,d0
 bcc 1f
 PVAL 8f
 movbu (LIDX + FL_FSLOT,a2),d1
 add -1,d1
 cmp d0,d1
 beq 7f
 call bs_has,[],0
 ret [d3,a2],12
7:
 mov FL_FSLOT,d0
 ret [d3,a2],12
1:
 add FE_COLOR0 - 1,d0             /* COLOR 1..4: 0..3 */
 cmp FL_FSLOT,d0
 bcs 9f
8:
 mov -1,d0
9:
 ret [d3,a2],12

/* bs_photo: `call bs_photo,[],0`, a1 = a development request -> Z clear when it is a photo's and some film has its own slot:
 * then the slots in P do not tell whether any look is set. For when they have none (an uncached load). Clobbers d0, MDR. */
bs_photo:
 mov (bs_any + LV_UNC),d0
 cmp 0,d0
 beq 9f
 cmp 0,a1
 beq 9f
 mov (a1),d0
 cmp JOB_REQUEST,d0
 bne 8f
 mov 1,d0
 cmp 0,d0
 retf [],0
8:
 clr d0
 cmp 0,d0
9:
 retf [],0

/* ---- from a photo's record (photofilm.s PR_*), which has frame k's own profile in it from .hook_bktx on */
 .set PR_SHARPNESS, 37648          /* halfwords, but PR_NOISE_FILTER */
 .set PR_NOISE_FILTER, 37674
 .set PR_WB_AB, 37734              /* the frame's WB is made from these two after the hook (0x60549331, WB BKT's step) */
 .set PR_WB_GM, 37736
 .set PR_ART_EFFECT, 38225

/* jp_rec: `call jp_rec,[d3,a2],12`, a0 = a record -> d0 = its profile's slot, SLOT_END or more when it is no COLOR or film.
 * Clobbers d1, a0. */
jp_rec:
 movbu (PR_MODE,a0),d0
 cmp FE_ENGINE_COLOR,d0
 bne 1f
 movbu (PR_COLOR,a0),d0
 jmp jp_n
1:
 mov -1,d0
 ret [d3,a2],12

/* jp_slot: `call jp_slot,[d3,a2],12`, a0 = a record -> a0 = its profile's slot entry, 0 when none. Clobbers d0, d1. */
jp_slot:
 call jp_rec,[d3,a2],12
 cmp SLOT_END,d0
 bcc 9f
 PVAL 9f
 call slot_p,[],0
 ret [d3,a2],12
9:
 mov 0,a0
 ret [d3,a2],12

/* jp_save: `call jp_save,[d2,d3],12` -> d0 = the slot of the photo being saved, for its XMP. An ART BKT frame: by the
 * photo's own record (cr_xsp), as it may be saved after the next one starts. Else the profile that is on (a RAW edit's
 * record is its source photo's). Clobbers d1, a0, a1. */
 .global jp_save
jp_save:
 movbu (bk_on),d0
 cmp 0,d0
 beq 1f
 mov (cr_xsp),a0
 cmp 0,a0
 beq 1f
 call jp_rec,[d3,a2],12
 ret [d2,d3],12
1:
 jmp jp_on

/* jp_own: `call jp_own,[],0`, a1 = a slot, d1 = KEY_SHARPNESS, KEY_NOISE_FILTER or KEY_SHADING_COMP -> Z clear and d0 = the
 * profile's own value, or Z set: it leaves the setting to the camera. Sharpness -5 is sent as -7 (fully off for any
 * picture-key class). Keeps d1, a1. Clobbers a0. */
 .global jp_own
jp_own:
 cmp KEY_SHARPNESS,d1
 bne 4f
 movbu (SLOT_SHARP,a1),d0
 extb d0
 cmp 2,d0
 ble 3f
 mov 2,d0
3:
 cmp -5,d0
 bgt 7f
 mov -7,d0
 bra 7f
4:
 cmp KEY_NOISE_FILTER,d1
 bne 5f
 movbu (SLOT_NOISE_FILTER,a1),d0  /* 1..4 */
 add -1,d0
 cmp 4,d0
 bcc 8f
 mov jp_nf,a0
 movbu (d0,a0),d0
 extb d0
 bra 7f
5:
 movbu (SLOT_VIGFIX,a1),d0
 cmp 1,d0
 bne 8f
 clr d0                           /* Off */
7:
 mov 1,a0
 cmp 0,a0
 retf [],0
8:
 mov 0,a0
 cmp 0,a0
 retf [],0
jp_nf:                            /* Noise Filter 1 Standard, 2 Low, 3 Off, 4 High -> the camera's value */
 .byte NF_STANDARD, NF_LOW, NF_OFF, NF_HIGH

 .balign 2
jp_wb:                            /* the camera's own A-B, G-M at the last shot (fw_wbg) */
 .hword 0, 0
jp_wbn:
 .byte 0                          /* 1 once they are in */

/* jp_frame: `call jp_frame,[d2,d3,a2,a3],24` from bk_text, a0 = the record with ART BKT's frame k > 0 in it. The camera puts
 * most of the frame's values there. Sharpness, Noise Filter and WB shift it reads once for the shot: those of the profile
 * that is on. Here the frame's own, or the camera's setting for a profile that is not ours. Shading Comp. stays the
 * shot's: the camera asks the lens for it at the exposure. Clobbers d0, d1, a0, a1. */
 .balign 2
jp_frame:
 mov a0,a3
 call jp_slot,[d3,a2],12
 mov a0,a2                        /* the slot or 0 */
 mov a2,a1
 cmp 0,a1
 beq 1f                           /* not ours: its entry has its Sharpness */
 mov KEY_SHARPNESS,d1
 call jp_own,[],0
 movhu d0,(PR_SHARPNESS,a3)
 mov KEY_NOISE_FILTER,d1
 call jp_own,[],0
 bne 2f
1:
 mov KEY_NOISE_FILTER,d0
 clr d1
 mov 0,a0
 call getter,[d2,d3],12
2:
 movbu d0,(PR_NOISE_FILTER,a3)
 cmp 0,a2
 beq 3f
 mov a2,a0
 clr d0
 call fw_sv,[],0
 movhu d0,(PR_WB_AB,a3)
 mov FW_GM,d0
 call fw_sv,[],0
 movhu d0,(PR_WB_GM,a3)
 bra 9f
3:
 movbu (jp_wbn),d0
 cmp 0,d0
 beq 9f
 movhu (jp_wb),d0
 movhu d0,(PR_WB_AB,a3)
 movhu (jp_wb + 2),d0
 movhu d0,(PR_WB_GM,a3)
9:
 ret [d2,d3,a2,a3],24
