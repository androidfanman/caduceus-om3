#!/usr/bin/env python3
"""FILMISO.BIN: each film's own ISO, for Film ISO (firmware/src/isoblock.s), for the films of a LOOKS.BIN
(docs/FORMATS.md). LookLab writes the same bytes.

    mkfilmiso.py LOOKS.BIN OUT.BIN FILM=ISO ...     e.g. 2=800 7=3200 (FILM 1-20; ISO from the list, 80 / 100 = L80 / L100)

File (176 B): 'OMPI' | u16 version 1 | u16 length 176 | CRC-32 of bytes 12..175 | u16 count 20 | u16 0 | 20 entries of
8 B: u32 the CRC-32 of LOOKS.BIN record j (bytes 32 + 64 j .. + 64), u16 the ISO (settings 6 / 1701: Sv x 256, 0 = not
set), u16 0. Each entry is used only with the film it was made for. The camera refuses a file with any value not in
ISO below.
"""
import struct, sys, zlib

# The camera's stills list (the firmware's own table): L80 = 1194 and L100 = 1280 (the camera's ISO LOW), then ISO 200
# .. 102400 in 1/3 steps (ISO 100 = 1280, + 256 a stop)
ISO = {80: 1194, 100: 1280, 200: 1536, 250: 1621, 320: 1706, 400: 1792, 500: 1877, 640: 1962, 800: 2048, 1000: 2133,
       1250: 2218, 1600: 2304, 2000: 2389, 2500: 2474, 3200: 2560, 4000: 2645, 5000: 2730, 6400: 2816, 8000: 2901,
       10000: 2986, 12800: 3072, 16000: 3157, 20000: 3242, 25600: 3328, 32000: 3413, 40000: 3498, 51200: 3584,
       64000: 3669, 80000: 3754, 102400: 3840}
MAGIC, VERSION, LENGTH, COUNT = b'OMPI', 1, 176, 20


def build(looks: bytes, isos: dict) -> bytes:
    """looks: a LOOKS.BIN; isos: {film index 0..19: ISO number (80, 100, 200..102400)} -> the file's 176 bytes."""
    body = struct.pack('<HH', COUNT, 0)
    for j in range(COUNT):
        rec = looks[32 + 64 * j:96 + 64 * j]
        assert len(rec) == 64, 'not a LOOKS.BIN'
        body += struct.pack('<IHH', zlib.crc32(rec) & 0xffffffff, ISO[isos[j]] if j in isos else 0, 0)
    return MAGIC + struct.pack('<HHI', VERSION, LENGTH, zlib.crc32(body) & 0xffffffff) + body


if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    looks, out, *pairs = sys.argv[1:]
    isos = {int(f) - 1: int(i) for f, i in (p.split('=') for p in pairs)}
    open(out, 'wb').write(build(open(looks, 'rb').read(), isos))
