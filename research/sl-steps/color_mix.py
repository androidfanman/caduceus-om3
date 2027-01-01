#!/usr/bin/env python3
"""Color Mix: the exact model of the firmware's matrix (colourmix.inc mx_mat) and of LookLab's (webapp/src/curves.ts).

Six values per COLOR / film, -10..+10: for red, green and blue (j = 0, 1, 2) a hue h and a saturation s (stored h R, s R,
h G, s G, h B, s B). One step is 10 units of Lightroom's Calibration slider for that primary. Lightroom moves its own
primaries, so the camera's linear light goes to Lightroom's (S), takes Lightroom's hue and then its saturation, and
comes back:
    M = inv(S) . Sat . Hue . S
    Hue:  M[next][j] = +H h / 10,  M[prev][j] = -H h / 10        (R -> G -> B -> R)
    Sat:  M[next][j] = M[prev][j] = -K s / 10
each diagonal making its row 1, so greys stay grey. S, H and K are measured (research/sl-steps/calibration.py). matrix()
is this in whole numbers, 256 = 1.0, as the firmware computes it. The camera then multiplies it by its own matrix
(0x60514290) and scales each row to 128 (0x605144ef).

Up to v0.42 a value was -7..+7 and column j was M[next][j] = 8 (h - s), M[prev][j] = 8 (-h - s) of 256: old_matrix().
convert() gives the new values for old ones, back() the old for new.

Part of the color model (colour_model.py mix). It needs only numpy and color_space.py, as the firmware build uses it too.

usage: python3 color_mix.py       the numbers the firmware and LookLab use -> webapp/src/data/color_mix.json,
                                 and cases for LookLab's tests -> webapp/tests/color-mix.fixture.json
       python3 color_mix.py --check   fail when those files are out of date, or when the whole-number matrix is off
"""
import json
import pathlib
import random
import sys

import numpy as np

from color_space import de2000, decode, encode

REPO = pathlib.Path(__file__).resolve().parents[2]
DATA = REPO / 'webapp/src/data/color_mix.json'
FIXTURE = REPO / 'webapp/tests/color-mix.fixture.json'      # what LookLab's tests compare with
MEASURED = REPO / 'webapp/src/data/measured_colour.json'
MAX, OLD_MAX, OLD_UNIT = 10, 7, 8
SHIFT = 12                       # the fixed point of scene, back, hue and sat
MAP_SHIFT = 10                   # and of old_to_new
MATRIX_ERROR = 2.0               # the most an entry may be off, of 256
SEARCH_COLORS = [*([h, s, .65] for h in range(0, 360, 30) for s in (.3, .6))]    # HSV: what convert() compares on
SEARCH_RGB = [(.5, .5, .5), (.8, .6, .5), (.4, .25, .2)]                         # and a gray and two skins


def measured():
    c = json.loads(MEASURED.read_text())['lightroom']['calibration']
    return np.array(c['scene']['natural']), c['hue'], c['sat']


def primaries(toward, other):
    """The 3 x 3 whose column j moves primary j by toward[j] into the next one and by other[j] into the one before."""
    m = np.zeros((3, 3))
    for j in range(3):
        m[(j + 1) % 3, j], m[(j + 2) % 3, j] = toward[j], other[j]
    return m + np.diag(1 - m.sum(1))


def calibration(v, hue, sat):
    """Lightroom's sliders (as v, 1 = a slider at 100) in its own light: all Hue first, then all Saturation."""
    h, s = np.array(v[0::2], float), np.array(v[1::2], float)
    return primaries(-sat * s, -sat * s) @ primaries(hue * h, -hue * h)


def exact(v):
    scene, hue, sat = measured()
    return np.linalg.inv(scene) @ calibration(np.array(v, float) / MAX, hue, sat) @ scene


def old_matrix(v):
    """The mix of firmware up to v0.42, whose photos wb_shift.py measured."""
    v = np.array(v, float) * OLD_UNIT / 256
    return primaries(v[0::2] - v[1::2], -v[0::2] - v[1::2])


def numbers():
    """The constants, as the firmware and LookLab use them."""
    scene, hue, sat = measured()
    one = 1 << SHIFT
    step = np.eye(6)
    new = np.array([(exact(u / 100) - np.eye(3)).ravel() * 100 for u in step]).T    # a hundredth of a step: the slope at 0
    old = np.array([(old_matrix(u) - np.eye(3)).ravel() for u in step]).T
    whole = lambda a: np.rint(a).astype(int).tolist()
    return {'note': 'Made by research/sl-steps/color_mix.py; do not edit.', 'max': MAX, 'old_max': OLD_MAX, 'old_unit': OLD_UNIT,
            'shift': SHIFT, 'scene': whole(scene * one), 'back': whole(np.linalg.inv(scene) * one),
            'hue': round(hue * one / MAX), 'sat': round(sat * one / MAX),
            'map_shift': MAP_SHIFT, 'old_to_new': whole(np.linalg.lstsq(new, old, rcond=None)[0] * (1 << MAP_SHIFT)),
            'new_to_old': whole(np.linalg.lstsq(old, new, rcond=None)[0] * (1 << MAP_SHIFT))}


N = numbers()


def matrix(v):
    """v = [h R, s R, h G, s G, h B, s B] -> 3 x 3 rows (s16, 256 = 1.0), every step in whole numbers"""
    one, rng = 1 << SHIFT, range(3)

    def part(x, toward, other):
        m = [[0] * 3 for _ in rng]
        for j in rng:
            m[(j + 1) % 3][j], m[(j + 2) % 3][j] = toward * x[j], other * x[j]
        for i in rng:
            m[i][i] = one - sum(m[i])
        return m

    def times(a, b):
        return [[sum(a[i][k] * b[k][c] for k in rng) for c in rng] for i in rng]

    v = [int(x) for x in v]
    change = [[(x >> SHIFT) - one * (i == c) for c, x in enumerate(r)]
              for i, r in enumerate(times(part(v[1::2], -N['sat'], -N['sat']), part(v[0::2], N['hue'], -N['hue'])))]
    change = [[x >> SHIFT for x in r] for r in times(change, N['scene'])]
    down = 2 * SHIFT - 8
    m = [[(x + (1 << (down - 1))) >> down for x in r] for r in times(N['back'], change)]
    for i in rng:
        m[i][i] = 256 - sum(m[i][c] for c in rng if c != i)
    return m


def mapped(v, rows, top):
    """The straight map: what the camera does to old values."""
    half = 1 << (MAP_SHIFT - 1)
    return [max(-top, min(top, (sum(a * int(x) for a, x in zip(r, v)) + half) >> MAP_SHIFT)) for r in rows]


def _search_colors():
    import colorsys
    c = np.array([colorsys.hsv_to_rgb(h / 360, s, v) for h, s, v in SEARCH_COLORS] + SEARCH_RGB)
    return decode(c)


def difference(a, b):
    """The mean CIEDE2000 between two matrices on SEARCH_COLORS."""
    light = _search_colors()

    def seen(m):
        return encode(np.clip(light @ np.array(m).T, 0, 1))
    return float(de2000(seen(a), seen(b)).mean())


def _nearest(target, v, make, top):
    """From v, one step of one value at a time while it comes closer to the matrix target."""
    far = difference(target, make(v))
    while True:
        near = [v[:i] + [v[i] + d] + v[i + 1:] for i in range(6) for d in (-1, 1) if abs(v[i] + d) <= top]
        best, w = min((difference(target, make(w)), w) for w in near)
        if best >= far - 1e-9:
            return v, far
        far, v = best, w


def convert(v):
    """Old values -> (new values, the difference left), as LookLab and the films have it: the map, then a search."""
    return _nearest(old_matrix(v), mapped(v, N['old_to_new'], MAX), lambda w: np.array(matrix(w)) / 256, MAX)


def back(v):
    """New values -> (old values, the difference left), for the files of firmware up to v0.42."""
    return _nearest(np.array(matrix(v)) / 256, mapped(v, N['new_to_old'], OLD_MAX), old_matrix, OLD_MAX)


def cases():
    """Settings with their matrix, and values converted each way."""
    rng = random.Random(2)

    def some(top, n):
        ends = [[top * (i == k) * sign for k in range(6)] for i in range(6) for sign in (-1, 1)] + [[top] * 6, [-top] * 6]
        return ends + [[rng.randint(-top, top) for _ in range(6)] for _ in range(n)]
    return {'note': N['note'], 'matrix': [[v, matrix(v)] for v in some(MAX, 40)],
            'convert': [[v, convert(v)[0]] for v in some(OLD_MAX, 20)], 'back': [[v, back(v)[0]] for v in some(MAX, 20)]}


def check():
    assert json.loads(FIXTURE.read_text()) == cases(), f'{FIXTURE} is out of date: run color_mix.py'
    assert json.loads(DATA.read_text()) == N, f'{DATA} is out of date: run color_mix.py'
    assert matrix([0] * 6) == [[256, 0, 0], [0, 256, 0], [0, 0, 256]]
    rng, worst, top = random.Random(1), 0, 0
    for _ in range(3000):
        v = [rng.choice((-MAX, MAX)) if rng.random() < .2 else rng.randint(-MAX, MAX) for _ in range(6)]
        m = np.array(matrix(v))
        assert (m.sum(1) == 256).all(), v
        worst, top = max(worst, np.abs(m - exact(v) * 256).max()), max(top, np.abs(m).max())
    print(f'worst entry {worst:.2f} / 256 off, largest {top}')
    assert worst < MATRIX_ERROR and top < 1 << 15


def write():
    """Both files, from measured_colour.json as it is now."""
    global N
    N = numbers()
    DATA.write_text(json.dumps(N) + '\n')
    FIXTURE.write_text(json.dumps(cases()) + '\n')


if __name__ == '__main__':
    if '--check' not in sys.argv:
        write()
    check()
