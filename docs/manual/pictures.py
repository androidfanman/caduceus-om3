"""Makes the manual's pictures in docs/manual/pictures/ from the repo's emulator screens and sample photos.

- Screens: an emulator screen (pages/showcase/img/screens/) with a sample photo laid behind it, because the emulator
  has no lens. Everything the firmware drew is left as it is; only the empty live-view background is filled.
- Halation: research/halation/hr_model.py, the exact model of the firmware's pass, run on a sample photo at the
  camera's full size (5184 pixels wide).
- Film Grain: the recipe in research/showcase/illus40.py. The camera's own blend is not modelled, so the captions call
  these illustrations.

usage: python3 docs/manual/pictures.py   (needs numpy, scipy, Pillow)"""
import importlib.util
import pathlib
import numpy as np
from PIL import Image
from scipy.ndimage import uniform_filter

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = HERE / 'pictures'
SCREENS = ROOT / 'pages/showcase/img/screens'
SAMPLES = ROOT / 'webapp/public/samples'
BACK = 11                       # the emulator's empty live view (grey 11)
SEE = 0.30                      # how much of the photo shows through the left column and the bottom band


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, ROOT / path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def photo(name, w, h, cx=.5, cy=.5):
    """The sample cut to w : h around (cx, cy) and scaled to w x h."""
    im = Image.open(SAMPLES / f'{name}.jpg').convert('RGB')
    s = min(im.width / w, im.height / h)
    cw, ch = w * s, h * s
    x, y = (im.width - cw) * cx, (im.height - ch) * cy
    return im.resize((w, h), Image.LANCZOS, box=(x, y, x + cw, y + ch))


def screen(src, out, sample, **kw):
    a = np.asarray(Image.open(SCREENS / f'{src}.png').convert('RGB')).astype(float)
    p = np.asarray(photo(sample, a.shape[1], a.shape[0], **kw)).astype(float)
    empty = (a == BACK).all(axis=2)
    grey = (a.max(axis=2) - a.min(axis=2) <= 2) & (a.max(axis=2) > 13) & (a.max(axis=2) <= 32)
    a[empty] = p[empty]
    a[grey] = a[grey] * .6 + p[grey] * SEE
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(OUT / f'{out}.png', optimize=True)


def halation():
    hr = load('hr_model', 'research/halation/hr_model.py')
    im = Image.open(SAMPLES / 'bluehour.jpg').convert('RGB')
    w, h = 5184, round(im.height * 5184 / im.width) // 4 * 4
    y, cb, cr = (np.asarray(c) for c in im.resize((w, h), Image.LANCZOS).convert('YCbCr').split())
    base = np.empty((h, w // 2, 4), np.uint8)
    base[..., 0], base[..., 2] = y[:, ::2], y[:, 1::2]
    base[..., 1], base[..., 3] = cb[:, ::2], cr[:, ::2]
    box = (3690, 1260, 4350, 1700)
    for name, level, radius in (('halation-0', 0, 0), ('halation-5', 5, 2),
                                ('radius-1', 5, 1), ('radius-3', 5, 3)):
        b = base.copy()
        if level:
            flat = b.reshape(-1)
            assert hr.halate(flat, w, h, 2 * w, level, radius) == 'done', name
            b = flat.reshape(base.shape)
        yy = np.empty((h, w), np.uint8)
        yy[:, ::2], yy[:, 1::2] = b[..., 0], b[..., 2]
        o = Image.merge('YCbCr', [Image.fromarray(yy)] + [Image.fromarray(np.repeat(b[..., k], 2, 1)) for k in (1, 3)])
        o.convert('RGB').crop(box).resize((720, 480), Image.LANCZOS).save(OUT / f'{name}.jpg', quality=90)


def grain():
    curve = load('grain_model', 'research/grain/model.py').G
    crop = Image.open(SAMPLES / 'taxi.jpg').convert('RGB').crop((90, 500, 540, 800))
    ycc = np.asarray(crop.convert('YCbCr')).astype(float)
    h, w = ycc.shape[:2]
    rng = np.random.default_rng(40)

    def noise(nh, nw, size):
        u = rng.integers(0, 256, (nh, nw)).astype(float)
        return (uniform_filter(u, size, mode='wrap') - 127.5) * (16 * size / 73.9)

    def grained(size, k):
        ny = noise(h, w, size)
        nc = [np.kron(noise(h // 2, w // 2, (size + 1) // 2), np.ones((2, 2))) for _ in range(2)]
        y = ycc[..., 0]
        g = .45 * k * curve[np.clip(y, 0, 255).astype(int)] / 255 * (1 - np.clip((y - 235) / 20, 0, 1))
        o = ycc.copy()
        o[..., 0] += 1.5 * ny * g
        o[..., 1] += .656 * nc[0] * g
        o[..., 2] += .656 * nc[1] * g
        o = np.clip(o, 0, 255).round().astype(np.uint8)
        return Image.merge('YCbCr', [Image.fromarray(o[..., i]) for i in range(3)]).convert('RGB')

    for name, im in (('grain-0', crop), ('grain-fine', grained(1, 1)), ('grain-medium', grained(2, 1)),
                     ('grain-coarse', grained(3, 1))):
        im.save(OUT / f'{name}.jpg', quality=92)


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    (OUT / 'screen-control-panel.png').write_bytes((SCREENS / 'scp.png').read_bytes())   # a solid background: as drawn
    screen('film-09', 'screen-picture-mode', 'bluehour')
    screen('row-halation', 'screen-halation', 'bluehour')
    screen('row-grain', 'screen-grain', 'taxi', cx=.2)
    halation()
    grain()
    print('ok')
