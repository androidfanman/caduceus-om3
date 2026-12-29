"""Builds the Caduceus manual (PDF) from contents.toml, pages/ (format: markup.py), style.css and the pictures.

usage: python3 docs/manual/build.py OUT.pdf [QUICK.pdf]        (needs: pip install weasyprint)
QUICK.pdf is the quick start guide on its own: the manual's own quick start pages with a cover. What it points to in the
manual gets the manual's page number, so the two are always built together.
Pictures: python3 docs/manual/pictures.py makes them again when a screen changes.
Afterwards: python3 docs/manual/check.py OUT.pdf tests every link and page number (QUICK.pdf the same way)."""
import html
import math
import pathlib
import re
import sys
import tomllib
from weasyprint import HTML
from markup import to_html

HERE = pathlib.Path(__file__).resolve().parent
C = tomllib.loads((HERE / 'contents.toml').read_text())
SECTIONS = {s['id']: s for c in C['chapter'] for s in [c, *c.get('sections', [])] if 'id' in s}
QUICK = C['quick']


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
    'movie': svg('<rect x="1" y="7" width="14" height="11" fill="#1c1c1c"/><path d="M16 11 L21 8 V17 L16 14 Z" fill="#1c1c1c"/>'
                 '<circle cx="5" cy="4" r="2.6" fill="#1c1c1c"/><circle cx="11" cy="4" r="2.6" fill="#1c1c1c"/>', 22),
    'gear': svg('<path d="M10 1 L12 4 L15.5 3 L16 6.5 L19 8 L17.5 11 L19 14 L15.5 15 L14.5 18 L11 17 L8 19 L6.5 16 L3 15.5 L4 12 L1 10 L4 7.5 L3.5 4 L7 4 Z" fill="#1c1c1c"/><circle cx="10" cy="10" r="3.4" fill="#fff"/>'),
    'wrench': svg('<path d="M5 2 L8 5 L7 8 L4 7 L2 5 A5 5 0 0 0 8 11 L15 18 A1.8 1.8 0 0 0 18 15 L11 8 A5 5 0 0 0 5 2 Z" fill="#1c1c1c"/>'),
    'pad': svg('<path d="M10 1 L13 5 H7 Z M10 19 L13 15 H7 Z M1 10 L5 7 V13 Z M19 10 L15 7 V13 Z" fill="none" stroke="#1c1c1c" stroke-width="1.5" stroke-linejoin="round"/>'),
    'trash': svg('<path d="M3 5 H17 M8 5 V2.5 H12 V5 M5 5 L6 18 H14 L15 5 M8.3 8 V15 M11.7 8 V15" fill="none" stroke="#1c1c1c" stroke-width="1.6"/>'),
    'caution': svg('<circle cx="10" cy="10" r="8.6" fill="none" stroke="#1c1c1c" stroke-width="1.5"/><path d="M10 4.8 V11.6" stroke="#1c1c1c" stroke-width="2.2"/><circle cx="10" cy="14.7" r="1.4" fill="#1c1c1c"/>'),
    'tip': svg('<path d="M10 2 a5.6 5.6 0 0 1 3.2 10.2 V14.6 H6.8 V12.2 A5.6 5.6 0 0 1 10 2 Z" fill="none" stroke="#1c1c1c" stroke-width="1.5"/><path d="M7.2 16.6 H12.8 M8.2 18.6 H11.8" stroke="#1c1c1c" stroke-width="1.4"/>'),
}


def pic(name):
    """Where a picture is: made here (pictures/), an emulator screen kept here (screens/), or one of the tour page's."""
    for d in ('pictures', 'screens', '../../pages/showcase/img/screens', '../../pages/showcase/img/demos',
              '../../pages/showcase/img/films'):
        for ext in ('png', 'jpg'):
            if (HERE / d / f'{name}.{ext}').exists():
                return f'{d}/{name}.{ext}'
    raise SystemExit(f'no picture {name}')


def shot(name, marks):
    """A 900 x 600 screen with numbered boxes: NUMBER,X,Y,WIDTH,HEIGHT,SIDE joined by |. The box goes around the item on the
    screen, and its number sits against that SIDE (l, r or t). No lines cross the picture."""
    out = f'<image href="{pic(name)}" x="60" y="0" width="900" height="600"/>'
    pins = ''
    for m in marks.split('|'):
        n, x, y, w, h, side = m.split(',')
        x, y, w, h = int(x) + 60, int(y), int(w), int(h)
        box = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="none"'
        out += f'{box} stroke="#fff" stroke-width="9"/>{box} stroke="#d6006c" stroke-width="5"/>'
        cx, cy = {'l': (x - 20, y + h / 2), 'r': (x + w + 20, y + h / 2), 't': (x + w / 2, y - 20)}[side]
        pins += (f'<circle cx="{cx}" cy="{cy}" r="21" fill="#d6006c" stroke="#fff" stroke-width="3"/>'
                 f'<text x="{cx}" y="{cy + 10}" font-size="29" font-weight="700" fill="#fff" text-anchor="middle" font-family="M">{n}</text>')
    return f'<svg viewBox="0 0 1020 606" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">{out}{pins}</svg>'


INDEX = {}                                                   # term -> [anchor id, ...]


def mark(term):
    a = f'ix{sum(map(len, INDEX.values()))}'
    INDEX.setdefault(term, []).append(a)
    return f'<a class="ix" id="{a}"></a>'


def index():
    out, letter = [], ''
    for t in sorted(INDEX, key=lambda t: (not t[0].isalpha(), re.sub(r'[^a-z0-9 ]', '', t.lower()))):
        first = t[0].upper() if t[0].isalpha() else '0-9'
        if first != letter:
            letter = first
            out.append(f'<div class="il">{letter}</div>')
        out.append(f'<div class="ie">{t} ' + ', '.join(f'<a href="#{a}"></a>' for a in INDEX[t]) + '</div>')
    return f'<div class="index">{"".join(out)}</div>'


def see(sid):
    if sid not in SECTIONS:
        raise SystemExit(f'no section {sid}')
    return f'See <a class="p" href="#{sid}">\u201c{html.escape(SECTIONS[sid]["title"])}\u201d</a>.'


def expand(t):
    def one(m):
        k, _, rest = m[1].partition(':')
        if k == 'see':
            return see(rest)
        if k == 'p':
            to, _, text = rest.partition(':')
            return f'<a class="p" href="#{to}">\u201c{text}\u201d</a>'
        if k == 'pg':                                        # a page number alone
            return f'<a class="pg" href="#{rest}"></a>'
        if k == 'shot':
            name, _, marks = rest.partition(':')
            return shot(name, marks)
        if k == 'i':
            return ''.join(mark(x.strip()) for x in rest.split(';'))
        if k == 'scr':                                       # a small screen beside a step
            name, _, alt = rest.partition(':')
            return f'<div class="shot"><img src="{pic(name)}" alt="{alt}"></div>'
        if k == 'pics':                                      # pictures in a row: NAME=caption|NAME=caption
            each = (x.partition('=') for x in rest.split('|'))
            return '<div class="pics">' + ''.join(f'<div><img src="{pic(n)}" alt="{c}">{c}</div>' for n, _, c in each) + '</div>'
        if k == 'menu':                                      # a menu path: A|B|C
            return '<b>MENU</b> ' + ' '.join(f'{MACROS["arrow"]} <b>{x}</b>' for x in rest.split('|'))
        if k == 'looks':
            return '<b>OK</b> {0} <b>Picture Mode</b> {0} a film or COLOR 1-4'.format(MACROS['arrow'])
        if k == 'img':
            return f'<img src="{pic(rest)}" alt="">'
        if k == 'index':
            return index()
        return MACROS[k]
    t = re.sub(r'<!--.*?-->', '', t, flags=re.S)
    while '{{' in t:
        t = re.sub(r'\{\{([^{}]+)\}\}', one, t)
    return t


STRIPS = {                                                   # a section's modes; versions differ only where `versions` says
    'photo': '{{photo}}: PASMB <span class="off">{{movie-off}}/S&amp;Q</span>',
    'a': '{{photo}}: A <span class="off">P S M B {{movie-off}}/S&amp;Q</span>',
    'both': '{{photo}}: PASMB <span>{{movie}}/S&amp;Q</span>',
}


def strip(s):
    if 'modes' not in s:
        return ''
    return expand(f'<div class="strip">{STRIPS[s["modes"]]}<span>SD card version</span><span>Flashed version</span></div>')


def read(name):
    t = (HERE / 'pages' / name).read_text()
    return expand(to_html(t) if name.endswith('.md') else t)


def h2s(page):
    return [f'<a class="h" href="#{i}">{t}</a>' for i, t in re.findall(r'<h2 id="([^"]+)"[^>]*>(.*?)</h2>', page)]


def quick():
    return (f'<h1 class="chapter" id="{QUICK["id"]}" data-label="{QUICK["title"]}">{QUICK["title"]}</h1>'
            f'<div class="run">{QUICK["title"]}</div>{read(QUICK["file"])}')


def body():
    first = quick()
    out, toc = [], [f'<a class="c" href="#{QUICK["id"]}">{QUICK["title"]}</a>', *h2s(first)]
    for n, c in enumerate(C['chapter'], 1):
        label = f'{n}. {c["title"]}'
        toc.append(f'<a class="c" href="#{c.get("id", f"ch{n}")}">{label}</a>')
        head = f'<h1 class="chapter" id="{c.get("id", f"ch{n}")}" data-label="{html.escape(label)}">{label}</h1>'
        run = f'<div class="run">{html.escape(c["title"])}</div>'
        if 'file' in c:                                      # a chapter of one piece
            page = read(c['file'])
            toc += h2s(page)
            out.append(f'{head}{run}{strip(c)}{page}')
        for i, s in enumerate(c.get('sections', [])):
            name = f'{n}-{i + 1}. {s["title"]}'
            page = read(s['file'])
            toc.append(f'<a class="s" href="#{s["id"]}">{name}</a>')
            toc += h2s(page)
            cls = 'bar' if i == 0 else 'bar next' if s.get('flow') else 'bar newpage'
            out.append((head if i == 0 else '') + f'<h1 class="{cls}" id="{s["id"]}">{name}</h1>'
                       f'<div class="run">{html.escape(s["title"])}</div>{strip(s)}{page}')
    contents = (f'<h1 class="bar toc-title" id="contents">Table of Contents</h1><div class="run">Table of Contents</div>'
                f'<div class="toc">{"".join(toc)}</div>')
    return contents + first + ''.join(out)


SAVE = {'optimize_images': True, 'jpeg_quality': 88, 'dpi': 300}


def render(name, cover, home, page):
    cover = (HERE / 'pages' / cover).read_text().replace('{firmware}', C['firmware']).replace('{date}', C['date'])
    logo = re.search(r'<svg class="mark".*?</svg>', (HERE / 'pages/cover.html').read_text(), re.S)[0]
    cover = cover.replace('{logo}', logo)
    doc = (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>{C["title"]}: {name}</title>'
           f'<meta name="author" content="Caduceus project (unofficial)"><link rel="stylesheet" href="style.css"></head><body>'
           f'{cover}<div class="home">{home}</div>{page}</body></html>')
    lost = set(re.findall(r'href="#([^"]+)"', doc)) - set(re.findall(r' id="([^"]+)"', doc))
    if lost:                                                 # a link to nothing is not in the PDF, so check.py can't see it
        raise SystemExit(f'links to nowhere: {sorted(lost)}')
    return HTML(string=doc, base_url=str(HERE) + '/').render(**SAVE)


def alone(page, manual):
    """The quick start pages for a PDF of their own: a link into the rest of the manual becomes its page number there."""
    at = {a: n for n, p in enumerate(manual.pages, 1) for a in p.anchors}
    here = set(re.findall(r' id="([^"]+)"', page))

    def one(m):
        cls, to, text = m.groups()
        if to in here:
            return m[0]
        where = f'(manual\u00a0P.\u2060{at[to]})'
        return f'{text} {where}' if cls == 'p' else where
    page = re.sub(r'<a class="(pg?)" href="#([^"]+)">(.*?)</a>', one, page)
    old = 'The rest of the manual is for looking things up.'
    assert old in page
    return page.replace(old, 'The full manual, a separate PDF, explains every option. \u201cManual P.20\u201d means page 20 there.')


def main(out, small=None):
    manual = render('User Manual', 'cover.html', '<a href="#contents">\u25c2 Contents</a>', body())
    manual.write_pdf(out, **SAVE)
    if small:
        render('Quick Start Guide', 'cover-quick.html', '<a href="#quick">\u25c2 Start</a>', alone(quick(), manual)).write_pdf(small, **SAVE)


if __name__ == '__main__':
    main(*sys.argv[1:3])
