#!/usr/bin/env python3
"""Fails when a full release goes out without its manual. A pull request that adds a full releases/vX (not -alpha, -beta,
-rc or -sd) needs `firmware = "vX"` in docs/manual/contents.toml, and both PDFs built from it in the release folder.
Between releases the manual may say it is for the next release after the newest one.

usage: python3 docs/manual/check_release.py [--base REF]        (needs: pip install pymupdf, only when a release is added)"""
import argparse
import re
import subprocess
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
PDFS = ('Caduceus-manual.pdf', 'Caduceus-quick-start.pdf')
FIRST = 'v0.42.1'                                            # the last release from before the manual


def full(names):
    """The full releases among the folder names, oldest first."""
    got = [n for n in names if re.fullmatch(r'v\d+(\.\d+)+', n)]
    return sorted(got, key=lambda n: [int(x) for x in n[1:].split('.')])


def cover(pdf):
    """The text of a PDF's first page, in one line."""
    import pymupdf
    return ' '.join(pymupdf.open(pdf)[0].get_text().split())


def problems(here, base, covers, folder, read=cover):
    """here / base: the release folders now and on main; covers: the manual's `firmware`; folder: releases/."""
    newest = full(here)[-1]
    new = [r for r in full(here) if r not in base and full([r, FIRST])[-1] != FIRST]
    if not new:
        ok = covers in (newest, f'for the next release after {newest}')
        return [] if ok else [f'docs/manual/contents.toml: firmware is "{covers}", but the newest release is {newest}']
    out = []
    for rel in new:
        if covers != rel:
            out.append(f'{rel} is new, but the manual (docs/manual/contents.toml, firmware) says "{covers}". Update the manual first.')
        for name in PDFS:
            pdf = folder / rel / name
            if not pdf.is_file():
                out.append(f'releases/{rel}/{name} is missing. Build both: python3 docs/manual/build.py ' + ' '.join(f'releases/{rel}/{n}' for n in PDFS))
            elif f'| {rel} ' not in read(pdf) + ' ':
                out.append(f'releases/{rel}/{name} was not built for {rel}: its cover names another version')
    return out


def folders(ref):
    got = subprocess.run(['git', 'ls-tree', '-d', '--name-only', f'{ref}:releases'], cwd=ROOT, capture_output=True, text=True, check=True)
    return got.stdout.split()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--base', default='origin/main', help='what the change is compared with (default origin/main)')
    a = ap.parse_args()
    here = [d.name for d in (ROOT / 'releases').iterdir() if d.is_dir()]
    covers = tomllib.loads((ROOT / 'docs/manual/contents.toml').read_text())['firmware']
    bad = problems(here, folders(a.base), covers, ROOT / 'releases')
    print('\n'.join(bad) or f'the manual is in step with the releases ("{covers}")')
    return bool(bad)


if __name__ == '__main__':
    sys.exit(main())
