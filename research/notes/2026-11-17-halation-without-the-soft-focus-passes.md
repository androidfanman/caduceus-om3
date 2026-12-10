---
date: 2026-11-17
status: analysis
areas: [halation]
branch: experiment/halation-no-softfocus
seq: 128
---

## Halation without the Soft Focus passes? (2026-11-17; analysis only; branch experiment/halation-no-softfocus)
- Question: a still with Halation on and Glow 0 sets job flag 0x80 (`xb_cap`), so the camera runs the Soft Focus
  blur and blend at weight 1024 (`xb_wt`) only so that `xb_gs` can call `HL_RUN`. Can `HL_RUN` run from another
  point, so the Soft Focus passes are skipped and the photo stays byte for byte the same?
- **Stopped at step 1: the no-op can't be shown in om-emu.** om-emu has no development job and no image processor
  blend (om-emu `emu/FIDELITY-NOTES.md` "no camera-side development job"; `research/TESTING.md` "What stays
  camera-only"). The blend (stage 0xf005, effect 0x0402) runs on the image processor, not the CPU. So nothing was
  built or changed in firmware.
- Static (analysis): combiner 11's set-up 0x60504ecd takes w from the weight getter and writes +96 = w | w << 16,
  +100 = w (sharp input A), +148 / +152 = 1024 - w (blurred input B), mode +92 / +144 = 0x2a0000, clamps from
  0x605047c1. At w 1024 that is A x 1024 + B x 0. That is a no-op only if the hardware rounds (A x 1024 + r) >> 10
  back to A, which we can't see. The blend also writes a new 0x1000 buffer (memHw rounded up to 64; 5184 already is).
- Work list (builder 0x604b917f..0x604b9561, analysis): 0x604b8c45 appends a stage; 0x604b8c80 holds a pending pair
  (a1 = the stage when more follow, d1 = the stage when it is last); 0x604b8cd7 ends the list and keeps d1 if the
  pending stage is last. Soft Focus classes 0-3: stage 0x604be238 (blur, makes 0x1060 / 0x1061), then the pair
  0x604be2aa / 0x604be445. Our hook (word 0x604b9288) replaces only the "more follow" stage 0x604be2aa, so on the
  camera a Halation-only still has some stage after Soft Focus (h3 camera: the halo shows).
- Hook candidates (analysis only, ranked by risk, none tried):
  1. Lowest: the stage that follows Soft Focus on a plain COLOR still (likely the kind-3 stage 0x0101 pass seen in
     the gl7 / v0.24 logs; which push in the builder is not yet known). Hook its entry word as g_sf does and run
     `HL_RUN` first. Needs both words of its pair, the xb_rv job-type gate (#65: not on types 0x1xx / 0x4x), and a
     check that RAW+JPEG has one main job. Halation would then run after Frame (xb_art), not before it.
  2. Medium-high: the development stage pair at the builder's start (0x604b857b / 0x604b84c6, or 0x604bb367 /
     0x604bb4cd on the other path). Runs on every still job, review pictures included; not known whether 0x1000 is
     complete when the entry returns.
  3. High: keep the current hook and skip `SF_ENT` in `xb_gs` for Halation alone. The blur stage still runs, and its
     0x1060 / 0x1061 buffers are released only by `SF_ENT`: a leak per photo unless the blur stage is skipped too.
- Next (owner's call): a camera probe answers step 1 in one shot. In `xb_gs`, on a Halation-only still, sum the Y and
  C bytes of the input 0x1000 before `SF_ENT` and of the new 0x1000 after it, through `hl_open`'s window, and write
  both sums to the debug log. Equal sums on a few scenes would justify candidate 1.
