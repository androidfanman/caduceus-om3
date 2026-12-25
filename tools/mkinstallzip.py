#!/usr/bin/env python3
"""Make the install-only zip of a release: the launchers, firmware/patch.py and what it reads, and that release's
patch.json and card files, and from v0.41 the SD card build's (firmware/sdcard/sdcard.py, the release's sd.json:
patch.py --sd and the launcher's "Which build?"). A few hundred KB instead of the whole repository.

usage: mkinstallzip.py vX [--out DIR]    writes DIR/caduceus-om3-vX-install.zip (default DIR: the current folder),
                                       which unzips to a folder of the same name
"""
import argparse, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAUNCHERS = ('Make SD card files (Mac).command', 'Make SD card files (Windows).bat', 'Make SD card files (Linux).sh')
FIRMWARE_FILES = ('patch.py', 'frames.py', 'sdcard/sdcard.py')
FILE_MODE = 0o644 << 16
EXECUTABLE_MODE = 0o755 << 16
README = '''Caduceus for OM-3: install

Windows: double-click "Make SD card files (Windows).bat"
Mac:     right-click "Make SD card files (Mac).command", choose Open
Linux:   double-click "Make SD card files (Linux).sh" (or run it in a terminal)

It makes a folder "SD card files". Copy DCOLYMP and OM3MOD from it to the top of the SD card.
The guide: https://androidfanman.github.io/caduceus-om3/pages/install/
'''


def add(z, folder, name, data, mode=FILE_MODE):
    info = zipfile.ZipInfo(f'{folder}/{name}', date_time=(2026, 1, 1, 0, 0, 0))
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = mode
    z.writestr(info, data)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('release')
    ap.add_argument('--out', default='.')
    a = ap.parse_args()
    rdir = ROOT / 'releases' / a.release
    if not (rdir / 'patch.json').is_file():
        raise SystemExit(f'no release {a.release}')
    folder = f'caduceus-om3-{a.release}-install'
    dest = Path(a.out) / f'{folder}.zip'
    with zipfile.ZipFile(dest, 'w') as z:
        add(z, folder, 'README.txt', README)
        for n in LAUNCHERS:
            add(z, folder, n, (ROOT / n).read_bytes(), EXECUTABLE_MODE if n.endswith(('.command', '.sh')) else FILE_MODE)
        for n in FIRMWARE_FILES:
            add(z, folder, f'firmware/{n}', (ROOT / 'firmware' / n).read_bytes())
        for f in sorted(rdir.iterdir()):
            if f.name in ('patch.json', 'sd.json') or f.suffix == '.BIN':
                add(z, folder, f'releases/{a.release}/{f.name}', f.read_bytes())
    print(dest)


if __name__ == '__main__':
    main()
