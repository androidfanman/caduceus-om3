"""The manual's short page format (pages/*.md) to HTML. A page may also be plain HTML (pages/*.html).

## ID | Title         a heading in the contents          ### Title        a smaller heading
@ Name: path          a line of the Method box           1. text          a step ({{scr:NAME}} puts its screen beside it),
- text                a list item (under a step: its)                     with its own list below
= Name | values | default | text                         an option row    [value] is printed bold
|a|b|                 a table row; |---| after the first row makes that row the header
!! text               a caution        ?? text           a tip
~ 1 text              a legend entry   cap: text         a small caption
**bold**, {{macros}} as in build.py; a line starting with < is HTML and is kept. Blank lines end a paragraph."""
import re


def inline(t):
    return re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', t)


def values(t):
    return re.sub(r'\[([^\]]+)\]', r'<b>[\1]</b>', inline(t))


def to_html(text):
    text = re.sub(r'<!--.*?-->', '', text, flags=re.S)
    lines, out, i = text.split('\n'), [], 0

    def take(start):
        """The lines from i on that begin with start, a line of plain text after one being its continuation."""
        nonlocal i
        got = []
        while i < len(lines) and lines[i].startswith(start):
            t = lines[i][len(start):].strip()
            i += 1
            while i < len(lines) and lines[i].startswith('  ') and not lines[i].strip().startswith('- '):
                t += ' ' + lines[i].strip()
                i += 1
            got.append(t)
        return got

    while i < len(lines):
        s = lines[i]
        if not s.strip():
            i += 1
        elif s.startswith('## '):
            new = s.startswith('## ! ')                      # "## ! ID | Title" starts a new page
            a, _, t = s[5 if new else 3:].partition(' | ')
            cls = ' class="newpage"' if new else ''
            out.append(f'<h2 id="{a.strip()}"{cls}>{inline(t.strip())}</h2>')
            i += 1
        elif s.startswith('### '):
            out.append(f'<h3>{inline(s[4:].strip())}</h3>')
            i += 1
        elif s.startswith('@ '):
            rows = (x.partition(': ') for x in take('@ '))
            out.append('<div class="method">' + ''.join(f'<b class="t">{inline(a)}</b><p>{inline(b)}</p>' for a, _, b in rows) + '</div>')
        elif re.match(r'\d+\. ', s):
            n, _, t = s.partition('. ')
            i += 1
            while i < len(lines) and lines[i].startswith('  ') and not lines[i].strip().startswith('- '):
                t += ' ' + lines[i].strip()
                i += 1
            m = re.match(r'(\{\{scr:[^}]*\}\})\s*(.*)', t, re.S)
            pic, t = (m[1], m[2]) if m else ('', t)
            sub = take('  - ')
            ul = '<ul>' + ''.join(f'<li>{values(x)}</li>' for x in sub) + '</ul>' if sub else ''
            out.append(f'<div class="step"><span class="n">{n}.</span>{pic}{values(t)}{ul}</div>')
        elif s.startswith('- '):
            out.append('<ul>' + ''.join(f'<li>{values(x)}</li>' for x in take('- ')) + '</ul>')
        elif s.startswith('= '):
            rows = ''
            for r in take('= '):
                name, val, dflt, txt = (x.strip() for x in r.split(' | '))
                head = values(val) + (f' &nbsp; Default: {values(dflt)}' if dflt != '-' else '')
                rows += f'<tr><td class="k">{inline(name)}</td><td><p>{head}</p>' + (f'<p>{values(txt)}</p>' if txt != '-' else '') + '</td></tr>'
            out.append(f'<table>{rows}</table>')
        elif s.startswith('|'):
            rows = [[c.strip() for c in r.rstrip('|').split('|')] for r in take('|')]
            head = len(rows) > 1 and set(rows[1][0]) == {'-'}
            body = ''
            for k, r in enumerate(rows):
                if head and k == 1:
                    continue
                tag = 'th' if head and k == 0 else 'td'
                row = '<tr>' + ''.join(f'<{tag}>{values(c)}</{tag}>' for c in r) + '</tr>'
                body += f'<thead>{row}</thead>' if tag == 'th' else row          # a thead repeats on the next page
            out.append(f'<table class="g{" keep" if len(rows) < 8 else ""}">{body}</table>')
        elif s.startswith(('!! ', '?? ')):
            notes = ''
            while i < len(lines) and lines[i].startswith(('!! ', '?? ')):
                k = 'caution' if lines[i].startswith('!!') else 'tip'
                t = lines[i][3:]
                i += 1
                while i < len(lines) and lines[i].startswith('  '):
                    t += ' ' + lines[i].strip()
                    i += 1
                notes += f'<div class="note">{{{{{k}}}}}{values(t)}</div>'
            out.append(f'<div class="notes">{notes}</div>')
        elif s.startswith('~ '):
            rows = (x.partition(' ') for x in take('~ '))
            out.append('<div class="legend">' + ''.join(f'<div><span class="no">{n}</span>{inline(t)}</div>' for n, _, t in rows) + '</div>')
        elif s.startswith('cap: '):
            out.append(f'<p class="cap">{inline(take("cap: ")[0])}</p>')
        elif s.startswith('{{shot:'):
            out.append(f'<div class="figure">{s.strip()}</div>')
            i += 1
        elif s.startswith(('<', '{{pics:', '{{index')):
            out.append(s)
            i += 1
        else:
            t = []
            while i < len(lines) and lines[i].strip() and not re.match(r'(## |### |@ |\d+\. |- |= |\||!! |\?\? |~ |cap: |<|\{\{(shot|pics|index))', lines[i]):
                t.append(lines[i].strip())
                i += 1
            out.append(f'<p>{values(" ".join(t))}</p>')
    return '\n'.join(out)
