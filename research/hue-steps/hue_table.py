#!/usr/bin/env python3
"""#172 even hue steps: the raw hue value per colour and step for the firmware's hue table (hue_tab in
firmware/src/editor.s), and what the change does to the films' hue settings (webapp/scripts/films.py).

Test 2 on: from MEASURED, the camera's turn per 1000 raw at each colour's own hue, photographed in test 1 (2026-12-15,
measure.py on the hue target, Hue +-5 per colour). Test 1 used LookLab's fitted OM3_CAL hueDown / hueUp (--fit), which
turned out to be the model's sector settings, not the turn a colour gets: Yellow's 19 a step is about 8 on the camera.

usage: hue_table.py [--deg-per-step 6] [--asm] [--films]

Degrees are LookLab's hue degrees (the angle in the JPEG's Cb / Cr plane, as preview.ts turns colours), per camera
Hue step at the colour's centre. The camera's Hue goes -5..+5 (LookLab too); the table also fills -7..+7, which
the firmware accepts from a card file. Camera Hue - = OM3_CAL.hueDown, Hue + = hueUp. Today the firmware writes raw
-1000 x step for every colour (Hue + = negative raw). A colour whose fitted degrees are unmeasured or too small to scale
(UNKNOWN) keeps 1000 per step until a camera shot measures it.
"""
import argparse, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
SECTORS = ['Yellow', 'Orange', 'Orange-red', 'Red', 'Magenta', 'Violet', 'Blue', 'Blue-cyan', 'Cyan', 'Green-cyan',
           'Green', 'Yellow-green']
MIN_FIT = 2.0        # degrees per step: below this the fit can't be scaled (Violet, Green Hue -)
RAW_CAP = 2100       # raw per step at most (10500 at step 5; today 1000 / 5000)


def om3_cal():
    t = (ROOT / 'webapp/src/preview.ts').read_text()
    get = lambda k: [float(x) for x in re.search(rf'{k}: \[([^\]]*)\]', t).group(1).split(',')]
    return get('hueDown'), get('hueUp')


# Camera-measured (test 1, 2026-12-15): LookLab degrees (Cb / Cr angle of the JPEG) per 1000 raw, at the colour's own
# hue, (Hue -, Hue +). The largest turn over the target's full and darker rows, 15 degrees apart: a narrow colour's peak
# can fall between two patches (Red, Blue-cyan, Cyan: maybe a little more). Linear in raw (each colour was shot at
# one raw; Green at 5000 and 10350 gave the same per 1000).
MEASURED = [(8.22, 6.55), (7.88, 7.65), (7.06, 8.98), (5.39, 5.54), (6.91, 6.57), (7.33, 7.33), (8.41, 7.62),
            (7.33, 4.63), (8.80, 9.15), (6.23, 5.79), (6.72, 6.69), (7.57, 6.68)]


def table(deg, fit=False):
    if not fit:
        rows, per = [], []
        for c in range(12):
            ks = [min(RAW_CAP, round(1000 * deg / m / 10) * 10) for m in MEASURED[c]]
            per.append(ks)
            rows.append([round(-ui * (ks[1] if ui > 0 else ks[0])) for ui in range(-7, 8)])
        return rows, per
    return table_fit(deg)


def table_fit(deg):
    """raw[c][ui + 7] for ui -7..7, and the per-step raw per colour (down, up; None = unknown, kept at 1000)."""
    down, up = om3_cal()
    rows, per = [], []
    for c in range(12):
        ks = []
        for fit in (down[c], up[c]):
            known = fit >= MIN_FIT and SECTORS[c] != 'Red'          # Red: no chart patch, 5.5 is the old guess
            ks.append(min(RAW_CAP, round(1000 * deg / fit / 10) * 10) if known else None)
        per.append(ks)
        kd, ku = (k if k is not None else 1000 for k in ks)
        rows.append([round(-ui * (ku if ui > 0 else kd)) for ui in range(-7, 8)])
    return rows, per


def films():
    sys.path.insert(0, str(ROOT / 'webapp/scripts'))
    import films as F
    return F.GRADED, F.CAMERA


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--deg-per-step', type=float, default=6.0)
    ap.add_argument('--asm', action='store_true', help='print the .hword rows for hue_tab')
    ap.add_argument('--films', action='store_true', help='each film hue setting: degrees today, after, remapped step')
    ap.add_argument('--fit', action='store_true', help="test 1's table (from LookLab's OM3_CAL), not the measured one")
    a = ap.parse_args()
    down, up = (om3_cal() if a.fit else ([m[0] * 1 for m in MEASURED], [m[1] for m in MEASURED]))
    rows, per = table(a.deg_per_step, a.fit)
    if a.asm:
        for c, r in enumerate(rows):
            print(' .hword ' + ','.join(str(v) for v in r) + f',0   /* {SECTORS[c]} */')
        return
    print(f'target {a.deg_per_step:.2f} deg per step, {5 * a.deg_per_step:.0f} deg at +-5')
    print(f'{"colour":12} {"now -":>6} {"now +":>6} {"raw/step -":>10} {"raw/step +":>10}  today at +-5 (deg)')
    for c in range(12):
        f = lambda k: 'keep 1000' if k is None else str(k)
        print(f'{SECTORS[c]:12} {down[c]:6.1f} {up[c]:6.1f} {f(per[c][0]):>10} {f(per[c][1]):>10}  '
              f'{-5 * down[c]:6.0f} / {5 * up[c]:+5.0f}')
    if a.films:
        G, CAM = films()
        print('\nfilm: colour value -> deg today, deg after (same value), value that keeps today\'s deg')
        moved = []
        for name, g in G.items():
            out = []
            for c, v in enumerate(g['hue']):
                if not v:
                    continue
                fit = (down if v < 0 else up)[c]
                known = per[c][0 if v < 0 else 1] is not None
                today = v * fit
                after = v * a.deg_per_step if known else today
                keep = round(today / a.deg_per_step) if known else v
                out.append(f'{SECTORS[c]} {v:+d}: {today:+.0f} -> {after:+.0f} (keep: {keep:+d})')
                moved.append(abs(after - today))
            if out:
                print(f'{"*" if name in CAM else " "} {name}: ' + '; '.join(out))
        print(f'\n{len(moved)} hue settings in {sum(any(g["hue"]) for g in G.values())} films; change at the same value: '
              f'mean {sum(moved) / len(moved):.1f} deg, max {max(moved):.0f} deg (* = one of the camera\'s FILM 1-20)')


if __name__ == '__main__':
    main()
