"""Draws the camera on the cover: our own shaded picture of an OM-3 with a plain lens, without any maker's name.
The sizes are the real camera's (1 unit = 0.1 mm). Writes pictures/cover-camera.png.

usage: python3 docs/manual/cover_camera.py        (needs a Chromium: $CHROMIUM, or /opt/pw-browsers/chromium)"""
import math
import os
import pathlib
import subprocess
import tempfile
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
CX, CY = 790, 528                                           # the middle of the lens


def grad(i, stops, vertical=True):
    end = 'x2="0" y2="1"' if vertical else 'x2="1" y2="0"'
    return f'<linearGradient id="{i}" x1="0" y1="0" {end}>' + ''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + '</linearGradient>'


def radial(i, stops, extra=''):
    return f'<radialGradient id="{i}" {extra}>' + ''.join(f'<stop offset="{o}" stop-color="{c}"' + (f' stop-opacity="{a}"' if a != 1 else '') + '/>' for o, c, a in stops) + '</radialGradient>'


def dial(x, y, w, h, cap=14, dark=False):
    """A knurled dial seen from the side: the ridges get closer toward its edges, as on a round thing."""
    fill, line = ('dialdark', '#000') if dark else ('dialsilver', '#3b3d40')
    r, n = w / 2, 46
    out = f'<rect x="{x + 9}" y="{y - cap}" width="{w - 18}" height="{cap + 8}" rx="7" fill="url(#capsilver)" stroke="#4a4c4f" stroke-width="2"/>'
    out += f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="url(#{fill})" stroke="#26272a" stroke-width="2.5"/>'
    for k in range(1, n):
        a = math.pi * k / n
        px = x + r - r * math.cos(a)
        lw = 1 + 2.4 * math.sin(a)
        out += f'<path d="M{px:.1f} {y + 7} V{y + h - 7}" stroke="{line}" stroke-width="{lw:.1f}" opacity=".62"/>'
        out += f'<path d="M{px + lw * .8:.1f} {y + 7} V{y + h - 7}" stroke="#fff" stroke-width="{lw * .5:.1f}" opacity="{.10 if dark else .5}"/>'
    return out + f'<path d="M{x + 6} {y + 3.5} H{x + w - 6}" stroke="#fff" stroke-width="2.5" opacity=".7"/>'


def ring(r, fill, stroke='none', sw=0, cx=CX, cy=CY):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>'


def ticks(cx, cy, r1, r2, n, color, w, op=1):
    d = ''.join(f'M{cx + r1 * math.cos(a):.1f} {cy + r1 * math.sin(a):.1f} L{cx + r2 * math.cos(a):.1f} {cy + r2 * math.sin(a):.1f} '
                for a in (2 * math.pi * k / n for k in range(n)))
    return f'<path d="{d}" stroke="{color}" stroke-width="{w}" opacity="{op}" fill="none"/>'


def sweep(r, width, light=.75, cx=CX, cy=CY):
    """The light that a turned metal ring catches: two bright and two weaker streaks."""
    out = ''
    for k in range(180):
        a = 2 * math.pi * k / 180
        v = max(0, math.cos(a + 2.2)) ** 10 + .8 * max(0, math.cos(a - .95)) ** 14 + .35 * max(0, math.cos(a + .6)) ** 20 + .3 * max(0, math.cos(a - 2.6)) ** 20
        if v > .03:
            b = a + 2 * math.pi / 180 * 1.25
            out += (f'<path d="M{cx + r * math.cos(a):.1f} {cy + r * math.sin(a):.1f} A{r} {r} 0 0 1 {cx + r * math.cos(b):.1f} {cy + r * math.sin(b):.1f}" '
                    f'stroke="#fff" stroke-width="{width}" opacity="{v * light:.3f}" fill="none"/>')
    return out


BODY = 'M20 187 H1370 Q1390 187 1390 208 V868 Q1390 886 1372 886 H18 Q0 886 0 868 V208 Q0 187 20 187 Z'
HUMP = 'M556 352 V232 Q556 205 574 184 L682 44 Q696 25 722 25 H858 Q884 25 898 44 L1006 184 Q1024 205 1024 232 V352 Z'
defs = (
    grad('metal', [(0, '#fbfbfb'), (.10, '#e4e5e6'), (.55, '#c3c5c7'), (.9, '#a5a7aa'), (1, '#8b8d90')])
    + grad('base', [(0, '#8f9194'), (.12, '#dcdddf'), (.6, '#b4b6b9'), (1, '#6d6f72')])
    + '<linearGradient id="round"><stop offset="0" stop-color="#000" stop-opacity=".55"/><stop offset=".03" stop-color="#000" stop-opacity=".12"/>'
      '<stop offset=".09" stop-color="#000" stop-opacity="0"/><stop offset=".9" stop-color="#000" stop-opacity="0"/><stop offset=".97" stop-color="#000" stop-opacity=".2"/><stop offset="1" stop-color="#000" stop-opacity=".62"/></linearGradient>'
    + grad('hump', [(0, '#fafafa'), (.35, '#d9dadc'), (.75, '#bfc1c3'), (1, '#a9abae')])
    + grad('facetl', [(0, '#ffffff'), (1, '#a2a4a7')], False) + grad('facetr', [(0, '#9a9c9f'), (1, '#6f7174')], False)
    + grad('dialsilver', [(0, '#55575a'), (.12, '#a9abad'), (.32, '#f4f4f5'), (.55, '#c7c9cb'), (.85, '#828487'), (1, '#3f4144')], False)
    + grad('dialdark', [(0, '#050505'), (.15, '#2b2c2e'), (.34, '#77797c'), (.6, '#36373a'), (1, '#040404')], False)
    + grad('capsilver', [(0, '#7f8184'), (.3, '#ffffff'), (.6, '#cfd1d3'), (1, '#6b6d70')], False)
    + grad('shoe', [(0, '#5a5c5f'), (1, '#1a1b1d')])
    + radial('floor', [(0, '#000', .42), (.6, '#000', .16), (1, '#000', 0)])
    + radial('barrel', [(0, '#1a1b1d', 1), (.86, '#1e1f21', 1), (.93, '#3a3b3e', 1), (1, '#0c0c0d', 1)])
    + radial('cone', [(0, '#050506', 1), (.7, '#0b0b0d', 1), (1, '#26272a', 1)])
    + radial('glass', [(0, '#020306', 1), (.34, '#060a14', 1), (.62, '#101a33', 1), (.84, '#23284a', 1), (1, '#07080c', 1)], 'cx=".5" cy=".5" r=".5"')
    + radial('coatA', [(0, '#b78cff', .75), (.5, '#6a4fd0', .35), (1, '#3a2a90', 0)])
    + radial('coatB', [(0, '#7be3c6', .62), (.5, '#2f9f8c', .26), (1, '#0f5f5a', 0)])
    + radial('coatC', [(0, '#ffb066', .55), (1, '#c25a10', 0)])
    + radial('knob', [(0, '#ffffff', 1), (.55, '#d3d5d7', 1), (1, '#8e9093', 1)], 'cx=".38" cy=".3" r=".8"')
    + radial('lamp', [(0, '#ffffff', 1), (.4, '#d9cfc6', 1), (1, '#5b534d', 1)], 'cx=".4" cy=".35" r=".75"')
    + grad('sky', [(0, '#ffffff'), (1, '#b9c9ff')])
    + '<filter id="hide" x="0" y="0" width="1" height="1" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".19" numOctaves="3" seed="8" result="n"/>'
      '<feDiffuseLighting in="n" surfaceScale="2.6" diffuseConstant="1.05" lighting-color="#8e8e90" result="l"><feDistantLight azimuth="235" elevation="52"/></feDiffuseLighting>'
      '<feComponentTransfer><feFuncR type="linear" slope=".62" intercept="-.13"/><feFuncG type="linear" slope=".62" intercept="-.13"/><feFuncB type="linear" slope=".62" intercept="-.127"/></feComponentTransfer>'
      '<feComposite in2="SourceGraphic" operator="in"/></filter>'
      '<filter id="grain" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="3"/>'
      '<feColorMatrix values="0 0 0 0 .5  0 0 0 0 .5  0 0 0 0 .5  .5 .5 0 0 -.38"/><feComposite in2="SourceGraphic" operator="in"/></filter>'
      '<filter id="soft" x="-.3" y="-.3" width="1.6" height="1.6"><feGaussianBlur stdDeviation="16"/></filter>'
      '<filter id="soft3" x="-.3" y="-.3" width="1.6" height="1.6"><feGaussianBlur stdDeviation="3"/></filter>'
      '<filter id="soft6" x="-.3" y="-.3" width="1.6" height="1.6"><feGaussianBlur stdDeviation="6"/></filter>'
      f'<clipPath id="body"><path d="{BODY}"/></clipPath><clipPath id="humpc"><path d="{HUMP}"/></clipPath>'
      f'<clipPath id="front"><circle cx="{CX}" cy="{CY}" r="150"/></clipPath>')

s = '<ellipse cx="695" cy="893" rx="760" ry="46" fill="url(#floor)"/>'
# strap lugs
for x in (-34, 1388):
    s += (f'<rect x="{x}" y="262" width="36" height="58" rx="12" fill="url(#base)" stroke="#3a3b3d" stroke-width="2.5"/>'
          f'<circle cx="{x + 18}" cy="291" r="10" fill="#2a2b2d"/>')
# the controls on top, from the back to the front
s += dial(100, 143, 120, 46, 10) + dial(206, 128, 176, 60, 0)
s += '<rect x="238" y="110" width="112" height="22" rx="9" fill="url(#capsilver)" stroke="#4a4c4f" stroke-width="2"/>'
s += dial(402, 94, 204, 95, 14) + '<rect x="480" y="70" width="48" height="14" rx="6" fill="url(#capsilver)" stroke="#4a4c4f" stroke-width="2"/>'
s += '<path d="M1012 188 V150 Q1012 136 1028 136 H1074 L1092 160 H1118 V188 Z" fill="url(#metal)" stroke="#55575a" stroke-width="2.5"/>'
s += dial(1108, 124, 176, 65, 12) + '<rect x="1296" y="160" width="60" height="30" rx="8" fill="url(#capsilver)" stroke="#55575a" stroke-width="2"/>'
# body: metal, leather, base plate
s += f'<path d="{BODY}" fill="#c9cbcd"/><g clip-path="url(#body)">'
s += '<rect x="0" y="187" width="1390" height="166" fill="url(#metal)"/><rect x="0" y="187" width="1390" height="166" filter="url(#grain)" opacity=".35"/>'
s += '<path d="M0 191 H1390" stroke="#fff" stroke-width="5" opacity=".8"/><path d="M0 214 H1390" stroke="#8f9194" stroke-width="2" opacity=".7"/>'
s += '<rect x="0" y="350" width="1390" height="460" fill="#17181a"/><rect x="0" y="350" width="1390" height="460" fill="#fff" filter="url(#hide)"/>'
s += '<rect x="0" y="346" width="1390" height="7" fill="#232427"/><rect x="0" y="353" width="1390" height="30" fill="#000" opacity=".38" filter="url(#soft6)"/>'
s += '<rect x="0" y="806" width="1390" height="82" fill="url(#base)"/><rect x="0" y="806" width="1390" height="82" filter="url(#grain)" opacity=".35"/><rect x="0" y="803" width="1390" height="5" fill="#141517"/>'
s += '<rect x="0" y="187" width="1390" height="700" fill="url(#round)"/>'
s += f'<ellipse cx="{CX + 26}" cy="{CY + 44}" rx="334" ry="330" fill="#000" opacity=".62" filter="url(#soft)"/></g>'
s += f'<path d="{BODY}" fill="none" stroke="#4a4b4e" stroke-width="2"/>'
# the viewfinder hump, with its hot shoe
s += '<rect x="694" y="0" width="192" height="13" rx="3" fill="url(#shoe)" stroke="#111" stroke-width="2"/><rect x="708" y="11" width="164" height="16" fill="#2b2c2e"/>'
s += f'<g clip-path="url(#humpc)"><path d="{HUMP}" fill="url(#hump)"/>'
s += '<path d="M556 352 V205 L690 25 H722 L612 212 V352 Z" fill="url(#facetl)"/><path d="M1024 352 V205 L890 25 H858 L968 212 V352 Z" fill="url(#facetr)"/>'
s += f'<path d="{HUMP}" filter="url(#grain)" opacity=".35"/><path d="M700 31 H880" stroke="#fff" stroke-width="4" opacity=".8"/>'
s += '<path d="M612 212 L722 25 M968 212 L858 25" stroke="#fff" stroke-width="2" opacity=".7" fill="none"/></g>'
s += f'<path d="{HUMP}" fill="none" stroke="#5a5c5f" stroke-width="2"/>'
# front: self-timer lamp, lens release button, Creative Dial
s += '<circle cx="1154" cy="280" r="31" fill="#77797c"/><circle cx="1154" cy="280" r="26" fill="url(#lamp)" stroke="#2c2d2f" stroke-width="2.5"/><path d="M1138 270 a20 20 0 0 1 14 -10" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round"/>'
s += '<circle cx="1152" cy="542" r="60" fill="#000" opacity=".7" filter="url(#soft6)"/><circle cx="1146" cy="530" r="55" fill="url(#base)" stroke="#1f2022" stroke-width="3"/><circle cx="1146" cy="530" r="38" fill="url(#knob)" stroke="#55575a" stroke-width="3"/>'
s += '<circle cx="384" cy="716" r="96" fill="#000" opacity=".75" filter="url(#soft6)"/>' + ring(90, '#101113', '#000', 2, 374, 700) + ring(80, 'url(#base)', '#1e1f21', 2.5, 374, 700)
s += ticks(374, 700, 60, 79, 60, '#2a2b2d', 4, .85) + ticks(374.0, 701.5, 60, 79, 60, '#fff', 1.2, .5) + ring(58, 'url(#knob)', '#4a4c4f', 3, 374, 700) + sweep(48, 16, .5, 374, 700)
s += '<path d="M374 654 V676" stroke="#d6502a" stroke-width="8" stroke-linecap="round"/>'
# the lens
s += ring(302, 'url(#base)', '#1c1d1f', 3) + sweep(296, 10, .8) + ring(290, 'url(#barrel)', '#000', 3)
s += ticks(CX, CY, 262, 286, 150, '#000', 5, .9) + ticks(CX, CY + 1.5, 262, 286, 150, '#85878a', 1.6, .55) + sweep(274, 24, .30)
s += ring(258, '#0d0d0f', '#000', 3) + ring(252, '#1b1c1e') + sweep(246, 12, .55) + ring(238, '#0a0a0b', '#3c3d40', 2)
s += ''.join(ring(r, 'none', '#4d4f52' if k % 2 else '#000', 1.6) for k, r in enumerate(range(236, 212, -3)))
s += ring(210, 'url(#cone)', '#000', 2) + ''.join(ring(r, 'none', '#2d2e31', 1.4) for r in range(204, 164, -7)) + sweep(188, 34, .10)
s += ring(160, '#000', '#56585b', 3) + ring(150, 'url(#glass)')
blades = ' '.join(f'{CX + 47 * math.cos(math.pi * (2 * k / 7 + .1)):.1f},{CY + 47 * math.sin(math.pi * (2 * k / 7 + .1)):.1f}' for k in range(7))
s += (f'<g clip-path="url(#front)">' + ring(112, 'none', '#4b5f9a', 2.5) + ring(84, '#05070d', '#39406b', 2.5) + f'<polygon points="{blades}" fill="#000" stroke="#2f3350" stroke-width="2.5" stroke-linejoin="round"/>'
      f'<ellipse cx="{CX - 50}" cy="{CY - 66}" rx="82" ry="54" fill="url(#coatA)" transform="rotate(-38 {CX - 50} {CY - 66})"/>'
      f'<ellipse cx="{CX + 58}" cy="{CY + 70}" rx="66" ry="40" fill="url(#coatB)" transform="rotate(-40 {CX + 58} {CY + 70})"/>'
      f'<ellipse cx="{CX + 26}" cy="{CY + 30}" rx="26" ry="17" fill="url(#coatC)" transform="rotate(-40 {CX + 26} {CY + 30})"/>'
      f'<path d="M{CX - 122} {CY - 34} A128 128 0 0 1 {CX - 34} {CY - 122} L{CX - 22} {CY - 88} A94 94 0 0 0 {CX - 88} {CY - 24} Z" fill="url(#sky)" opacity=".34" filter="url(#soft3)"/>'
      f'<path d="M{CX + 122} {CY + 42} A130 130 0 0 1 {CX + 60} {CY + 114}" stroke="#dfe8ff" stroke-width="5" opacity=".35" fill="none" stroke-linecap="round"/></g>')

W, H, PAD = 1560, 990, 85
svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="{-PAD} -28 {W} {H}"><defs>{defs}</defs>{s}</svg>'

with tempfile.TemporaryDirectory() as t:
    page, shot = pathlib.Path(t, 'c.html'), pathlib.Path(t, 'c.png')
    page.write_text(f'<body style="margin:0;background:#fff">{svg}</body>')
    subprocess.run([os.environ.get('CHROMIUM', '/opt/pw-browsers/chromium'), '--headless', '--no-sandbox', '--hide-scrollbars', f'--window-size={W},{H}',
                    f'--screenshot={shot}', page.as_uri()], check=True, capture_output=True, timeout=60)
    Image.open(shot).convert('RGB').crop((0, 0, W, H)).save(HERE / 'pictures/cover-camera.png', optimize=True)
