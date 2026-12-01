#!/usr/bin/env python3
"""CURVES.BIN v1 / v2: each film's built-in RGB curves and colour mix (v2: and its grain byte G), for the films of a
LOOKS.BIN (docs/FORMATS.md).

    mkcurves.py LOOKS.BIN SPEC.json OUT.BIN

SPEC.json: {"Portra 400": {"r": [5 points], "g": [5], "b": [5], "mix": [hR, sR, hG, sG, hB, sB], "grain": G}, ...}, film
names as in LOOKS.BIN's names (points at 0 / 25 / 50 / 75 / 100 %; every value -7..+7; a key left out = zeros). "grain"
(card grain, firmware v0.41-b6): the film's G byte, 0 or 0x80 | radius << 5 | size << 3 | strength (Film Grain strength
1..5, 0 = its level's; Grain Size 0 Fine, 1 Medium, 2 Coarse; Halation Radius 0 Bloom .. 3 Wide); any film with one
makes the file v2, which older firmware refuses. Films of the LOOKS.BIN not in SPEC get zeros. Each entry carries the
CRC-32 of the LOOKS.BIN record it was made for, so the camera uses it only with that film. LookLab writes the same bytes
(webapp, the CURVES.BIN export).
"""
import json, struct, sys, zlib

MAGIC, VERSION, LENGTH, COUNT, ENTRY = b'OM3K', 1, 432, 20, 20


def grain_ok(g):
    return g == 0 or (g & 0x80 and (g & 7) <= 5 and (g >> 3 & 3) <= 2 and g <= 0xff)


def entry(check, r, g, b, mix, grain=0):
    vals = list(r) + list(g) + list(b)
    assert len(vals) == 15 and len(mix) == 6 and all(-7 <= v <= 7 for v in vals + list(mix)), (vals, mix)
    nib = [v & 15 for v in vals] + [0]
    packed = bytes(nib[i] | nib[i + 1] << 4 for i in range(0, 16, 2))
    assert grain_ok(grain), grain
    return struct.pack('<I', check) + packed + struct.pack('<6b', *mix) + bytes([grain, 0])


def build(looks, spec):
    assert len(looks) == 1632 and looks[:4] == b'OM3P', 'not a LOOKS.BIN v1'
    names = [looks[1312 + 16 * j:1328 + 16 * j].rstrip(b'\0').decode('latin1') for j in range(COUNT)]
    unknown = set(spec) - set(names)
    assert not unknown, f'not in this LOOKS.BIN: {sorted(unknown)}'
    body = b''
    for j, n in enumerate(names):
        s = spec.get(n, {})
        body += entry(zlib.crc32(looks[32 + 64 * j:96 + 64 * j]), s.get('r', [0] * 5), s.get('g', [0] * 5),
                      s.get('b', [0] * 5), s.get('mix', [0] * 6), s.get('grain', 0))
    rest = struct.pack('<H', COUNT) + bytes(18) + body
    assert 12 + len(rest) == LENGTH
    version = 2 if any('grain' in s for s in spec.values()) else VERSION
    return MAGIC + struct.pack('<HHI', version, LENGTH, zlib.crc32(rest)) + rest


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    out = build(open(sys.argv[1], 'rb').read(), json.load(open(sys.argv[2])))
    open(sys.argv[3], 'wb').write(out)
    print(f'{sys.argv[3]}: {len(out)} bytes')
