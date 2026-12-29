"""Makes the manual's pictures in docs/manual/pictures/ from the repo's emulator screens and sample photos.

- Screens: an emulator screen (pages/showcase/img/screens/) with a sample photo laid behind it, because the emulator
  has no lens. Everything the firmware drew is left as it is; only the empty live-view background is filled.
- screens/: more emulator screens, taken for the manual (test builds of v0.42.1 and of the COLOR names).
- Illustrations: the PEAK sign, playback and the crops. The emulator cannot show them with a photo, so they are drawn
  over its screens. The manual labels them as illustrations.
- Halation: research/halation/hr_model.py, the exact model of the firmware's pass, run on a sample photo at the
  camera's full size (5184 pixels wide).
- Film Grain: the recipe in research/showcase/illus40.py. The camera's own blend is not modelled, so the captions call
  these illustrations.

usage: python3 docs/manual/pictures.py   (needs numpy, scipy, Pillow)"""
import importlib.util
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import uniform_filter

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = HERE / 'pictures'
SCREENS = ROOT / 'pages/showcase/img/screens'
SAMPLES = ROOT / 'webapp/public/samples'
FILMS = ROOT / 'pages/showcase/img/films'
DEMOS = ROOT / 'pages/showcase/img/demos'
BACK = 11                       # the emulator's empty live view (grey 11)
SEE = 0.30                      # how much of the photo shows through the left column and the bottom band


SCREEN_LIST = [                 # emulator screen, picture, sample photo (the demos end in -b: with the setting on)
    ('film-01', 'pm-film1', 'taxi-01'), ('row-curve', 'pm-curve', 'curve-b'), 
    ('hsl-hue', 'pm-hue', 'hsl-hue-b'), ('row-split', 'pm-split', 'hsl-highlights-b'),
    ('row-mix', 'pm-mix', 'mix-b'), ('row-swap', 'pm-channels', 'swap-b'), ('v042-filter-red', 'pm-filter', 'bw-b'),
    ('row-wb0', 'pm-wb', 'curve-a'), ('row-wb', 'pm-wbgrid', 'wb-b'), 
    ('row-corrections', 'pm-corr', 'brasserie'),
    ('row-shading-3', 'pm-shading', 'shading-b'), ('row-clarity', 'pm-clarity', 'clarity-b'),
    ('name-hint', 'pm-name', 'curve-a'), ('name-done', 'pm-named', 'curve-a'),
    ('liveview', 'live', 'frames'), ('live-cross', 'pm-cross', 'paris'), ('live-level', 'pm-level', 'ocean'),
    ('live-tilted', 'pm-tilted', 'ocean'), ('kept-star', 'pm-star', 'taxi-01'), ('night-live', 'pm-night', 'bluehour'),
]


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, ROOT / path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def photo(name, w, h, cx=.5, cy=.5):
    """The sample cut to w : h around (cx, cy) and scaled to w x h."""
    im = Image.open(next(d / f'{name}.jpg' for d in (SAMPLES, DEMOS, FILMS) if (d / f'{name}.jpg').exists())).convert('RGB')
    s = min(im.width / w, im.height / h)
    cw, ch = w * s, h * s
    x, y = (im.width - cw) * cx, (im.height - ch) * cy
    return im.resize((w, h), Image.LANCZOS, box=(x, y, x + cw, y + ch))


def screen(src, out, sample, **kw):
    f = HERE / 'screens' / f'{src}.png'
    a = np.asarray(Image.open(f if f.exists() else SCREENS / f'{src}.png').convert('RGB')).astype(float)
    p = np.asarray(photo(sample, a.shape[1], a.shape[0], **kw)).astype(float)
    if src.startswith('night'):                               # Night Mode: the live picture keeps its colors, darker
        p *= .5
    empty = (a == BACK).all(axis=2)
    grey = (a.max(axis=2) - a.min(axis=2) <= 2) & (a.max(axis=2) > 13) & (a.max(axis=2) <= 32)
    a[empty] = p[empty]
    a[grey] = a[grey] * .6 + p[grey] * SEE
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(OUT / f'{out}.jpg', quality=92, subsampling=0)


ROW_ICONS = {                                                # a screen, and the rows' cells on it from the top (- = not used)
    'name-hint': 'mode curve wheel split mix', 'row-contrast': 'channels wbcomp', 'v042-filter-red': '- filter',
    'row-wb0': '- - contrast sharp corr', 'row-border': 'shading clarity halation grain', 'row-shading': '- - - - border',
}


def row_icons():
    """Picture Mode's left column, one cell a picture (row-icon-NAME.png), for the list of rows."""
    for src, names in ROW_ICONS.items():
        f = HERE / 'screens' / f'{src}.png'
        im = Image.open(f if f.exists() else SCREENS / f'{src}.png').convert('RGB')
        for k, name in enumerate(names.split()):
            if name != '-':
                im.crop((0, 78 + 74 * k, 110, 152 + 74 * k)).save(OUT / f'row-icon-{name}.png')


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


def font(size, bold=False):
    return ImageFont.truetype(str(HERE / 'fonts' / ('selawksb.ttf' if bold else 'selawk.ttf')), size)


def illustrations():
    # PEAK in the shooting screen's top row, in the place of the remaining movie time (firmware/src/peakhooks.s)
    im = Image.open(OUT / 'live.jpg').convert('RGB')
    box = (318, 0, 420, 44)                                   # [10:45]
    im.paste(photo('frames', 900, 600).crop(box), box)
    d = ImageDraw.Draw(im)
    d.text((369, 22), 'PEAK', font=font(29, True), fill='white', anchor='mm', stroke_width=2, stroke_fill='black')
    im.save(OUT / 'mock-peak.jpg', quality=92, subsampling=0)
    # Playback: the photo, its histograms and the film's name laid over the emulator's empty playback screen
    im = Image.open(HERE / 'screens/playback.png').convert('RGB')
    a = np.asarray(im)
    ys, xs = np.nonzero((a[..., 2] > 200) & (a[..., 0] < 90) & (a[..., 1] < 90))
    xs, ys = xs[ys < 420], ys[ys < 420]
    xs = xs[xs < 520]
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    p = Image.open(FILMS / 'taxi-01.jpg').convert('RGB')
    w = round(p.height * (x1 - x0) / (y1 - y0))
    im.paste(p.crop(((p.width - w) // 2, 0, (p.width + w) // 2, p.height)).resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0))
    d = ImageDraw.Draw(im)
    for k in range(4):                                         # the emulator's first bar, cleared before the histogram goes in
        d.rectangle((555, 52 + 86 * k, 566, 129 + 86 * k), fill=(30, 30, 30))
    chans = [np.asarray(p.convert('L'))] + [np.asarray(p)[..., k] for k in range(3)]
    for k, (ch, col) in enumerate(zip(chans, ('#e8e8e8', '#ff7a1a', '#19e619', '#4db2ff'))):
        bot = 129 + 86 * k                                 # the emulator's empty histogram boxes: x 555..875, 86 rows apart
        hist = np.histogram(ch, 128, (0, 256))[0].astype(float) ** .5
        for i, v in enumerate(hist / hist.max()):
            x = 556 + round(i * 316 / 128)
            d.line((x, bot, x, bot - round(v * 70)), fill=col, width=3)
    d.rectangle((120, 460, 232, 498), fill=(11, 11, 11))
    d.text((176, 479), 'FILM 1', font=font(28), fill='white', anchor='mm')
    im.save(OUT / 'mock-playback.jpg', quality=92, subsampling=0)
    # The crops: the whole 4:3 frame, dimmed outside the part that the JPEG keeps
    full = Image.open(DEMOS / 'crop-full.jpg').convert('RGB')
    for name, w, h in (('crop-54', 4864, 3888), ('crop-219', 5184, 2224), ('crop-xpan', 5184, 1920)):
        cw, ch = round(full.width * w / 5184), round(full.height * h / 3888)
        x, y = (full.width - cw) // 2, (full.height - ch) // 2
        o = Image.blend(full, Image.new('RGB', full.size, 'white'), .68)
        o.paste(full.crop((x, y, x + cw, y + ch)), (x, y))
        ImageDraw.Draw(o).rectangle((x, y, x + cw - 1, y + ch - 1), outline=(0, 128, 156), width=5)
        o.resize((720, 540), Image.LANCZOS).save(OUT / f'{name}.jpg', quality=90)
    # Border: the band covers the photo's outer edge, 4.5 % of the short side at 3 (firmware/src/borders.s)
    p = Image.open(DEMOS / 'curve-a.jpg').convert('RGB').resize((720, 540), Image.LANCZOS)
    for name, col in (('border-white', 'white'), ('border-black', 'black')):
        o = p.copy()
        ImageDraw.Draw(o).rectangle((0, 0, 719, 539), outline=col, width=round(540 * .045))
        if col == 'white':                                    # a hairline, so that white shows on the white page
            ImageDraw.Draw(o).rectangle((0, 0, 719, 539), outline='#b5b5b5', width=2)
        o.save(OUT / f'{name}.jpg', quality=90)


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    (OUT / 'screen-control-panel.png').write_bytes((SCREENS / 'scp.png').read_bytes())   # a solid background: as drawn
    screen('film-09', 'screen-picture-mode', 'bluehour')
    screen('row-halation', 'screen-halation', 'bluehour')
    screen('row-grain', 'screen-grain', 'taxi', cx=.2)
    for src, out, sample in SCREEN_LIST:
        screen(src, out, sample)
    row_icons()
    illustrations()
    halation()
    grain()
    print('ok')
