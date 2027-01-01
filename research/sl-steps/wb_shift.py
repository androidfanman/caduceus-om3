#!/usr/bin/env python3
"""The camera's WB shift, measured: how the sensor's light becomes JPEG values (data/wb_light.json, which colour_model.py
export hands to LookLab).

usage: wb_shift.py PHOTO_DIR ZERO A+5 A-5 G+5 G-5 [MIX ...]
  names of JPEGs developed from one RAW of a color chart with RAW Data Edit (photos stay outside). With more of them, each
  with a Color Mix and no WB shift, the curve also fits Color Mix, which is a matrix in light. Their values are read from
  the photos, in the steps of firmware v0.43 and later

The rule: JPEG values -> light (one curve for R, G and B) -> back through the camera's colour matrix to the sensor's
R, G, B -> red and blue gains -> the matrix -> the curve. The matrix and the gains are in the maker notes of those
JPEGs (ImageProcessing 0x0200 and 0x0100): a step is 2 % of red and blue, red + blue - for A, both - for G. Only the
curve is fitted here."""
import json, re, sys
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.optimize import least_squares
from color_mix import matrix
from color_space import decode
from photos import blocks, even

OUT = Path(__file__).resolve().parent / 'data' / 'wb_light.json'
MATRIX = np.array([[374, -92, -26], [-38, 344, -50], [4, -52, 304]]) / 256
STEP = 0.02
SHIFTS = [(5, 0), (-5, 0), (0, 5), (0, -5)]
XMP_VERSION = 3                        # the photo's XMP with Color Mix in today's steps
KNOTS = np.array([0, .08, .16, .25, .35, .45, .55, .65, .75, .85, .93, 1])
EVEN, THIN = 14, 18                    # levels a block may differ from its neighbours; every n-th is used
DARK, LOW, HIGH = 40, 4, 250           # levels: too dark to say anything, and cut off at either end
SMOOTH = 60
POINTS = 129


def gains(ab, gm):
    return np.array([1 + STEP * (ab - gm), 1, 1 - STEP * (ab + gm)])


def light(p):
    y = np.concatenate([[0], np.cumsum(np.exp(p))])
    return PchipInterpolator(KNOTS, y / y[-1])


def develop(curve, rgb, m):
    x = np.linspace(0, 1, 2049)
    y = curve(x)
    return np.interp(np.clip(np.interp(rgb, x, y) @ m.T, 0, 1), y, x)


def colours(folder, names):
    photos = [blocks(Path(folder) / f'{n}.JPG') for n in names]
    ok = photos[0].max(2) > DARK
    for a in photos:
        ok &= (a.max(2) < HIGH) & (a.min(2) > LOW) & even(a, EVEN)
    return [a[ok][::THIN] / 255 for a in photos]


def color_mix_of(path):
    data = Path(path).read_bytes()
    version, mix = (re.search(rb'cad:' + k + rb'="([^"]*)"', data) for k in (b'Version', b'Mix'))
    if not (version and mix and int(version[1]) == XMP_VERSION):
        sys.exit(f'{path}: no Color Mix in the steps of firmware v0.43 and later')
    return [int(v) for v in mix[1].split(b',')]


def main(folder, names):
    zero, *after = colours(folder, names)
    mixes = [np.array(matrix(color_mix_of(Path(folder) / f'{n}.JPG'))) / 256 for n in names[1 + len(SHIFTS):]]
    start = np.log(np.diff(decode(KNOTS)))
    changes = [MATRIX @ np.diag(gains(*s)) @ np.linalg.inv(MATRIX) for s in SHIFTS] + mixes
    left = lambda p: [(develop(light(p), zero, m) - t) * 255 for m, t in zip(changes, after)]
    resid = lambda p: np.concatenate([*(e.ravel() for e in left(p)), np.diff(p - start) * SMOOTH])
    fit = least_squares(resid, start)
    print(len(zero), 'colours; RMS levels per photo:', *(f'{np.sqrt((e ** 2).mean()):.2f}' for e in left(fit.x)))
    curve = np.round(light(fit.x)(np.linspace(0, 1, POINTS)), 5).tolist()
    OUT.write_text(json.dumps({'wbStep': STEP, 'matrix': MATRIX.round(6).tolist(), 'curve': curve}) + '\n')


if __name__ == '__main__':
    if len(sys.argv) < 7:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2:])
