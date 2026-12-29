/* Films kept out of video and S&Q, and the photo film kept through a visit there (#283).
 * Entry points: vf_open and vf_close (Picture Mode opened / left, from gx_map), vf_set (a COLOR picked in video, from
 * fl_set), vf_gd and vf_kp (inside fl_sw), vf_back and vf_mk (rc_go, the next photo look).
 *
 * Photo and video share COLOR 1-4's settings on P / A / S / M / B, and a film is laid over one of them. In video the
 * list and the names show COLOR 1-4 only (fl_get, fl_sel, fl_film). Picking a COLOR there, or opening Picture Mode on
 * one, first keeps the film on it with its changes in the P group's own copy (as a half-press keeps it), marks the
 * COLOR, and then loads the COLOR's own settings. The next photo look enters the group again from that copy and puts the
 * marked COLORs' films back (rc_put). Nothing is written at the switch to video or at a half-press there (#53).
 * The mark and the copy are in the camera's memory before the first setting changes, so a start in photo mode, or a
 * battery pulled in between, finds them; a marked COLOR is never saved into its film (vf_gd). A movie custom mode has
 * COLOR settings of its own, with no film of ours on them (om-emu): stock. */
.section .ext12,"ax"
 .set CM_VF, 45                   /* cm_ram: bit k: COLOR k holds its own settings, not the P group's film (0 before) */

/* vf_is: `call vf_is,[],4` -> d0 1 in video / S&Q when COLOR 1-4 are the ones the P group's films are on, else 0.
 * Uses d0, d1, a0. */
vf_is:
 movbu (UI_PSW),d0
 cmp 2,d0
 beq 8f
 call cm_ld,[d2,d3,a2,a3],20
 movbu (cm_ram + CM_LAST),d0
 cmp 5,d0
 bne 8f
 call cm_gnow,[],0
 cmp 5,d0
 bne 8f
 mov 1,d0
 ret [],4
8:
 clr d0
 ret [],4

/* vf_own: `call vf_own,[d2,d3,a2,a3],36`, d0 = COLOR k (or < 0), a0 / a1 = the manager's handle and mode: a film on COLOR k
 * -> kept and marked (fl_sw's capture, vf_kp), COLOR k's own settings loaded. Locals (4) a0, (8) a1, (12) k,
 * (16) the look. */
vf_own:
 cmp 0,d0
 blt 9f
 mov d0,(12,sp)
 mov a0,(4,sp)
 mov a1,(8,sp)
 PVAL 9f
 mov (LPTR,a2),d0
 cmp 0,d0
 beq 9f
 mov (TORG,a2),d0
 cmp 0,d0
 beq 9f
 mov (12,sp),d2
 mov a2,a0
 add d2,a0
 movbu (LIDX,a0),d3
 cmp 1,d3
 bcs 9f
 cmp 6,d3
 bcc 9f
 mov d3,(16,sp)
 mov d2,d0                        /* the photo choice: the camera's stills WB is this film's (as fl_set keeps it) */
 asl2 d0
 add d2,d0
 add d3,d0
 add FV0 - 1,d0
 movbu (cm_ram + CM_PM),d1
 cmp d1,d0
 bne 1f
 mov d2,d0
 clr d1
 mov d3,d2
 call fw_keep,[d2,d3,a2,a3],48
 mov (12,sp),d2
1:
 mov 1,d0
 movbu d0,(vf_fl)
 movbu d0,(rc_pend)
 movbu d0,(DIRTY,a2)
 movbu d0,(fl_scf)
 movbu d0,(fl_scf + 1)
 clr d3
 mov a2,a0
 add d2,a0
 movbu d3,(LIDX,a0)
 mov (16,sp),d0
 mov (4,sp),a0
 mov (8,sp),a1
 call fl_sw,[d2,d3,a2,a3],40
9:
 ret [d2,d3,a2,a3],36

/* vf_set: `call vf_set,[d2,d3,a2,a3],32` from fl_set in video, d1 = COLOR k's picture mode, a0 / a1 the SetValue's: the
 * COLOR being left and the one picked get their own settings. Locals (4) a0, (8) a1, (12) d1. */
vf_set:
 mov a0,(4,sp)
 mov a1,(8,sp)
 mov d1,(12,sp)
 call vf_is,[],4
 cmp 0,d0
 beq 9f
 call fw_cur,[d2,d3,a2,a3],20
 mov (4,sp),a0
 mov (8,sp),a1
 call vf_own,[d2,d3,a2,a3],36
 mov (12,sp),d0
 call fl_k,[],0
 mov (4,sp),a0
 mov (8,sp),a1
 call vf_own,[d2,d3,a2,a3],36
9:
 ret [d2,d3,a2,a3],32

/* vf_open: `call vf_open,[d2,d3,a2,a3],20` from gx_map (GUI task) as Picture Mode opens: in video the COLOR shown gets
 * its own settings (OK on it sets nothing, so a pick of it would not be seen), and its rows no longer edit the film. */
vf_open:
 mov (rc_in),d0
 cmp 0,d0
 beq 9f
 call vf_is,[],4
 cmp 0,d0
 beq 9f
 call fw_cur,[d2,d3,a2,a3],20
 mov (rc_in),a0
 mov 0,a1
 call vf_own,[d2,d3,a2,a3],36
9:
 ret [d2,d3,a2,a3],20

/* vf_close: `call vf_close,[d2,d3,a2,a3],20` from gx_map before pm_save, Picture Mode left: a marked COLOR's own changes
 * made in video are saved as its own (fl_sw, look 0 to 0), in the P group's copy too. */
vf_close:
 call vf_is,[],4
 cmp 0,d0
 beq 9f
 PVAL 9f
 mov (TORG,a2),d0
 cmp 0,d0
 beq 9f
 call fw_cur,[d2,d3,a2,a3],20
 cmp 0,d0
 blt 9f
 mov d0,d2
 call vf_bit,[],0
 cmp 0,d0
 beq 9f
 mov a2,a0
 add d2,a0
 movbu (LIDX,a0),d0
 cmp 0,d0
 bne 9f
 clr d3
 mov (rc_in),a0
 mov 0,a1
 call fl_sw,[d2,d3,a2,a3],40
 mov 5,d0
 call ss_base,[],0
 add 332,a0
 mov (TORG,a2),a1
 add TWO,a1
 mov TW_LEN,d1
 call ss_cc,[d2],8
 mov cv_ram + CV_SS + 5 * CV_SSZ + 4 * CV_ESZ,a0
 mov cv_ram + CV_ED,a1
 mov 24 * CV_ESZ,d1
 call ss_cc,[d2],8
 mov 1,d0
 movbu d0,(ss_dirty)
 call ss_wr,[d2,d3,a2,a3],20
9:
 ret [d2,d3,a2,a3],20

/* vf_bit: `call vf_bit,[],0`, d2 = k -> d0 not 0 when COLOR k is marked. Uses d0, d1. */
vf_bit:
 mov 1,d1
 asl d2,d1
 movbu (cm_ram + CM_VF),d0
 and d1,d0
 ret [],0

/* vf_gd: `call vf_gd,[d2,d3,a2,a3],20` from fl_sw, a film being left on COLOR d2 -> d0 1: do not save COLOR k into it (it is
 * marked: a start in photo mode, before the first look). A photo pick ends the mark. */
vf_gd:
 movbu (cm_ram + CM_LAST),d0
 cmp 5,d0
 bne 8f
 call vf_bit,[],0
 cmp 0,d0
 beq 8f
 movbu (UI_PSW),d0
 cmp 2,d0
 bne 1f
 movbu (cm_ram + CM_VF),d0
 xor d1,d0
 movbu d0,(cm_ram + CM_VF)
 call cm_wr,[d2,d3,a2,a3],20
1:
 mov 1,d0
 ret [d2,d3,a2,a3],20
8:
 clr d0
 ret [d2,d3,a2,a3],20

/* vf_kp: `call vf_kp,[d2,d3,a2,a3],20` from fl_sw after COLOR k was saved into record d0, a2 = P, d2 = k: in video, a film:
 * the P group's copy <- the films as they were for photos (COLOR k's look put back for it), then the mark. Both are in M
 * before fl_sw writes the first setting. */
vf_kp:
 cmp 20,d0
 bcc 9f
 movbu (UI_PSW),d1
 cmp 2,d1
 beq 9f
 mov d2,d1
 asl2 d1
 add d2,d1
 sub d1,d0
 inc d0
 mov a2,a3
 add d2,a3
 movbu d0,(LIDX,a3)
 mov 5,d0
 clr d1
 call ss_put,[d2,d3,a2,a3],32
 clr d0
 movbu d0,(LIDX,a3)
 call vf_bit,[],0
 movbu (cm_ram + CM_VF),d0
 or d1,d0
 movbu d0,(cm_ram + CM_VF)
 call ss_wr,[d2,d3,a2,a3],20
 call cm_wr,[d2,d3,a2,a3],20
9:
 ret [d2,d3,a2,a3],20

/* vf_back: `call vf_back,[],0` from rc_go (photo) before ss_pre: after a pick in video the group is entered again as at the
 * first look (its kept films, rows and choice), and nothing video left is saved as the group's. */
vf_back:
 movbu (vf_fl),d0
 cmp 0,d0
 beq 9f
 clr d0
 movbu d0,(vf_fl)
 movbu d0,(cm_init)
 movbu d0,(el_pick)
 mov 0xff,d0
 movbu d0,(ss_cur)
9:
 ret [],0

/* vf_mk: `call vf_mk,[],0` from rc_go after nf_post -> d0 = the marked COLORs when the P group is in, also added to ss_mask
 * (rc_put: their films' 18 settings). */
vf_mk:
 clr d0
 movbu (cm_grp),d1
 cmp 5,d1
 bne 9f
 movbu (ss_mask),d1
 movbu (cm_ram + CM_VF),d0
 or d0,d1
 movbu d1,(ss_mask)
9:
 ret [],0

vf_fl:                            /* 1: a film was taken off its COLOR in video since the last photo look */
 .byte 0
 .balign 4
