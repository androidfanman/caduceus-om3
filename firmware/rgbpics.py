#!/usr/bin/env python3
"""Pictures for the RGB curves page (feature/rgb-curves), drawn from scratch (DejaVu Sans Condensed, a free font) in
the camera's OSD text style; no camera graphics are copied.

The page is the camera's Highlight & Shadow page in a mode of ours; its header labels, guide and our row's left cell
are on layers whose palettes have true colours (7 dark edge, 10 white, 11 / 12 soft, 122 red, 40 green, 53 blue: an
om-emu stripe test of the left column showed 105 and 125 not blue, as the owner saw on the camera in test 1);
the curves themselves are drawn by the firmware at run time (cv_draw) on the curve layer.
- 38 x 30 header label (the size of the camera's "Sh" / "Hi"): "Pt".
- a 2 x 2 clear picture (the camera's curve halves while our page shows).
- colour menu test 7 (spec section 4): white "Sat", "Hue", "Level" header labels, the colour's name ("Red", "Green",
  "Blue") for the header's middle; the "Mix" row cell; clear pictures for the header's middle and RGB's right sign.
  menu-order: the pages' titled guides, the curve pages' graph, mixtables(): the Mix page's direction
  tables (editor's colourmix.inc); mixwheel(): its wheel's tables (hvbars.s mw_gen).
usage: rgbpics.py [--preview PNG]     (build.py imports streams())"""
import argparse, math, os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mkicons
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'card'))
import mkguides
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'research', 'sl-steps'))
import color_mix
import color_space

RED, GREEN, BLUE, WHITE, EDGE = 122, 40, 53, 10, 7   # test 2: blue 53 (105 / 125 do not show blue: camera, om-emu)


def letters(parts, w, h, cap, base, gap=1, maxw=None, sx=1.0):
    """parts = [(text, fill index)] side by side, centred: fill where coverage >= 0.45, a dark edge round the ink"""
    covs = [(mkicons.word(t, cap, maxw or w, sx)[0], mkicons.word(t, cap, maxw or w, sx)[1], f) for t, f in parts]
    total = sum(c.shape[1] for c, _, _ in covs) + gap * (len(covs) - 1)
    x = (w - total) // 2
    px = np.zeros((h, w), dtype=np.uint8)
    ink = np.zeros((h, w), dtype=bool)
    for c, b, f in covs:
        y0 = int(round(base - b))
        for yy in range(c.shape[0]):
            for xx in range(c.shape[1]):
                Y, X = y0 + yy, x + xx
                if 0 <= Y < h and 0 <= X < w and c[yy, xx] >= 0.45:
                    px[Y, X] = f; ink[Y, X] = True
        x += c.shape[1] + gap
    from scipy import ndimage
    e = ndimage.distance_transform_edt(~ink)
    px[(e > 0) & (e <= 2.0)] = EDGE
    return px


def label(parts):
    return letters(parts, 38, 30, 23, 26)


def info_key():
    """five-point curve test 8 (owner, camera c7: "the text on all the Info icons looks different"): the [INFO] key
    measured on the camera's own "Mid [INFO]" guide in om-emu (not copied: drawn here from the measures). White key
    60 x 36 (mkguides' was 62 x 36) in a 2 px dark line; "INFO" in the regular face (mkguides' is bold), 26 px tall,
    the letters 3 / 15 / 12 / 15 px wide with 2 / 2 / 3 px between. -> (50 x 64 palette array, its width)"""
    from scipy import ndimage
    H, KW = 50, 64
    S = 4
    im = Image.new('L', (KW * S, 40 * S), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(im).rounded_rectangle((0, 0, KW * S - 1, 40 * S - 1), radius=3 * S, fill=255)
    full = np.zeros((H, KW + 2), dtype=bool); full[5:45, 1:KW + 1] = np.array(im.resize((KW, 40), Image.LANCZOS)) > 128
    img = np.zeros((H, KW + 2), dtype=np.uint8)
    e = ndimage.distance_transform_edt(~full)
    img[(e > 0) & (e <= 1.0)] = 9
    inner = ndimage.binary_erosion(full, iterations=2)
    img[full] = 7; img[inner] = 10
    for fs in range(14, 50):
        r = np.nonzero((mkguides.raster('H', fs, 1.0) > 128).any(axis=1))[0]
        if r.max() - r.min() + 1 >= 26: break
    x = 1 + 2 + 4                                 # the key's line, then 4 px of white
    for ch, w, gap in (('I', 3, 2), ('N', 15, 2), ('F', 12, 3), ('O', 15, 0)):
        a = mkguides.raster(ch, fs, 1.0)
        cols = np.nonzero((a > 128).any(axis=0))[0]; a = a[:, cols.min():cols.max() + 1]
        rows = np.nonzero((mkguides.raster('H', fs, 1.0) > 128).any(axis=1))[0]
        a = a[rows.min() - 1:rows.max() + 2]      # the O's overshoot, a row each way
        a = np.array(Image.fromarray(a.astype(np.uint8)).resize((w, a.shape[0]), Image.LANCZOS)).astype(int)
        y0 = 25 - a.shape[0] // 2
        reg = img[y0:y0 + a.shape[0], x:x + w]
        reg[a > 110] = 7
        reg[(a > 40) & (a <= 110) & (reg == 10)] = 11
        x += w + gap
    return img


def guide5(word):
    """the H&S row's own guides ("Sh/Hi [INFO]", "B/W [INFO]") drawn to the camera's "Mid [INFO]": the word a little
    heavier than mkguides' (the camera's stems are 4 px), then info_key 5 px after it"""
    a, fs, sq = mkguides.fit(word)
    a0 = mkguides.raster(word[0], fs, sq); base = np.nonzero((a0 > 128).any(axis=1))[0].max()
    a = np.maximum(a, np.pad(a, ((0, 0), (1, 0)))[:, :-1])   # every stem 1 px wider (3 -> 4, the camera's)
    fill = a > 128; soft = (a > 40) & ~fill
    h, w = fill.shape
    key = info_key()
    lay = np.zeros((50, 2 + w + 3 + key.shape[1]), dtype=np.uint8)
    shift = 40 - base
    for y in range(h):
        yy = y + shift
        if 0 <= yy < 50:
            lay[yy, 2:2 + w][fill[y]] = 10
            lay[yy, 2:2 + w][soft[y]] = 11
    g = mkguides.edge(lay == 10, lay == 11)
    g[:, 2 + w + 3:] = key
    assert g.shape[1] <= 160, g.shape
    return g


def _shape(ch, w, h, dx=0.0, dy=0.0, S=16):
    """glyph ch as a w x h coverage array (0..1), its strokes dx / dy px heavier than the font's"""
    from PIL import ImageDraw
    from scipy import ndimage
    im = Image.new('L', (60 * S, 60 * S), 0)
    ImageDraw.Draw(im).text((5 * S, 2 * S), ch, font=mkguides.font(mkguides.FONTS, 24 * S), fill=255)
    a = np.array(im) > 128
    ys, xs = np.nonzero(a)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    px, py = round(dx * S), round(dy * S)
    a = np.array(Image.fromarray((a * 255).astype(np.uint8)).resize((w * S - px, h * S - py), Image.LANCZOS)) > 128
    a = np.pad(a, ((py // 2, py - py // 2), (px // 2, px - px // 2)))
    a = ndimage.binary_dilation(a, structure=np.ones((py + 1, px + 1)))
    return a.reshape(h, S, w, S).mean(axis=(1, 3))


# The COLOR row's "Name [INFO]" stands beside the camera's "Reset [OK Hold]" (owner: "these should match"). Drawn here to
# sizes measured on Reset and on the camera's INFO key, not copied: capitals 32 rows, small letters 23, both on row 40;
# strokes 3 px and a soft one; 4 px from word to key. (letter, width, height, gap after, dx, dy)
NAME_WORD = (('N', 18, 32, 4, 0.4, 0.0), ('a', 13, 23, 4, 0.7, 0.3), ('m', 22, 23, 3, 0.6, 0.2), ('e', 14, 23, 0, 0.7, 0.3))
# The key: white 60 x 36 from row 7, its corners cut; the letters' (x, width, dx, dy) in it, rows 12..37.
NAME_KEY = (('I', 4, 3, 0.0, 0.0), ('N', 9, 15, 0.6, 0.0), ('F', 26, 12, 0.0, 0.0), ('O', 39, 17, 0.6, 0.4))


def name_hint():
    """-> the 50-row palette array of "Name [INFO]": white with a 1 px dark line and a faint one round it"""
    from scipy import ndimage
    cov = np.zeros((50, 3 + sum(w + g for _, w, _, g, _, _ in NAME_WORD) + 4 + 60 + 3))
    x = 3
    for ch, w, h, gap, dx, dy in NAME_WORD:
        cov[41 - h:41, x:x + w] = _shape(ch, w, h, dx, dy)
        x += w + gap
    x += 4                                        # the key's first white column
    img = np.zeros(cov.shape, dtype=np.uint8)
    img[cov > 0.2] = 11
    img[cov > 0.55] = WHITE
    img[7:43, x:x + 60] = WHITE
    e = ndimage.distance_transform_edt(img == 0)
    img[(e > 0) & (e < 1.5)] = EDGE
    img[(e >= 1.5) & (e < 2.5)] = 9
    for yy in (7, 42):
        img[yy, [x, x + 59]] = 12
    for ch, lx, w, dx, dy in NAME_KEY:
        c = _shape(ch, w, 26, dx, dy)
        reg = img[12:38, x + lx:x + lx + w]
        reg[c > 0.2] = 11
        reg[c > 0.4] = 12
        reg[c > 0.6] = EDGE
    return img


TITLE_H, GUIDE_H = 70, 50      # menu-order: the curve pages' guide with "Curves" over it (rgbcurves.inc CV_GD*)
TITLE_BASE = 35                # the title's baseline in its TITLE_H rows (screen y 493)


def titled(word, g):
    """menu-order: guide g (50 rows) under a title in the camera's title style (card/mkrowpage.py: regular weight, 34
    rows with its ascenders, its baseline 35 rows below the top, screen y 493 as the camera's "Sharpness"), both
    centred: the guide's object is grown TITLE_H rows up on the curve pages, its frame (another object) left as is"""
    import mkrowpage
    t = np.zeros((TITLE_H, 300), dtype=np.uint8)
    if mkrowpage.CAMERA_TITLE:        # #159: the title drawn by the camera (rowtitle.s), its rows left clear
        t = np.zeros((TITLE_H, 2), dtype=np.uint8)
    else:
        mkrowpage.put_text(t, word, mkrowpage.TITLE_CAP, 10, TITLE_BASE)
        cols = np.nonzero(t.any(axis=0))[0]
        t = t[:, cols.min():cols.max() + 1]
    w = max(g.shape[1], t.shape[1])
    w += (w - g.shape[1]) % 2                     # the guide keeps its place: both margins equal
    out = np.zeros((TITLE_H + GUIDE_H, w), dtype=np.uint8)
    x = (w - t.shape[1]) // 2
    out[:TITLE_H, x:x + t.shape[1]] = t
    x = (w - g.shape[1]) // 2
    out[TITLE_H:, x:x + g.shape[1]] = g
    return out




def _disc(px, cx, cy, r, c):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if 0 <= y < px.shape[0] and 0 <= x < px.shape[1] and (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                px[y, x] = c


def _line(px, pts, c, wd):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 3) + 1
        for i in range(n + 1):
            _disc(px, x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, wd / 2, c)


def small_label(t, fill, cap=17, maxw=30):
    """colour mix test 2 (owner: "the words sat and hue get cut off"): the camera shows a header label in a 38 px box
    (a wider picture is cut there too, om-emu), so "Sat" / "Hue" are drawn smaller to fit it whole: ink inside 2..35"""
    a = letters([(t, fill)], 38, 30, cap, 26, maxw=maxw, sx=0.92)
    cols = np.nonzero(a.any(axis=0))[0]
    assert cols.min() >= 2 and cols.max() <= 35, (t, cols.min(), cols.max())
    return a


# "10" in the header's value, which stock draws one digit at a time: sizes measured on the stock digits beside it, not
# copied. (digit, left edge, width, dx, dy)
TEN_W, TEN = 28, (('1', 4, 7, 0.9, 0.3), ('0', 14, 12, 0.9, 0.3))


def ten():
    """-> "10", 24 rows tall on rows 3..26 of 30 as the stock digits are, white with their dark line and faint one"""
    from scipy import ndimage
    cov = np.zeros((30, TEN_W))
    for ch, x, w, dx, dy in TEN:
        cov[3:27, x:x + w] = _shape(ch, w, 24, dx, dy)
    img = np.zeros(cov.shape, dtype=np.uint8)
    img[cov > 0.3] = 11
    img[cov > 0.55] = WHITE
    e = ndimage.distance_transform_edt(img == 0)
    img[(e > 0) & (e < 1.5)] = EDGE
    img[(e >= 1.5) & (e < 2.3)] = 9
    return img


def name_label(t, fill, cap=24):
    """colour menu (test 7, spec section 4): the colour in its colour in the header's middle slot (the camera's "Mid"
    label place, a 50 px box), ink inside 2..47. The letter is as tall as the values' digits
    beside it (24 rows), on their line.
    Test 11 (owner: "center the r,g,b ... its off center"): the box (the layout record's, the same on the camera) sits
    at x 655..704 and the page's middle (the panel 542..845, the midpoint of the two values too) at 693.5 (om-emu), so
    the letter is centred at the box's column MID_CX, not its middle (it was 14 px left); ink inside the box's 50."""
    a = letters([(t, fill)], round(2 * MID_CX) + 1, 30, cap, 27, maxw=42)[:, :50]   # + 1: its centring floors
    cols = np.nonzero(a.any(axis=0))[0]
    assert cols.min() >= 2 and cols.max() <= 49, (t, cols.min(), cols.max())
    return a


MID_CX = 38.5                 # test 11: the header's middle (x 693.5) less the middle label box's left edge (x 655)


def mixcell():
    """the Color Mix row's cell: its page's wheel, small, in the HSL row's style (mkicons.hsl_pie: the same size, white
    rim and dark edge): a third each in red, green and blue, thin light lines between, black lines joining the three dots.
    Flat colors: the left column's palette holds no hues between them, and its free entries are the row pages'."""
    import math
    thirds = RED, 41, BLUE     # 41: the HSL cell's green
    px = np.zeros((76, 100), dtype=np.uint8)
    cx, cy, R, reach = 50, 38, 24, 14
    turn = lambda a, r: (cx + r * math.cos(math.radians(a)), cy - r * math.sin(math.radians(a)))
    for y in range(76):
        for x in range(100):
            dx, dy = x + 0.5 - cx, cy - y - 0.5
            r, a = math.hypot(dx, dy), math.degrees(math.atan2(dy, dx))
            if r > R + 2:
                continue
            third = min(range(3), key=lambda j: abs((a - MX_ANG[j] + 180) % 360 - 180))
            px[y, x] = EDGE if r > R + 0.5 else WHITE if r > R - 1.5 else thirds[third]
    for a in MX_ANG:
        _line(px, [(cx, cy), turn(a + 180, R - 2)], 99, 1.5)
    _line(px, [turn(a, reach) for a in (*MX_ANG, MX_ANG[0])], EDGE, 2.0)
    for a, c in zip(MX_ANG, thirds):
        for r, fill in ((5.2, EDGE), (4.0, WHITE), (3.0, c)):
            _disc(px, *turn(a, reach), r, fill)
    return px


TINT0 = 32                    # menu-order: the RGB pages' tints, palette entries TINT0 (above the diagonal) and TINT0 + 1,
                              # set for the page's colour at run time (rgbcurves.inc cv_tset); build.py writes red's
TINTS = ((0xff3030, 0x30ffff), (0x30ff30, 0xff30ff), (0x3c78ff, 0xffff30))   # R, G, B: toward the colour, its complement
GRAPH_ARGB = 0x99282828       # the camera graph's grey (curve layer entry GREY), the tints' base and alpha
TALPHA = 0x50                 # each tint the camera's graph grey moved this far (of 255) toward its colour
GRAPH_W, GRAPH_IN = 304, 2    # the camera's graph: 304 x 304 at (542, 148), a 2 px outline round the 300 x 300 inside
GRID, GREY = 20, 19           # its outline and grid lines' entry, its inside's (om-emu: luma 102 and 29)


def tint_argb():
    """the graph's tints (ARGB), above / below the diagonal, for R, G, B (the graph's grey moved TALPHA toward each
    colour, its alpha kept) and the Tone page (the grey itself)"""
    g = GRAPH_ARGB
    return [(g & 0xff000000) | sum(((g >> k & 255) + (((rgb >> k) & 255) - (g >> k & 255)) * TALPHA // 255) << k
                                   for k in (0, 8, 16)) for pair in TINTS for rgb in pair] + [g, g]


def rgb_graph():
    """menu-order: the curve pages' graph, shown in place of the camera's grey one (picture 4145, rgbcurves.inc): the
    camera graph's outline and grid lines every 75 px; inside, above the diagonal entry TINT0, below TINT0 + 1, set for
    the page (cv_tset): the colour's tints, the Tone page's grey. One picture for the four pages. The curve picture
    draws the diagonal and the curve over it."""
    px = np.full((GRAPH_W, GRAPH_W), GRID, dtype=np.uint8)
    y, x = np.mgrid[0:300, 0:300]
    inner = np.where(x + y < 299, TINT0, TINT0 + 1).astype(np.uint8)
    inner[[75, 150, 225], :] = GRID
    inner[:, [75, 150, 225]] = GRID
    px[GRAPH_IN:GRAPH_IN + 300, GRAPH_IN:GRAPH_IN + 300] = inner
    return px


def pictures():
    """(name, palette index array) in the order of the firmware's cv_pic table. Colour menu (test 7, spec section 4):
    entries 7..12 are the header's white "Sat", "Hue", "Level" and the middle slot's "R", "G", "B" (v0.30). Entries
    1..3, 5 and 6 (the old "R" / "G" / "B" labels, "Color [INFO]" guide and RGB row cell) are retired.
    """
    gone = ('retired', np.zeros((2, 2), dtype=np.uint8))   # menu-order: an entry nothing asks for, kept for the numbering
    return [('blank', np.zeros((2, 2), dtype=np.uint8)),
            gone, gone, gone, ('Pt', label([('Pt', WHITE)])), gone, gone] + \
           [('Sat', small_label('Sat', WHITE)), ('Hue', small_label('Hue', WHITE)),
            ('Level', small_label('Level', WHITE, cap=14, maxw=30))] + \
           [(n + ' mid', name_label(n, c)) for n, c in (('R', RED), ('G', GREEN), ('B', BLUE))] + \
           [('Mix cell', mixcell())] + \
           [('clear 50 x 34', np.zeros((34, 50), dtype=np.uint8))] + \
           [('clear 14 x 30', np.zeros((30, 14), dtype=np.uint8))] + \
           [('guide Tone', titled('Curves', guide5('Tone')))] + \
           [('graph', rgb_graph())] + \
           [('guide ' + n, titled('Curves', guide5(n))) for n in ('Red', 'Green', 'Blue')] + \
           [('Mix guide ' + n, titled('Color Mix', guide5(n))) for n in ('Red', 'Green', 'Blue')] + \
           [('Mix clear', np.zeros((GRAPH_W, GRAPH_W), dtype=np.uint8)), ('ten', ten())]
    # 16 the Tone page's guide, 17 the curve pages' graph, 18..20 the RGB pages' guides, 21..23 the Mix
    # page's (menu-order: each names its page's color, as "Tone"), 24 the Mix page's clear graph, 25 "10"


def streams():
    out = []
    for name, a in pictures():
        h, w = a.shape
        out.append((name, w, h, mkicons.encode11(bytes(a.flatten().tolist()), w, h)))   # no run past a row's end
    return out


MX_ANG = (30, 150, -90)      # the Mix page's dots: red, green, blue where the camera's color wheel has them (y up)
MX_DEG = 5                    # degrees a hue step, counterclockwise: red toward yellow, green toward cyan, blue toward purple
MX_R, MX_RS64 = 84, 282       # halfway from MX_IN to the rim: a dot's radius at strength 0, a strength step x 64: keep in sync with colourmix.inc MXR, MXRS64
MX_SIZE = 320                 # the wheel's picture, square
MX_GREY = 219                 # the full colors' brightest channel, and the rim's gray
MX_RIMSAT = 0.62              # the color's part in the rim, the rest is MX_GREY
# the background (#306): solid, from the inner ring out. The color's part at saturation -10 and +10, the rest is gray, and
# the whole then darkened. Inside the inner ring no value is reached: nothing is painted there.
MX_SAT, MX_MID, MX_DIM = (0.05, 1.0), 200, 0.75
MX_IN = 30                    # the inner ring's radius: the background's edge
MX_LOW = 40                   # a dot's radius at saturation -10, as far from the inner ring as the one at +10 is from the rim
MX_RING = (0.5, 255, 0.59)    # the white rings at the background's edge and at saturation 0: half the line's width in pixels, its gray, how opaque
MX_TICK = (8, 2, 1)           # the tick at a color's start: half its length and width with its black edge, half its white's width
MX_RIM = (148.5, 10.3)        # the wheel's radius and the rim's width, in pixels
MX_SHADOW = (0.37, 11, 1.8)   # its alpha at the edge, its width in pixels, the power it fades with
MX_DIV = (0.67, 215, 0.47)    # a line between two thirds: half its width in pixels, its gray, how opaque

def mix_hue(j, h):
    """The full color of the hue Color Mix gives a muted color j at hue h: colourmix.inc's matrix on linear light."""
    main, rest = 0.6, 0.21    # the matrix clips neither at hue -10..+10
    muted, at = [main if c == j else rest for c in range(3)], [0] * 6
    lo = min(math.floor(h), color_mix.MAX - 1)
    lin = [0.0] * 3
    for step, part in ((lo, 1 - (h - lo)), (lo + 1, h - lo)):     # between two steps: between their colors
        at[2 * j] = step
        for c, row in enumerate(color_mix.matrix(at)):
            lin[c] += part * sum(a * b for a, b in zip(row, muted)) / 256
    c = color_space.encode(np.array(lin))
    hi, lo = max(c), min(c)
    return [round(MX_GREY * (v - lo) / (hi - lo)) for v in c]


def mixwheel():
    """The tables of hvbars.s mw_gen, which paints the Mix page's wheel: MW_* the background's numbers, mw_hue the full color
    (B, G, R) of 512 angles, mw_atan the angle of 0..256 / 256, a line's word (what it leaves uncovered, its gray, its
    share of the full hue): mw_rim from MW_RIM out, mw_div, mw_ring and mw_tick by the distance from the line, and
    mw_edge from MW_EDGE out (the alpha, and the color's part in it, of 256: the rest is shadow), all in 1/8 pixels."""
    def cover(v):
        return min(1.0, max(0.0, v + 0.5))

    def line(over, gray=0, hue=0):
        return round(255 * (1 - over)) | round(gray * over) << 8 | round(255 * hue * over) << 16

    radius, width = MX_RIM
    rim0, edge0 = math.floor(8 * (radius - width - 0.5)), math.floor(8 * (radius - 0.5))

    def edge(i):
        out = (edge0 + i + 0.5) / 8 - radius
        inside, (dark, reach, power) = cover(-out), MX_SHADOW
        alpha = inside + (1 - inside) * dark * min(1, max(0, 1 - out / reach)) ** power
        return round(255 * alpha) | round(256 * inside / alpha if alpha else 0) << 8

    def thin(numbers):
        """a line's words from its middle out, to where it covers nothing"""
        half, gray, opaque = numbers
        return [line(opaque * cover(half - (i + 0.5) / 8), gray) for i in range(math.ceil(8 * (half + 0.5)))]

    def tick(i):
        at, (_, black, white) = (i + 0.5) / 8, MX_TICK
        over = cover(black - at)
        return line(over, 255 * cover(white - at) / over if over else 0)

    def words(name, values):
        return [f'{name}:'] + [f' .long 0x{v:x}' for v in values]

    hue = []
    for i in range(512):
        deg = (i * 360 / 512 + 30) % 360                   # from the start of red's third
        j, d = int(deg // 120), deg % 120 - 60
        r, g, b = mix_hue(j, max(-color_mix.MAX, min(color_mix.MAX, d / MX_DEG)))
        hue.append(f' .byte {b}, {g}, {r}')
    reach = round(color_mix.MAX * MX_RS64 / 64)
    assert MX_LOW == MX_R - reach, 'a dot sits on its own color'
    assert len(thin(MX_DIV)) <= 8 * (MX_TICK[1] + 0.5), 'mw_gen skips what is farther from an axis than a tick is wide'
    sat0, sat1 = (round(256 * s * MX_DIM) for s in MX_SAT)
    rims, edges, divs, rings = 10, 8 * MX_SHADOW[1] + 6, thin(MX_DIV), thin(MX_RING)
    ticks = [tick(i) for i in range(math.ceil(8 * (MX_TICK[1] + 0.5)))]
    return [f' .set {n}, {v}' for n, v in (
        ('MW_SIZE', MX_SIZE), ('MW_HALF', MX_SIZE - 1),     # MW_HALF: half pixels from the middle to the last pixel's
        ('MW_NEAR', (2 * (MX_IN - 1)) ** 2), ('MW_FAR', (edge0 + edges - 1) ** 2 // 16),  # the painted radii, in half pixels, squared
        ('MW_IN', 16 * MX_IN), ('MW_LOW', 16 * MX_LOW), ('MW_ZERO', 16 * MX_R), ('MW_SAT0', sat0), ('MW_SAT1', sat1),
        ('MW_SATK', round(1024 * (sat1 - sat0) / (16 * 2 * reach))),
        ('MW_GREY0', round(256 * MX_MID * MX_DIM)), ('MW_GREYK', MX_MID),
        ('MW_RIM', rim0), ('MW_RIMN', rims), ('MW_EDGE', edge0), ('MW_DIVN', len(divs)), ('MW_RINGN', len(rings)),
        ('MW_TICKN', len(ticks)), ('MW_TICKL', 8 * (MX_TICK[0] - MX_TICK[1])))] + [' .balign 4'] + \
        words('mw_rim', (line(cover((rim0 + i + 0.5) / 8 - radius + width), MX_GREY * (1 - MX_RIMSAT), MX_RIMSAT) for i in range(rims))) + \
        words('mw_edge', (edge(i) for i in range(edges))) + \
        words('mw_div', divs) + words('mw_ring', rings) + words('mw_tick', ticks) + \
        ['mw_hue:'] + hue + ['mw_atan:'] + \
        [f' .byte {round(math.atan(i / 256) * 256 / math.pi)}' for i in range(257)] + [' .balign 4']


# the H / S / L page's wheel (#307): the 12 colors' sections. A dot is MX_LOW out at a slider's lowest step and as far out as
# Color Mix's at its highest (hvbars.s hs_xy). The rim's colors, yellow first, clockwise: LookLab's wheel's.
HS_RIM = ('f2d600', 'f59a00', 'f05a00', 'e0102a', 'd4157a', '7a33cc', '1f5fe0', '1d96e0', '16c0d0', '18b583', '2fae3a', '9cc414')
HS_STEPS = 11                 # a slider's, -5 to +5
# the Split toning page's wheel (#308), in the same picture: its background from gray to SP_DIM of the band's colors, and its rings and dot
SP_GRAY, SP_DIM = 112, 0.75     # the gray at strength 0: MX_DIM of 150. The colors at 10, as mw_gen has them
SP_CELL = 40                  # a ring's or the dot's square
HS_PART = 280                 # a step's colors, square: they end under the band
SP_X = MX_SIZE + HS_PART       # the small ones, in the column right of them: a ring in each color, a white one, the dot, a gray square
SP_RING = ((17, 11), (16, 12), (15, 12.6))   # a ring's radii, outside and inside: black, over it white, over it its color
SP_DOT = (8, 6.5)             # the dot's, black, then white
HS_SLOT = 14                  # its place in the camera's table of 15 pictures. Color Mix's is 0. No page of this graphics mode uses either


def hslwheel():
    """The numbers and tables of hvbars.s's H / S / L wheel: HS_*, hs_unit each color's direction x 1024 (x, y up), hs_rim its color on
    the band, a pixel's word, and white. SP_*, mw_cell: the Split toning page's (SP_* above). HS_RIM / HS_BACK, in 1/16 pixels: where the band starts, and where a step's colors end, under it.
    HS_RAD0 the first radius with colors, HS_TAB their place in the picture, above all it holds."""
    step = 2 * round(color_mix.MAX * MX_RS64 / 64) / (HS_STEPS - 1)
    rim = round(16 * (MX_RIM[0] - MX_RIM[1] - 0.5))
    first = 16 * (MX_IN - 1)
    def cover(v):
        return min(1.0, max(0.0, v + 0.5))

    def cell(i):
        """mw_cell's word 2i + 1 square pixels out: its alpha, its white, its color's part, each of 255"""
        r = math.sqrt(2 * i + 1)
        if r < SP_DOT[0] + 1:
            black, white, hue = cover(SP_DOT[0] - r), cover(SP_DOT[1] - r), 0
        else:
            black, white, hue = (min(cover(a - r), cover(r - b)) for a, b in SP_RING)
        alpha = max(black, white)
        return round(255 * alpha) | round(255 * white * (1 - hue) / alpha if alpha else 0) << 8 | round(255 * hue / alpha if alpha else 0) << 16

    near, far = (HS_PART - MX_SIZE) // 2, (HS_PART + MX_SIZE) // 2     # a part's middle from part 0's
    parts = (1, (far, near)), (2, (near, far)), (3, (far, far))
    assert 2 * (rim + 16) <= 16 * HS_PART and SP_X + SP_CELL <= 2 * MX_SIZE and 15 * SP_CELL <= 2 * MX_SIZE
    assert 4 * 48 * ((rim + 16 - first) // 16 + 2) <= 8 * MX_SIZE * (2 * MX_SIZE - 15 * SP_CELL - 1), 'the colors by the radius fit there'
    cells = [cell(i) for i in range(math.ceil((SP_RING[0][0] + 0.5) ** 2 / 2))]
    unit = [(round(1024 * math.cos(math.radians(90 - 30 * c))), round(1024 * math.sin(math.radians(90 - 30 * c)))) for c in range(12)]
    return [f' .set {n}, {v}' for n, v in (
        ('HS_SLOT', 4 * HS_SLOT), ('HS_R0', MX_LOW), ('HS_RS64', round(64 * step)), ('HS_RIM', rim), ('HS_BACK', rim + 16), ('HS_RAD0', first),
        ('HS_TAB', 8 * MX_SIZE * (15 * SP_CELL + 1)),
        ('HS_STEPK', round(1024 * 256 / (16 * step))),
        ('SP_GRAY', SP_GRAY), ('SP_CELL', SP_CELL), ('SP_CELLN', len(cells)), ('SP_DOTN', math.ceil((SP_DOT[0] + 0.5) ** 2 / 2)), ('SP_DOT', 13), ('SP_GRAYN', 14), ('SP_X', SP_X), ('HS_PART', HS_PART), *((f'HS_P{i}', 4 * (x + 2 * MX_SIZE * y)) for i, (x, y) in parts),
        ('SP_RING', round((SP_RING[0][0] + SP_RING[0][1]) / 2)))] + \
        [' .balign 4', 'hs_unit:'] + [f' .short {x}, {y}' for x, y in unit] + \
        ['hs_rim:'] + [f' .long 0x{c}ff' for c in (*HS_RIM, 'ffffff')] + ['mw_cell:'] + [f' .long 0x{v:x}' for v in cells]


def mixnumbers():
    """-> mixnum.inc's lines and mixmat.inc's: the Color Mix's numbers (research/sl-steps/color_mix.py) for mx_mat and mx_new."""
    n, rows = color_mix.N, lambda m: ', '.join(str(x) for r in m for x in r)
    return ([f' .set MX_MAX, {n["max"]}', f' .set MX_SHIFT, {n["shift"]}', f' .set MX_HUE, {n["hue"]}', f' .set MX_SAT, {n["sat"]}',
             f' .set MX_MAPSH, {n["map_shift"]}'],
            ['mx_scene:', f' .long {rows(n["scene"])}', 'mx_back:', f' .long {rows(n["back"])}', 'mx_map:', f' .short {rows(n["old_to_new"])}'])


def mixtables():
    ux = [round(1024 * math.cos(math.radians(MX_ANG[j] + MX_DEG * h))) for j in range(3) for h in range(-color_mix.MAX, color_mix.MAX + 1)]
    uy = [round(1024 * math.sin(math.radians(MX_ANG[j] + MX_DEG * h))) for j in range(3) for h in range(-color_mix.MAX, color_mix.MAX + 1)]
    assert len(ux) == 3 * 21       # mx_pub's 21 a color
    return [' .balign 4', 'mx_ux:', ' .short ' + ', '.join(map(str, ux)), 'mx_uy:', ' .short ' + ', '.join(map(str, uy)),
            ' .balign 4']


if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('--preview')
    a = ap.parse_args()
    COL = {0: (40, 40, 40), 7: (0, 0, 0), 9: (30, 30, 30), 10: (254, 254, 254), 11: (170, 170, 170), 12: (85, 85, 85),
           RED: (255, 1, 1), GREEN: (0, 255, 0), BLUE: (40, 44, 205), 125: (0, 0, 254), 34: (253, 104, 0), 97: (147, 147, 147)}
    for name, w, h, s in streams():
        print(name, w, h, len(s))
    if a.preview:
        pics = pictures(); W = sum(p.shape[1] + 10 for _, p in pics); H = max(p.shape[0] for _, p in pics)
        im = Image.new('RGB', (W, H), (40, 40, 40)); x = 0
        for _, p in pics:
            rgb = np.array([[COL.get(int(v), (255, 0, 255)) for v in row] for row in p], dtype=np.uint8)
            im.paste(Image.fromarray(rgb), (x, 0)); x += p.shape[1] + 10
        im.resize((W * 3, H * 3), Image.NEAREST).save(a.preview)
