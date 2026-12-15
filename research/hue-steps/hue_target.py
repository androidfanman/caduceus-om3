#!/usr/bin/env python3
"""#172: a hue test picture to show full screen and photograph (the colour chart has no Red, Violet or Green-cyan).
24 hues 15 degrees apart (HSV hue of sRGB) in three rows (full colour, half saturation, darker), a grey row, and white
corner marks. usage: hue_target.py OUT.png [WIDTH HEIGHT]"""
import colorsys, sys
from PIL import Image, ImageDraw
out = sys.argv[1]
W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (2560, 1600)
img = Image.new('RGB', (W, H), (0, 0, 0))
d = ImageDraw.Draw(img)
m, cols, rows = int(W * 0.06), 12, 8                       # 24 hues as two halves of 12, each in 3 rows; + greys
cw, ch = (W - 2 * m) / cols, (H - 2 * m) / rows
rowdef = [(1.0, 1.0), (0.5, 1.0), (1.0, 0.6)]              # (saturation, value)
for half in range(2):
    for r, (s, v) in enumerate(rowdef):
        for c in range(cols):
            h = (half * 12 + c) * 15 / 360
            rgb = tuple(round(255 * x) for x in colorsys.hsv_to_rgb(h, s, v))
            y = m + (half * 4 + r) * ch
            x = m + c * cw
            d.rectangle([x + cw * 0.12, y + ch * 0.12, x + cw * 0.88, y + ch * 0.88], fill=rgb)
for half in range(2):
    y = m + (half * 4 + 3) * ch
    for c in range(cols):
        g = round(255 * (c + half * 12) / 23)
        x = m + c * cw
        d.rectangle([x + cw * 0.12, y + ch * 0.12, x + cw * 0.88, y + ch * 0.88], fill=(g, g, g))
k = m // 2
for x, y in ((0, 0), (W - k, 0), (0, H - k), (W - k, H - k)):
    d.rectangle([x, y, x + k - 1, y + k - 1], fill=(255, 255, 255))
img.save(out)
