import { describe, expect, it } from 'vitest';
import { filmsBin, filmsParts, isFilmsBin } from '../src/filmsfile';

// card/mkfilms.py's bytes for {LOOKS.BIN: 00..06, NAMES.BIN: 01..05, CURVES.BIN: aa x 8}
const MKFILMS = '4f4d4653010003004c4f4f4b532e42494e00000044000000070000004e414d45532e42494e0000004c000000050000004355525645532e42494e0000540000000800000000010203040506000102030405000000aaaaaaaaaaaaaaaa';
const hex = (b: Uint8Array) => [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
const parts = [
  { name: 'LOOKS.BIN', data: new Uint8Array([0, 1, 2, 3, 4, 5, 6]) },
  { name: 'NAMES.BIN', data: new Uint8Array([1, 2, 3, 4, 5]) },
  { name: 'CURVES.BIN', data: new Uint8Array(8).fill(0xaa) },
];

describe('FILMS.BIN', () => {
  it('writes the same bytes as card/mkfilms.py', () => expect(hex(filmsBin(parts))).toBe(MKFILMS));
  it('reads its parts back', () => {
    const b = filmsBin(parts);
    expect(isFilmsBin(b)).toBe(true);
    expect(filmsParts(b).map((p) => [p.name, hex(p.data)])).toEqual(parts.map((p) => [p.name, hex(p.data)]));
  });
  it('refuses a name the camera could not hold, and a damaged file', () => {
    expect(() => filmsBin([{ name: 'TOO_LONG_NAME.BIN', data: new Uint8Array(1) }])).toThrow();
    expect(() => filmsBin([])).toThrow();
    const b = filmsBin(parts);
    expect(() => filmsParts(b.subarray(0, 40))).toThrow();
    expect(isFilmsBin(new Uint8Array([0x4f, 0x4d, 0x33, 0x50, 0, 0, 0, 0]))).toBe(false);
  });
});
