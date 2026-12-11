---
date: 2026-11-12
status: emulator
areas: [shading, bugs]
issues: [22]
seq: 49
---

## Gentler Shading (#22): first look and probe s1 (2026-11-12; analysis + emulator only)
- Owner: make Shading less powerful (roadmap: -5 / +5 like today's -2 / +2, finer steps between; #22: "make the
  camera match your looklab", whose preview is f = 1 + 0.07 s r^1.5 on RGB, r = (distance / half-diagonal)^2).
- Static (analysis): request **+1752** (s8) is the Shading level; in code it is read (as a byte) only by combiner 33's
  handler 0x60505142 (also +1089 in kind-3 records), and only for its **sign**. With Shading on the handler sets a
  "shading block" in the combiner config (O+7988): +128 = {512 << 16 | 0 (darker) or 1023 (lighter)}, +132 512,
  +136 / +140 0, +144 0x151500, +148 0x04000400, +152 1024 (the MONO branch zeroes 128..148 and sets +144 0x2a1500
  when Shading is 0). None of them carries the level's size, so the amount is set elsewhere (candidates: the
  development's radial shading table, `ausEffectiveShadingCoefficient[64]` at +124 of the struct the RAW-parameter
  dump 0x61a3171b prints, with `ucShadingCancel` at +252; not traced). Readers of +1753 (0x60501066) index 18-entry
  hue tables (toning / colour filter), not Shading.
- Probe s1 (branch `experiment/shading-probe-s1`, VERSION "v0.28-dev (shading probe s1)"): combiner 33's handler word
  (table 0x606cc794, entry 33) -> sh_h33 (ext12): the stock handler in a dispatcher-like frame (`call
  h33_stock,[d2,d3,a2,a3],28`, as the archived gl4 s_h / xb_h33), then for kind-0 requests with +1752 != 0 and the
  COLOR context: COLOR 2 +128's 512 -> 205, COLOR 3 +132 512 -> 205, COLOR 4 +152 1024 -> 410 (40 %); COLOR 1 stock.
  om-emu: boots, menus and half-press as t2 (the emulator runs no development, so the hook itself is camera-only).
  Package: E1479999.BIN 44816a42…, GUIDES.BIN 237ef8ee…. Camera: Shading -5 (and +5) on COLOR 1-4, one even-lit
  photo each.
- **s1 camera (owner, 2026-11-12; PB122284-291, 17 mm f1.8 1/40 ISO 400, plain wall, Shading -5 then +5 on COLOR
  1-4):** Y by radius (centre .. corner, 400x300): stock -5 130 -> 7 (corner / centre **0.057**), +5 131 -> 243
  (1.85). COLOR 2 (+128 upper half 205): corners **olive** (-5) / **yellow** (+5); COLOR 3 (+132 205): **green** /
  **cyan**; COLOR 4 (+152 410): about stock (corner 8.5 vs 7.4). So **+128 = {Cb target << 16 | Y target 0 / 1023},
  +132 = Cr target (512 neutral)**: the corners are blended toward that colour by a radial mask that is ~1 at the
  corners at -5 / +5; +152 is not its strength. The mask's strength is set elsewhere.
- Probe s2 (branch experiment/shading-probe-s1, VERSION "v0.28-dev (shading probe s2)"): COLOR 2 +192 1024 -> 410
  (the dispatcher's default for every combiner), COLOR 3 +148 -> 0x019a019a, COLOR 4 Y target 0 -> 409 / 1023 -> 614
  (tells a linear blend toward grey from a multiplicative one), + the GLOG.BIN logger (xblock XB_LOG 1; copy A = the
  first kind-0 request's first 1856 B) for COLOR 1 at -5 / -3 / -1. Package E1479999.BIN d87eaf60…, GUIDES.BIN
  06ba2216…; om-emu: boots, saves (no capture there, so no log).
- **s2 camera (owner, 2026-11-12; PB122292-297, room with a window, 17 mm f1.8 1/100 ISO 200; COLOR 1 at -5 / -3 /
  -1, COLOR 2-4 at -5) + GLOG.BIN ('GLG3', 10 marks: two per photo, the first two photos overwritten):**
  - Each photo has two kind-0 developments: key 0xb0000 (context key 11, effect 0x0c00, combiner 33) and key 0x20000
    (context key 2, effect 0, combiner 0), then kind-3 finals. The request differs between -1 and -5 (both
    developments) only at **+1752** (0xff / 0xfb), +1655 / +1663 (1 / 0), +1590 (105 / 0, first development only)
    and +1556..+1559 (0 / 48, 95, 98; +1557 differs between the -5 shots too): **no strength table in the request**;
    the level reaches the mask some other way (not traced).
  - Y by radius (centre .. corner): -5 105 / 74 (r .45-.6) / 22 (.7-.8) / 3.5 (corner); -3 114 / 78 / 25 / 5.1;
    -1 107 / 80 / 30 / 8.8: the camera's levels mostly move the ring inwards; even -1 leaves the corner at ~8 %.
  - COLOR 2 (+192 1024 -> 410): the **whole picture** at ~0.40 (an overall gain, set to 1024 by the dispatcher for
    every combiner). COLOR 3 (+148 -> 0x019a019a): about stock. COLOR 4 (Y target 409): the corners go **grey and
    foggy** (dark areas lifted): the blend is linear toward the target colour, Y' = Y + m (Yt - Y). So a softer
    target is no way to a gentler vignette, and the mask amount is still unfound.
  - Options: (1) our own CPU vignette on stills (the Control Panel's f = 1 + 0.07 s r^1.5, any step
    size; camera Shading 0; route as halation: Soft Focus passes at weight 1024 + a CPU pass; not in live view; a
    little slower saves); (2) more probes for the mask amount (keeps live view, no time cost, uncertain).
- **Owner (2026-11-12): "if it isn't easy to do, let's scrap it"**, then: not "not possible" but **difficult**:
  Gentler Shading is parked (ROADMAP "Difficult (parked)"; #22 to be answered so). The probes stay on `experiment/shading-probe-s1` (s1, s2) for
  anyone who picks it up: the next lead would be the mask's source (the radial `ausEffectiveShadingCoefficient` table
  or another unit configured from request +1752 / +1590).
