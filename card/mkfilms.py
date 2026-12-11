#!/usr/bin/env python3
"""OM3MOD/FILMS.BIN, the films' card files in one (firmware/src/filmsfile.s reads it).

  'OMFS' | u16 1 | u16 n (1..16) | n entries {char name[12] (NUL-padded), u32 offset, u32 size} | the parts (each
  from a 4-byte boundary).

The camera reads a part as if it were the file of that name in OM3MOD/ (LOOKS.BIN, CURVES.BIN, FILMISO.BIN,
NAMES.BIN, ...); a name FILMS.BIN does not hold comes from its own file as before. LookLab writes the same
bytes (webapp/src/filmsfile.ts).

  python3 card/mkfilms.py OUT.BIN LOOKS.BIN CURVES.BIN FILMISO.BIN NAMES.BIN
"""
import pathlib, struct, sys

MAGIC = b'OMFS'


def build(parts):
    """parts: {name: bytes} in the order wanted -> FILMS.BIN bytes."""
    n = len(parts)
    assert 1 <= n <= 16, n
    off = 8 + 20 * n
    head, body = [MAGIC + struct.pack('<HH', 1, n)], []
    for name, data in parts.items():
        nm = name.encode('ascii')
        assert 1 <= len(nm) <= 11 and b'/' not in nm and b'\\' not in nm, name
        head.append(nm.ljust(12, b'\0') + struct.pack('<II', off, len(data)))
        pad = (-len(data)) % 4
        body.append(bytes(data) + b'\0' * pad)
        off += len(data) + pad
    return b''.join(head + body)


def parts_of(data):
    """FILMS.BIN bytes -> {name: bytes} (for checks and tests)."""
    assert data[:4] == MAGIC, 'not a FILMS.BIN'
    ver, n = struct.unpack_from('<HH', data, 4)
    assert ver == 1 and 1 <= n <= 16, (ver, n)
    out = {}
    for k in range(n):
        name, off, size = struct.unpack_from('<12sII', data, 8 + 20 * k)
        out[name.rstrip(b'\0').decode('ascii')] = data[off:off + size]
    return out


if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    out = pathlib.Path(sys.argv[1])
    out.write_bytes(build({pathlib.Path(p).name.upper(): pathlib.Path(p).read_bytes() for p in sys.argv[2:]}))
    print(out, out.stat().st_size, 'bytes')
