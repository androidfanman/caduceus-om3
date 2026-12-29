#!/usr/bin/env python3
"""The chart behind data/calibration.json (Lightroom's Calibration sliders): 24 hues in rows of three saturations at two
brightnesses, then a row of grays, with black gaps. The colors are muted so that no slider pushes them out of range.
Edit the PNG in Lightroom, or photograph it full screen as a RAW.

usage: calib_target.py OUT.png [WIDTH HEIGHT]   (default 1600 x 1000)"""
import colorsys, sys
from PIL import Image, ImageDraw

HUES = [h * 15 for h in range(24)]
ROWS = [(s, v) for v in (.8, .45) for s in (.25, .5, .75)]
GRAYS = [.04 + .92 * i / (len(HUES) - 1) for i in range(len(HUES))]
MARGIN, GAP = .04, .1         # around the patches, of the width; on each side of a patch, of its cell


def colors():
    """The rows' sRGB values 0..1, top to bottom, the grays last."""
    return [[colorsys.hsv_to_rgb(h / 360, s, v) for h in HUES] for s, v in ROWS] + [[(g,) * 3 for g in GRAYS]]


def cells(width, height, inset):
    """(row, column, x0, y0, x1, y1) of each patch, less inset of its cell on each side."""
    m, rows = int(width * MARGIN), len(ROWS) + 1
    cw, ch = (width - 2 * m) / len(HUES), (height - 2 * m) / rows
    return [(r, c, m + (c + inset) * cw, m + (r + inset) * ch, m + (c + 1 - inset) * cw, m + (r + 1 - inset) * ch)
            for r in range(rows) for c in range(len(HUES))]


def main(out, width=1600, height=1000):
    img = Image.new('RGB', (width, height))
    draw, rgb = ImageDraw.Draw(img), colors()
    for r, c, *box in cells(width, height, GAP):
        draw.rectangle(box, tuple(round(255 * v) for v in rgb[r][c]))
    img.save(out)


if __name__ == '__main__':
    if len(sys.argv) not in (2, 4):
        sys.exit(__doc__)
    main(sys.argv[1], *map(int, sys.argv[2:]))
