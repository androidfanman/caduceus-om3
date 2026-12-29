#!/usr/bin/env python3
"""Lightroom's six Calibration sliders as a 3 x 3 matrix in light, from the plug-in's exports (menu lines 5 and 6).

  calibration.py collect EXPORT_DIR    chart-*.tif and raw-*.tif to data/calibration.json (colors only; needs tifffile)
  calibration.py fit                   the model's numbers and its error, also on exports not used in the fit
  calibration.py reach                 Lightroom's sliders in steps of the camera's Color Mix

Values in the file are ProPhoto RGB in light, 0..1. The chart's are its patches. A RAW's are even areas of the photo, the
same ones in every export."""
import functools, json, sys
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.optimize import least_squares
from calib_target import HUES, ROWS, cells
from photos import de2000, even
from wb_shift import MIX_UNIT, develop, mix_matrix

HERE = Path(__file__).resolve().parent
FILE = HERE / 'data/calibration.json'
LIGHT = HERE / 'data/wb_light.json'
SLIDERS = ['RedHue', 'RedSaturation', 'GreenHue', 'GreenSaturation', 'BlueHue', 'BlueSaturation']
KNOTS = [-100, -50, 50, 100]                # fitted; the chart's other values are checks
PRO_GAMMA, FULL, DIGITS = 1.8, 65535, 5
BLOCK, EVEN, DARK, SAMPLES = 8, 12, .004, 400       # a RAW's areas: pixels, levels of 255, light, how many are kept
POINTS = 12                                 # steps of the tone curve
PROFILES = ('natural', 'standard')          # Camera Natural, Adobe Standard: the RAW's exports
INSIDE = (.02, .98)                         # sRGB values: colors a JPEG holds without clipping
MIX_MAX = 7                                 # webapp/src/curves.ts MIX_MAX
TOGETHER = [                                # as TOGETHER in lr-plugin/compare_export.lrdevplugin/Core.lua
    {'RedHue': 50, 'GreenHue': 50, 'BlueHue': 50}, {'RedSaturation': 50, 'GreenSaturation': 50, 'BlueSaturation': 50},
    {'RedHue': 60, 'GreenHue': -60}, {'RedHue': 50, 'RedSaturation': 50},
    {'GreenHue': -80, 'GreenSaturation': 40, 'BlueHue': -60, 'BlueSaturation': 30},
    {'RedHue': 20, 'RedSaturation': -30, 'GreenHue': 40, 'BlueHue': -100, 'BlueSaturation': 60}]
CHECKS = [f'together{i + 1}' for i in range(len(TOGETHER))]
ORDER = ('hsl', 'saturation', 'curve')      # exports with another setting, each also with -calibration
SINGLE = ['zero', *(f'{s}{v:+d}' for s in SLIDERS for v in KNOTS)]
NEEDED = {'chart': [*SINGLE, *CHECKS, *(o + e for o in ORDER for e in ('', '-calibration')), 'zero-again'],
          'raw': [*(f'{p}-{n}' for p in PROFILES for n in SINGLE), 'profile-zero', 'profile-calibration']}
PRO_XYZ = np.array([[.7976749, .1351917, .0313534], [.2880402, .7118741, .0000857], [0, 0, .82521]])
D50_SRGB = np.array([[3.1338561, -1.6168667, -.4906146], [-.9787684, 1.9161415, .0334540], [.0719453, -.2289914, 1.4052427]])
PRO_SRGB = D50_SRGB @ PRO_XYZ
PRO_SRGB /= PRO_SRGB.sum(1, keepdims=True)   # white to white exactly


def encode(x):
    return np.where(x <= .0031308, 12.92 * x, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)


def difference(a, b):
    return de2000(*(np.clip(encode(c @ PRO_SRGB.T), 0, 1) for c in (a, b)))


# --- exports to colors ------------------------------------------------------------------------------------------------

def picture(path):
    import tifffile
    return (tifffile.imread(path)[..., :3] / FULL) ** PRO_GAMMA


def patches(a):
    h, w = a.shape[:2]
    return np.array([np.median(a[int(y0):int(y1), int(x0):int(x1)].reshape(-1, 3), 0) for _, _, x0, y0, x1, y1 in cells(w, h, .25)])


def area_means(a):
    h, w = (x // BLOCK * BLOCK for x in a.shape[:2])
    return a[:h, :w].reshape(h // BLOCK, BLOCK, w // BLOCK, BLOCK, 3).mean((1, 3))


def complete(kind, files):
    """Stops before anything is written when a canceled run left out exports. The last ones of each run are in NEEDED."""
    missing = [n for n in NEEDED[kind] if n not in files]
    if missing:
        sys.exit(f'{kind}: {len(missing)} exports are missing, such as {kind}-{missing[0]}.tif. Run the menu line again.')


def collect(folder):
    """The kinds found in the folder. The other kind stays in the file as it is."""
    out = {}
    chart = {p.stem[6:]: p for p in sorted(folder.glob('chart-*.tif'))}
    if chart:
        complete('chart', chart)
        out['chart'] = {n: patches(picture(p)) for n, p in chart.items()}
    raw = {p.stem[4:]: p for p in sorted(folder.glob('raw-*.tif'))}
    if raw:
        complete('raw', raw)
        zero = area_means(picture(raw['natural-zero']))
        ok = np.argwhere(even(np.clip(encode(zero @ PRO_SRGB.T), 0, 1) * 255, EVEN) & (zero.max(2) > DARK) & (zero.max(2) < .95))
        pick = ok[np.linspace(0, len(ok) - 1, min(SAMPLES, len(ok))).astype(int)]
        out['raw'] = {n: area_means(picture(p))[pick[:, 0], pick[:, 1]] for n, p in raw.items()}
    if not out:
        sys.exit(f'{folder}: no chart-*.tif or raw-*.tif')
    kept = json.loads(FILE.read_text()) if FILE.exists() else {}
    new = {k: {n: np.round(v, DIGITS).tolist() for n, v in e.items()} for k, e in out.items()}
    FILE.write_text(json.dumps(kept | new, separators=(',', ':')) + '\n')
    print(f'{FILE}: ' + ', '.join(f'{k} {len(e)} exports, {len(e[next(iter(e))])} colors' for k, e in out.items()))


# --- the model --------------------------------------------------------------------------------------------------------
# Lightroom keeps the picture in light before its tone curve. So: back through the tone curve, the matrix, the tone curve
# again. On a color the curve moves the largest and the smallest channel, the middle one keeps its place between them.

def shift(settings, kind, strength):
    """The 3 x 3 of the three Hue or the three Saturation sliders: column j is primary j, each row adds up to 1."""
    m = np.zeros((3, 3))
    for j, name in enumerate(('Red', 'Green', 'Blue')):
        v = strength * settings.get(name + kind, 0) / 100
        m[(j + 1) % 3, j], m[(j + 2) % 3, j] = (v, -v) if kind == 'Hue' else (-v, -v)
    return m + np.diag(1 - m.sum(1))


def matrix(settings, hue, sat):
    """All Hue sliders first, then all Saturation sliders."""
    return shift(settings, 'Saturation', sat) @ shift(settings, 'Hue', hue)


def curves(knots):
    """(picture to light, light to picture), both on values ** (1 / PRO_GAMMA), from the steps between the points."""
    y = np.r_[0, np.cumsum(np.exp(knots))]
    x = np.linspace(0, 1, len(y))
    return PchipInterpolator(x, y / y[-1]), PchipInterpolator(y / y[-1], x)


def bend(curve, c):
    c = np.clip(c, 0, 1)
    lo, hi = c.min(1, keepdims=True), c.max(1, keepdims=True)
    a, b = (np.clip(curve(v ** (1 / PRO_GAMMA)), 0, 1) ** PRO_GAMMA for v in (lo, hi))
    return np.where(hi > lo, a + (b - a) * (c - lo) / np.where(hi > lo, hi - lo, 1), a)


def model(q, before, settings):
    """q: hue strength, saturation strength, the curve's steps"""
    to, back = curves(q[2:])
    return bend(back, bend(to, before) @ matrix(settings, *q[:2]).T)


def steps(exports, prefix=''):
    """{export: its Calibration settings} for the exports with nothing but Calibration."""
    out = {f'{s}{v:+d}': {s: v} for s in SLIDERS for v in range(-100, 101, 25) if v}
    out |= {f'together{i + 1}': t for i, t in enumerate(TOGETHER)}
    return {n: s for n, s in out.items() if prefix + n in exports}


def fit(exports, prefix=''):
    """The model closest to the single sliders at KNOTS. Differences are taken on values ** (1 / 2.4), close to how the
    eye sees them. A few odd ones hardly count."""
    used = {n: s for n, s in steps(exports, prefix).items() if n not in CHECKS and list(s.values())[0] in KNOTS}
    seen = lambda c: np.maximum(c, 0) ** (1 / 2.4)
    off = lambda q: np.concatenate([(seen(model(q, exports[prefix + 'zero'], s)) - seen(exports[prefix + n])).ravel()
                                    for n, s in used.items()])
    return least_squares(off, np.r_[1 / 3, .4, np.zeros(POINTS)], loss='soft_l1', f_scale=.01).x


def errors(q, exports, names, prefix=''):
    known = steps(exports, prefix)
    return np.concatenate([difference(model(q, exports[prefix + 'zero'], known[n]), exports[prefix + n]) for n in names])


# --- on a RAW ---------------------------------------------------------------------------------------------------------
# There the matrix comes before Adobe's color table of the profile. LookLab starts from a finished picture. It goes back
# to light with the camera's curve (wb_shift.py). A 3 x 3 of the profile then gives the scene's ProPhoto RGB, where the
# matrix acts. The result goes back the same way.

@functools.lru_cache
def camera_curve():
    return np.array(json.loads(LIGHT.read_text())['curve'])


def on_picture(scene, srgb, settings, strengths):
    y = camera_curve()
    m = np.linalg.inv(scene) @ matrix(settings, *strengths) @ scene
    return develop(lambda x: np.interp(x, np.linspace(0, 1, len(y)), y), srgb, m)


def raw_pictures(exports, profile):
    """(the sRGB colors with all at 0, {export: (its settings, its sRGB colors)}), only colors inside sRGB at 0."""
    prefix = profile + '-'
    zero = encode(exports[prefix + 'zero'] @ PRO_SRGB.T)
    ok = (zero.min(1) >= INSIDE[0]) & (zero.max(1) <= INSIDE[1])
    return zero[ok], {n: (s, np.clip(encode(exports[prefix + n][ok] @ PRO_SRGB.T), 0, 1)) for n, s in steps(exports, prefix).items()}


def fit_scene(zero, after, strengths):
    """The profile's 3 x 3 from the picture's light to the scene's ProPhoto RGB. White stays white."""
    whole = lambda k: np.column_stack([k.reshape(3, 2), 1 - k.reshape(3, 2).sum(1)]) @ np.linalg.inv(PRO_SRGB)
    off = lambda k: np.concatenate([(on_picture(whole(k), zero, s, strengths) - c).ravel() for s, c in after.values()])
    return whole(least_squares(off, np.eye(3)[:, :2].ravel(), loss='soft_l1', f_scale=.02).x)


def scene_errors(scene, zero, after, strengths):
    return np.concatenate([de2000(on_picture(scene, zero, s, strengths), c) for s, c in after.values()])


def numbers():
    """What LookLab reads (colour_model.py export): the sliders' strengths at 100 and each profile's 3 x 3."""
    data = load()
    strengths = np.round(fit(data['chart'])[:2], 3)
    return {'hue': float(strengths[0]), 'sat': float(strengths[1]),
            'scene': {p: np.round(fit_scene(*raw_pictures(data['raw'], p), strengths), 4).tolist() for p in PROFILES}}


def say(label, e):
    print(f'  {label:32} mean {e.mean():.2f}, 95 of 100 below {np.percentile(e, 95):.2f}, worst {e.max():.2f}')


def load():
    return {k: {n: np.array(v) for n, v in e.items()} for k, e in json.loads(FILE.read_text()).items()}


def show_fit():
    data = load()
    np.set_printoptions(precision=3, suppress=True)
    x = data['chart']
    q, zero, grays = fit(x), x['zero'], slice(len(ROWS) * len(HUES), None)
    single = {n: list(s.values())[0] for n, s in steps(x).items() if n not in CHECKS}
    print(f'chart: hue {q[0]:.3f}, saturation {q[1]:.3f} at 100')
    say('without a model', np.concatenate([difference(zero, x[n]) for n in single]))
    say('fitted', errors(q, x, [n for n, v in single.items() if v in KNOTS]))
    say('values not in the fit', errors(q, x, [n for n, v in single.items() if v not in KNOTS]))
    say('together, not in the fit', errors(q, x, CHECKS))
    for n in ORDER:
        say(f'if it came after {n}', difference(model(q, x[n], TOGETHER[-1]), x[n + '-calibration']))
    print('  grays move at most', round(max(difference(zero[grays], x[n][grays]).max() for n in single), 2))
    for p in PROFILES if 'raw' in data else ():
        zero, after = raw_pictures(data['raw'], p)
        half = lambda i: (zero[i::2], {n: (s, c[i::2]) for n, (s, c) in after.items()})
        print(f'RAW, {p}: {len(zero)} colors, the 3 x 3 fitted on every other one')
        say('without a model', np.concatenate([de2000(zero, c) for _, c in after.values()]))
        say('the other colors', scene_errors(fit_scene(*half(0), q[:2]), *half(1), q[:2]))


# --- against the camera's Color Mix ------------------------------------------------------------------------------------

def show_reach():
    """Color Mix in Calibration's terms: both matrices in the picture's light, on Camera Natural."""
    n = numbers()
    scene = np.array(n['scene']['natural'])
    np.set_printoptions(precision=2, suppress=True)
    print(f'slider at 100 = Color Mix steps of {MIX_UNIT} / 256 (hue R, sat R, hue G, sat G, hue B, sat B), and what is left over')
    unit = [(mix_matrix(v) - np.eye(3)).ravel() for v in np.eye(6)]     # Color Mix's six values, each one step
    for s in SLIDERS:
        for v in (100, -100):
            want = np.linalg.inv(scene) @ matrix({s: v}, n['hue'], n['sat']) @ scene - np.eye(3)
            k = np.linalg.lstsq(np.array(unit).T, want.ravel(), rcond=None)[0]
            left = np.linalg.norm(want.ravel() - k @ np.array(unit)) / np.linalg.norm(want)
            print(f'  {s:16}{v:+5}: {k}  left over {left:.0%}{"  past " + str(MIX_MAX) if abs(k).max() > MIX_MAX else ""}')


if __name__ == '__main__':
    if sys.argv[1:2] == ['collect'] and len(sys.argv) == 3:
        collect(Path(sys.argv[2]))
    elif sys.argv[1:] == ['fit']:
        show_fit()
    elif sys.argv[1:] == ['reach']:
        show_reach()
    else:
        sys.exit(__doc__)
