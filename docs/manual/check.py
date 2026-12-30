"""Checks the finished PDF: every link goes somewhere, every printed page number is the page the link goes to, every page
after the cover has a way back to the contents (the quick start guide: to its first page), and the bookmarks point at pages.

usage: python3 docs/manual/check.py OUT.pdf        (needs: pip install pymupdf)"""
import re
import sys
import pymupdf as fitz

doc = fitz.open(sys.argv[1])
names = doc.resolve_names()
bad, n, numbered, web, plain = [], 0, 0, set(), []
small = 'contents' not in names                              # the quick start guide on its own: back to its first page
home = names['quick' if small else 'contents']['page']
for p in doc:
    back = False
    for link in p.get_links():
        n += 1
        if link['kind'] == fitz.LINK_URI:
            web.add(link['uri'])
            continue
        to = link.get('page', -1)
        if link['kind'] == fitz.LINK_NAMED and to < 0:
            to = names.get(link.get('nameddest') or link.get('name'), {}).get('page', -1)
        if to < 0:
            bad.append(f'page {p.number + 1}: a link to nowhere: {link}')
            continue
        text = p.get_textbox(link['from'])
        back |= to == home and ('Start' if small else 'Contents') in text
        m = re.search(r'\(P\.\W*(\d+)\)|^\s*P\.\W*(\d+)\s*$|\.\s+(\d+)\s*$|^\s*(\d+)\s*$', text)
        if not m and not back:
            plain.append((p.number + 1, text.strip()[-50:]))
        if m:
            numbered += 1
            says = int(next(g for g in m.groups() if g))
            if says != to + 1:
                bad.append(f'page {p.number + 1}: "{text.strip()[:60]}" says {says}, goes to {to + 1}')
    if p.number and not back:
        bad.append(f'page {p.number + 1}: no way back to the contents')
marks = doc.get_toc()
bad += [f'bookmark {t} has no page' for _, t, k in marks if k < 1]
print(f'{len(doc)} pages, {n} links ({numbered} with a page number checked), {len(marks)} bookmarks, web: {sorted(web)}')
print('links without a page number:', plain[:12], len(plain))
print('\n'.join(bad) or 'all good')
sys.exit(bool(bad))
