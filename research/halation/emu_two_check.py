#!/usr/bin/env python3
"""Two photos' Halation at the same moment in om-emu: each keeps its own glow, gray for black and white, else color.

    OM3_EMU=... OM3_CARD=... python3 research/halation/emu_two_check.py BUILD_DIR [--radius] [--out DIR] [--card CARD]

The first photo's pass runs up to the end of its map. There a second photo's pass starts, as from another task. Both must
equal the model: the first has the work area, and the second sleeps until the first is done. A gray glow is the model's brightness with the photo's own Cb / Cr.
--radius: two color photos, the first at Medium and the second at each radius.
"""
import argparse, json, os, pathlib, subprocess, sys, tempfile
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); sys.path.insert(0, str(HERE.parents[1] / 'tools/test'))
import glow_frames, hr_model
from emu_test import elf_symbols

FRAME, MEDIUM, GRAY, MAP_DONE = 'small5', 2, 0x400, 2      # MAP_DONE: hl_tk's d0 once the map is made
RADII = {'tight': 1, 'medium': 2, 'wide': 3}
SLEEP_US = 1000000                                        # one sleep in the emulator: a wait that ends takes few turns


def expected(buf, W, H, pitch, level, gray, radius=MEDIUM):
    e = buf.copy()
    hr_model.halate(e, W, H, pitch, level, radius)
    if gray:
        e.reshape(-1)[1::2] = buf.reshape(-1)[1::2]
    return e.tobytes()


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('build', type=pathlib.Path)
    ap.add_argument('--out', type=pathlib.Path)
    ap.add_argument('--radius', action='store_true', help='two color photos, the second at each radius')
    ap.add_argument('--card', default=os.environ.get('OM3_CARD'))
    a = ap.parse_args()
    out = (a.out or pathlib.Path(tempfile.mkdtemp(prefix='halation-two-'))).resolve()
    out.mkdir(parents=True, exist_ok=True)
    sym = elf_symbols(a.build / 'p.elf')
    make, level = glow_frames.CASES[FRAME]
    buf, W, H, pitch = make()
    buf = np.ascontiguousarray(buf, np.uint8)
    (out / 'in').write_bytes(buf.tobytes())
    size = {'in': str(out / 'in'), 'W': W, 'H': H, 'pitch': pitch}
    word = lambda gray, radius=MEDIUM: level | radius << 8 | (GRAY if gray else 0)
    cases, want = [], {}
    if a.radius:
        runs = [(f'second-{n}', False, False, r) for n, r in RADII.items()]
    else:
        runs = [(f'{"gray" if gray else "color"}-first', gray, not gray, MEDIUM) for gray in (False, True)]
    for n, gray, gray2, radius in runs:
        cases.append({'name': n, **size, 'out': str(out / f'{n}.1'), 'level': word(gray), 'max': 20000000, 'sleepUs': SLEEP_US,
                      'pokes': [[sym['hr_busy'], '00']],
                      'second': {**size, 'at': sym['hl_tk'], 'd0': MAP_DONE, 'out': str(out / f'{n}.2'), 'level': word(gray2, radius)}})
        want[n] = (expected(buf, W, H, pitch, level, gray), expected(buf, W, H, pitch, level, gray2, radius))
    (out / 'spec.json').write_text(json.dumps({'hl_run': sym['hl_sel'], 'flush': sym['FLUSH'], 'lock': sym['LOCK'],
                                               'unlock': sym['UNLOCK'], 'sleep': sym.get('hr_wdl'), 'cases': cases}))
    r = subprocess.run(['node', HERE / 'emu_hl.mjs', os.environ['OM3_EMU'], a.build / 'main.bin', a.card, out / 'spec.json',
                        out / 'res.json'], env={**os.environ, 'OM_EMU_MODEL': 'E147'}, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f'emu_hl.mjs exit {r.returncode}: {r.stderr[-1500:]}')
    bad = 0
    for o in json.loads((out / 'res.json').read_text()):
        clean = o['done'] and o['regsBack'] and o['guard'] and (o['second'] or {}).get('done')
        for k, photo in enumerate(('first', 'second')):
            same = clean and (out / f'{o["name"]}.{k + 1}').read_bytes() == want[o['name']][k]
            bad += not same
            print(f'{"exact" if same else "DIFF":6}{o["name"]}: the {photo} photo' + ('' if clean else ' (did not come back clean)'))
    sys.exit(bad != 0)


if __name__ == '__main__':
    main()
