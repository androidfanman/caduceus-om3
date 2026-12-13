#!/usr/bin/env python3
"""The Halation and Film Grain pages (feature/menu-order): one row each in Picture Mode, both values at once.

The page is the guide picture (680 x 120 at y 464, mkhbar.PW / PH) on the colour wheel screen, as the Split toning
row's bar, with the camera's wheel and its dial labels hidden. Top to bottom: the title and a grey note (neither
effect shows in live view), then two bars: Strength (the rear dial) and Radius or Size (the front dial). Each bar: the
dial's sign, its name and value, and a slider drawn in the camera's slider style (our own drawing): - and + at the
ends, a grey line with a dot at each step, a white dot above the value as built, a lime knob on the value. Lower values
always on the left.

Values: Halation Strength 0..5, Radius 1 Tight, 2 Medium, 3 Wide; Film Grain Strength 0..5, Size 1 Fine, 2 Medium,
3 Coarse.

Each row of the picture is made of parts (rowpages.s pg_join does what stream() does): a title row (680 px) per page,
or a bar row: its label part (PG_LW: margin, sign, name and value), its scale part (PG_SW) and a clear part to the
picture's width. The scale is cut into one part per step (SW / n wide), each with and without the knob. The parts are
stored once each in a pool of 9-bit tokens (as card/mkbars.py) with their own colour map; the knob's lime is palette
62's spare entry 108 (mkhbar.SLOT0), written at each draw (pg_pal).

usage: mkrowpage.py OUT.inc [--preview PNG]"""
import argparse
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from mkguides import raster, BOLD
from mkhbar import SLOT0, SHOW, PW, PH, GHDR, row_tokens, pack

TH, BH = 44, 38                       # the title band's rows (clear), each bar's rows (TH + 2 BH = PH)
LW, SW = 262, 408                     # a bar row's label (name, value, filler) and its scale (cells); the rest is clear
NW, DW = 222, 24                      # the label's name part (margin, sign, name) and value part (one digit)
TITLE_CAP, NOTE_CAP, NAME_CAP = 32, 21, 26   # letter heights (camera test 1: 21 / 13 / 16 were too small; test 2 (owner,
                                             # 2026-12-13): 17 / 21 still small to read; the title
                                             # 32: with its ascenders 34 rows, as the camera's "Sharpness" (om-emu))
TITLE_BASE, NAME_BASE = 35, 31      # the title 7 rows clear of the bars' ground ("some space between them")
PADW = PW - LW - SW
X0 = 24                               # the label part's margin (the block centred under the screen's middle)
SIGN = (X0, X0 + 34)                      # the dial sign's columns
NAME_X = X0 + 44
SECOND = ('Radius', 'Size')           # page 0 Halation, 1 Film Grain
TITLES = ('Halation', 'Film Grain')
NOTE = 'not shown in live view'
GROUND = 52                           # palette 62: 0x99282828, the camera's slider bar ground (om-emu: luma 29
                                      # over black, as the Contrast bar's)
GREY_TXT = 11                         # palette 62: 0xffaaaaaa
LINE_Y = 19                           # the slider's line (2 rows from here up), dots and knob centred on it
END = 40                              # the first and last step's column in the scale (the - and + outside them)
KNOB, STEP_R, DEF_R = 10, 2.5, 3      # radii: the knob, a step's dot, the dot above the value as built
DEF_Y = LINE_Y - 15                   # the value-as-built dot's centre row
DEFAULT = {6: 0, 3: 1}                # the value as built, by steps: Strength 0, Radius / Size Medium
LIME = 0xffd4ec00                     # the knob (the camera's slider knob colour, matched by eye)
LINE = 11                             # palette 62: 0xffaaaaaa
NPAL = 1
assert TH + 2 * BH == PH and PADW > 0 and LINE_Y + KNOB + 2 <= BH and DEF_Y - DEF_R >= 0


def edge(fillm, soft=None):
    """a white fill in a 2-px dark outline, its soft edge pixels light grey: mkguides.edge without the outer rings,
    so the bigger letters fit HB_BUF (camera test 1)"""
    e = ndimage.distance_transform_edt(~fillm)
    out = np.zeros(fillm.shape, dtype=np.uint8)
    out[(e > 0) & (e <= 2.0)] = 7
    if soft is not None: out[(e > 0) & (e <= 1.0) & soft] = 11
    out[fillm] = 10
    return out


def pal(p):
    """page p's colours (ARGB) of entries 108..: the knob's lime, the same on both pages"""
    return [LIME]


def text(word, cap, bold=False):
    paths = BOLD if bold else None
    kw = {'paths': paths} if bold else {}
    for fs in range(8, 60):
        r = np.nonzero((raster('H', fs, 1.0, **kw) > 128).any(axis=1))[0]
        if r.max() - r.min() + 1 >= cap: break
    a = raster(word, fs, 1.0, **kw)
    base = np.nonzero((raster('H', fs, 1.0, **kw) > 128).any(axis=1))[0].max()
    return a, base


def put_text(out, word, cap, x, base_row, bold=False, grey=False, outline=True):
    """word with its baseline on base_row from column x, the camera's outline style -> its width. outline=False: the
    white fill and its soft edge only (the names and values on the bars' dark ground: the outline's runs would not let
    the bigger letters fit HB_BUF; camera test 2)"""
    a, base = text(word, cap, bold)
    m = np.zeros(out.shape, dtype=bool); s = np.zeros(out.shape, dtype=bool)
    y0 = base_row - base
    h, w = a.shape
    ys, xs = slice(max(0, y0), min(out.shape[0], y0 + h)), slice(x, x + w)
    sub = a[ys.start - y0:ys.stop - y0]
    m[ys, xs] = sub > 128; s[ys, xs] = (sub > 40) & (sub <= 128)
    if outline:
        e = edge(m, s & ~m)
    else:
        e = np.zeros(out.shape, dtype=np.uint8); e[s & ~m] = 11; e[m] = 10
    if grey:
        e[e == 10] = GREY_TXT
    out[e != 0] = e[e != 0]
    return w


def sign(out, front):
    """the dial's sign: a toothed arc band, its teeth up (front dial) or down (rear dial)"""
    S = 4
    w, h = SIGN[1] - SIGN[0], 20
    im = Image.new('L', (w * S, h * S), 0); d = ImageDraw.Draw(im)
    cx, ro, ri = w * S / 2, 11 * S, 6 * S
    cy = (h - 3) * S if front else 3 * S
    a0, a1 = (195, 345) if front else (15, 165)
    d.pieslice((cx - ro, cy - ro, cx + ro, cy + ro), a0, a1, fill=255)
    for t in range(5):
        ang = np.radians(a0 + (a1 - a0) * (t + 0.5) / 5)
        tx, ty = cx + (ro + 1.5 * S) * np.cos(ang), cy + (ro + 1.5 * S) * np.sin(ang)
        d.ellipse((tx - 2.5 * S, ty - 2.5 * S, tx + 2.5 * S, ty + 2.5 * S), fill=255)
    d.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), fill=0)
    m = np.array(im.resize((w, h), Image.LANCZOS)) > 100
    y0 = (BH - h) // 2
    reg = np.zeros(out.shape, dtype=bool); reg[y0:y0 + h, SIGN[0]:SIGN[1]] = m
    e = edge(reg)
    put = e != 0
    out[put] = e[put]


def name_part(name, front):
    """NW x BH: the dial's sign and the name"""
    out = np.full((BH, NW), GROUND, dtype=np.uint8)
    sign(out, front)
    w = put_text(out, name, NAME_CAP, NAME_X, NAME_BASE, outline=False)
    assert NAME_X + w + 6 <= NW, name
    return out


def digit_part(v):
    """DW x BH: the value, one digit"""
    out = np.full((BH, DW), GROUND, dtype=np.uint8)
    a, _ = text(str(v), NAME_CAP)
    put_text(out, str(v), NAME_CAP, (DW - a.shape[1]) // 2, NAME_BASE, outline=False)
    return out


def disc(shape, cx, cy, r):
    """a disc's pixels (centre and radius in pixels, 4 x supersampled)"""
    S = 4
    im = Image.new('L', (shape[1] * S, shape[0] * S), 0)
    ImageDraw.Draw(im).ellipse(((cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S), fill=255)
    return np.array(im.resize((shape[1], shape[0]), Image.LANCZOS)) > 127


def scale(n, knob):
    """the whole n-step slider (SW x BH), the knob on step knob (None: no knob)"""
    out = np.full((BH, SW), GROUND, dtype=np.uint8)
    xs = [END + (SW - 2 * END) * i / (n - 1) for i in range(n)]
    out[LINE_Y - 1:LINE_Y + 1, round(xs[0]):round(xs[-1]) + 1] = LINE
    for x in xs:
        out[disc(out.shape, x, LINE_Y - 0.5, STEP_R)] = LINE
    sym = np.zeros(out.shape, dtype=bool)
    sym[LINE_Y - 1:LINE_Y + 1, 4:18] = True                   # -
    sym[LINE_Y - 1:LINE_Y + 1, SW - 18:SW - 4] = True         # +
    sym[LINE_Y - 7:LINE_Y + 7, SW - 12:SW - 10] = True
    d = disc(out.shape, xs[DEFAULT[n]], DEF_Y, DEF_R)
    e = edge(sym | d)
    out[e != 0] = e[e != 0]
    if knob is not None:
        out[disc(out.shape, xs[knob], LINE_Y - 0.5, KNOB + 1.5)] = 7
        out[disc(out.shape, xs[knob], LINE_Y - 0.5, KNOB)] = SLOT0
    return out


def cell_part(n, k, caret):
    """step k's part of an n-step slider (SW / n wide), with the knob on it or not"""
    cw = SW // n
    return scale(n, k if caret else None)[:, k * cw:(k + 1) * cw]


def title_part(p):
    out = np.zeros((TH, PW), dtype=np.uint8)                   # clear: the title and note over the live view, as the camera's
    w = put_text(out, TITLES[p], TITLE_CAP, X0, TITLE_BASE)     # regular weight, as the camera's titles; left-aligned
    put_text(out, NOTE, NOTE_CAP, X0 + w + 18, TITLE_BASE, grey=True)
    return out


NAMES = ('Strength',) + SECOND        # name parts: 0 Strength (rear dial), 1 Radius, 2 Size (front dial)


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def rows(p, s, b, P=None):
    """page p (0 Halation, 1 Film Grain), strength s (0..5), second value b (1..3) -> the picture's rows as parts"""
    P = P or pieces()
    s, b = clamp(s, 0, 5), clamp(b, 1, 3)
    out = [[P['title'][p][y]] for y in range(TH)]
    for nm, v, n, i in ((0, s, 6, s), (1 + p, b, 3, b - 1)):
        parts = [P['name'][nm], P['digit'][v], P['fill']] + [P['cell'][n][k][int(k == i)] for k in range(n)]
        out += [[q[y] for q in parts] + [np.full(PADW, GROUND, dtype=np.uint8)] for y in range(BH)]
    return out


def pieces():
    return dict(title=[title_part(p) for p in (0, 1)], name=[name_part(n, k > 0) for k, n in enumerate(NAMES)],
                digit=[digit_part(v) for v in range(6)], fill=np.full((BH, LW - NW - DW), GROUND, dtype=np.uint8),
                cell={n: [[cell_part(n, k, c) for c in (0, 1)] for k in range(n)] for n in (6, 3)})


def render(p, s, b, P=None):
    a = np.array([np.concatenate(r) for r in rows(p, s, b, P)], dtype=np.uint8)
    assert a.shape == (PH, PW)
    return a


def stream(p, s, b, P=None):
    toks = []
    for r in rows(p, s, b, P):
        for part in r: toks += row_tokens(part)
    return pack(toks)


def inc(P=None):
    """rowpage.inc for rowpages.s (.ext11): pg_pool / pg_cmap (9-bit tokens, as mkbars), pg_t (2 x TH title rows),
    then per bar row y (BH): pg_nm (3 name parts x BH), pg_dg (6 digit parts x BH), pg_fl (the filler, BH), pg_c6 (6 cells
    x 2 (caret) x BH), pg_c3 (3 cells x 2 x BH); pg_pal (entries 108..116, Halation's then Film Grain's), PG_WORST
    (the longest stream)."""
    P = P or pieces()
    toks, at = [], {}

    def tid(row):
        t = tuple(row_tokens(row))
        if t not in at:
            at[t] = len(toks); toks.extend(t)
        return at[t]
    pad = tid(np.full(PADW, GROUND, dtype=np.uint8))
    t = [tid(P['title'][p][y]) for p in (0, 1) for y in range(TH)]
    nm = [tid(P['name'][k][y]) for k in range(3) for y in range(BH)]
    dg = [tid(P['digit'][v][y]) for v in range(6) for y in range(BH)]
    fl = [tid(P['fill'][y]) for y in range(BH)]
    c6 = [tid(P['cell'][6][k][c][y]) for k in range(6) for c in (0, 1) for y in range(BH)]
    c3 = [tid(P['cell'][3][k][c][y]) for k in range(3) for c in (0, 1) for y in range(BH)]
    cols = sorted({x >> 4 for x in toks})
    assert len(cols) <= 32 and len(toks) < 65536
    code = {c: i for i, c in enumerate(cols)}
    bits = nb = 0; pool = bytearray()
    for x in toks:
        bits |= (code[x >> 4] << 4 | (x & 15)) << nb; nb += 9
        while nb >= 8:
            pool.append(bits & 255); bits >>= 8; nb -= 8
    if nb: pool.append(bits & 255)
    pool += b'\0\0'
    worst = max(len(stream(p, a, b, P)) for p in (0, 1) for a in range(6) for b in (1, 2, 3))
    hw = lambda xs: ''.join(' .short ' + ','.join(str(x) for x in xs[i:i + 16]) + '\n' for i in range(0, len(xs), 16))
    bw = lambda xs: ''.join(' .byte ' + ','.join(str(x) for x in xs[i:i + 32]) + '\n' for i in range(0, len(xs), 32))
    return (f'.set PG_WORST, {worst}\n.set PG_TH, {TH}\n.set PG_BH, {BH}\n.set PG_LW, {LW}\n.set PG_SW, {SW}\n'
            f'.set PG_PADW, {PADW}\n.set PG_PADT, {pad}\n.set PG_NPAL, {NPAL}\n.set PG_NW, {NW}\n.set PG_DW, {DW}\n'
            f'.set PG_FW, {LW - NW - DW}\n.set PG_C6W, {SW // 6}\n.set PG_C3W, {SW // 3}\n'
            '.balign 4\npg_pal:\n' + ''.join(f' .long {x:#010x}\n' for x in pal(0) + pal(1)) +
            '.balign 2\npg_t:\n' + hw(t) + 'pg_nm:\n' + hw(nm) + 'pg_dg:\n' + hw(dg) + 'pg_fl:\n' + hw(fl) +
            'pg_c6:\n' + hw(c6) + 'pg_c3:\n' + hw(c3) +
            'pg_cmap:\n' + bw(cols) + 'pg_pool:\n' + bw(list(pool)) + '.balign 4\n')


def preview(states, path, scale=2, ground=(30, 30, 30)):
    P = pieces()
    sheet = Image.new('RGB', (PW * scale, (PH + 6) * scale * len(states)), (60, 60, 60))
    for k, st in enumerate(states):
        b = render(*st, P=P)
        show = {**SHOW, GROUND: ground, 0: ground, 9: tuple(round(x * 0.47) for x in ground),
                **{SLOT0 + i: ((c >> 16) & 255, (c >> 8) & 255, c & 255) for i, c in enumerate(pal(st[0]))}}
        rgb = Image.new('RGB', (PW, PH)); rgb.putdata([show.get(int(v), (255, 0, 255)) for v in b.flatten()])
        sheet.paste(rgb.resize((PW * scale, PH * scale), Image.NEAREST), (0, k * (PH + 6) * scale))
    sheet.save(path)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('out'); ap.add_argument('--preview')
    a = ap.parse_args()
    s = inc()
    open(a.out, 'w').write(s)
    if a.preview:
        preview([(0, 3, 2), (1, 0, 1), (1, 5, 3)], a.preview)
