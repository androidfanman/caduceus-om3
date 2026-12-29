"""Builds the Caduceus manual (PDF) from contents.toml, pages/, style.css and pictures/.

usage: python3 docs/manual/build.py OUT.pdf        (needs: pip install weasyprint)
Pictures: python3 docs/manual/pictures.py makes them again when a screen changes."""
import html
import math
import pathlib
import re
import sys
import tomllib
from weasyprint import HTML

HERE = pathlib.Path(__file__).resolve().parent
C = tomllib.loads((HERE / 'contents.toml').read_text())
SECTIONS = {s['id']: s for c in C['chapter'] for s in c['sections'] if 'id' in s}


def svg(body, w=20, h=20, cls='i'):
    return f'<svg class="{cls}" viewBox="0 0 {w} {h}" xmlns="http://www.w3.org/2000/svg">{body}</svg>'


def dial(up):
    """Our own dial sign: a curved strip with teeth (front dial: teeth up, rear dial: teeth down)."""
    pts = []
    for i in range(25):                                      # the toothed outer edge: 6 teeth over 130 degrees
        a = math.radians(205 + 130 * i / 24)
        r = 17 if i % 4 in (1, 2) else 14
        pts.append((17 + r * math.cos(a), 18 + r * math.sin(a)))
    pts += [(17 + 6.5 * math.cos(math.radians(a)), 18 + 6.5 * math.sin(math.radians(a))) for a in range(335, 204, -10)]
    d = ' '.join(f'{x:.1f},{y if up else 19 - y:.1f}' for x, y in pts)
    return svg(f'<polygon points="{d}" fill="#1c1c1c"/>', 34, 19, 'i dial')


def tri(points):
    return svg(f'<polygon points="{points}" fill="none" stroke="#1c1c1c" stroke-width="1.8" stroke-linejoin="round"/>')


MACROS = {
    'front': dial(True), 'rear': dial(False),
    'up': tri('10,3 18,17 2,17'), 'down': tri('10,17 18,3 2,3'), 'left': tri('3,10 17,2 17,18'), 'right': tri('17,10 3,2 3,18'),
    'arrow': '<span class="arr">\u2192</span>',
    'photo': svg('<path d="M1 5 H6 L8 2 H14 L16 5 H21 V18 H1 Z" fill="#1c1c1c"/><circle cx="11" cy="11" r="4" fill="#fff"/>', 22),
    'photo-off': svg('<path d="M1 5 H6 L8 2 H14 L16 5 H21 V18 H1 Z" fill="#b5b5b5"/><circle cx="11" cy="11" r="4" fill="#fff"/>', 22),
    'movie-off': svg('<rect x="1" y="7" width="14" height="11" fill="#b5b5b5"/><path d="M16 11 L21 8 V17 L16 14 Z" fill="#b5b5b5"/>'
                     '<circle cx="5" cy="4" r="2.6" fill="#b5b5b5"/><circle cx="11" cy="4" r="2.6" fill="#b5b5b5"/>', 22),
    'caution': svg('<circle cx="10" cy="10" r="8.6" fill="none" stroke="#1c1c1c" stroke-width="1.5"/><path d="M10 4.8 V11.6" stroke="#1c1c1c" stroke-width="2.2"/><circle cx="10" cy="14.7" r="1.4" fill="#1c1c1c"/>'),
    'tip': svg('<path d="M10 2 a5.6 5.6 0 0 1 3.2 10.2 V14.6 H6.8 V12.2 A5.6 5.6 0 0 1 10 2 Z" fill="none" stroke="#1c1c1c" stroke-width="1.5"/><path d="M7.2 16.6 H12.8 M8.2 18.6 H11.8" stroke="#1c1c1c" stroke-width="1.4"/>'),
}


def shot(name, marks):
    """A 900 x 600 screen with numbered callouts. A mark is EDGE_X,Y,NUMBER,POINT_X: the line runs from the number at the
    right edge (900) or below / above to the point."""
    out = f'<image href="pictures/{name}.png" x="60" y="0" width="900" height="600"/>'
    for m in marks.split('|'):
        _, y, n, px = (int(v) for v in m.split(','))
        left = px < 450
        cx, tx = (22, px - 55 if n == '1' else 60) if left else (998, 960)
        target = {1: 62, 2: 113, 3: 113, 4: 912}[n]
        y2 = {2: 543, 3: 586, 4: 478}.get(n, y - 30)
        out += (f'<path d="M{cx} {y2} H{target}" stroke="#0a7c98" stroke-width="3.5" fill="none"/>'
                f'<circle cx="{target}" cy="{y2}" r="5" fill="#0a7c98"/>'
                f'<circle cx="{cx}" cy="{y2}" r="17" fill="#fff" stroke="#0a7c98" stroke-width="3"/>'
                f'<text x="{cx}" y="{y2 + 8}" font-size="23" font-weight="700" text-anchor="middle" font-family="M">{n}</text>')
    return f'<svg viewBox="0 0 1020 606" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">{out}</svg>'


def see(sid):
    s = SECTIONS[sid]
    if 'file' in s:
        return f'See <a class="p" href="#{sid}">\u201c{html.escape(s["title"])}\u201d</a>.'
    return f'<span style="color:#8f8f8f">See \u201c{html.escape(s["title"])}\u201d.</span>'


def expand(t):
    def one(m):
        k, _, rest = m[1].partition(':')
        if k == 'see':
            return see(rest)
        if k == 'p':
            to, _, text = rest.partition(':')
            return f'<a class="p" href="#{to}">\u201c{text}\u201d</a>'
        if k == 'shot':
            name, _, marks = rest.partition(':')
            return shot(name, marks)
        return MACROS[k]
    return re.sub(r'\{\{([^}]+)\}\}', one, t)


def body():
    strip = expand('<div class="strip">{{photo}}: PASMB <span class="off">{{movie-off}}/S&amp;Q</span>'
                   '<span>SD card version</span><span>Flashed version</span></div>')
    out, toc = [], []
    for n, c in enumerate(C['chapter'], 1):
        label = f'{n}. {c["title"]}'
        written = [s for s in c['sections'] if 'file' in s]
        toc.append(f'<a class="c" href="#ch{n}">{label}</a>' if written else f'<span class="soon c">{label}</span>')
        for i, s in enumerate(c['sections']):
            name = f'{n}-{i + 1}. {s["title"]}'
            if 'file' not in s:
                toc.append(f'<span class="soon s">{name}</span>')
                continue
            page = expand((HERE / 'pages' / s['file']).read_text())
            toc.append(f'<a class="s" href="#{s["id"]}">{name}</a>')
            toc += [f'<a class="h" href="#{i_}">{t}</a>' for i_, t in re.findall(r'<h2 id="([^"]+)"[^>]*>(.*?)</h2>', page)]
            if s is written[0]:
                out.append(f'<h1 class="chapter" id="ch{n}" data-label="{label}">{label}</h1>')
            out.append(f'<div class="run">{html.escape(s["title"])}</div><h1 class="bar" id="{s["id"]}">{name}</h1>{strip}{page}')
    note = ('<p class="samplenote">This is a style sample. Black entries are written, and you can click them. '
            'Gray entries are planned.</p>')
    contents = (f'<div class="run">Table of Contents</div><h1 class="bar toc-title" id="contents">Table of Contents</h1>{note}'
                f'<div class="toc">{"".join(toc)}</div>')
    return contents + ''.join(out)


def main(out):
    cover = (HERE / 'pages/cover.html').read_text().replace('{firmware}', C['firmware']).replace('{status}', C['status'])
    doc = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{C["title"]}: User Manual</title>'
           f'<meta name="author" content="Caduceus project (unofficial)"><link rel="stylesheet" href="style.css"></head><body>'
           f'{cover}<div class="home"><a href="#contents">\u25c2 Contents</a></div>{body()}</body></html>')
    HTML(string=doc, base_url=str(HERE) + '/').write_pdf(out)


if __name__ == '__main__':
    main(sys.argv[1])
