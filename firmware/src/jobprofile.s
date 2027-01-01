/* Whose look a photo takes (#301). ART BKT develops one exposure once per ticked profile, while another profile is on, so a
 * step that asks the camera for the profile that is on gives the photo the wrong look. xb_cap (xblock.s) puts the photo's own
 * profile in the top byte of its job's flags (S+16), which the camera leaves 0 and tests by single bits only. Every step that
 * needs the look asks here. No number (live view, video, a job the camera makes another way): the profile that is on.
 * Result of all three: d0 = the slot as fe_slot gives it, 0..3 COLOR 1..4, FL_FSLOT a film, else 5 or more.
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
 bne 1f
jp_on:
 mov KEY_COLOR_PROFILE,d0         /* effective COLOR profile number (as capture population) */
 clr d1
 mov 0,a0
 call getter,[d2,d3],12
 extbu d0
1:
 call fe_slot,[],0                /* #203: a film's Extras in slot 4 */
 ret [d2,d3],12
