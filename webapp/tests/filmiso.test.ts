// Film ISO (firmware v0.41-beta8): LookLab's FILMISO.BIN is card/mkfilmiso.py's, byte for byte.
// tests/filmiso.fixture.json: the file mkfilmiso.py made from the LOOKS.BIN of tests/filmiso.bank.ts's made-up list.
import { createHash } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import fixture from './filmiso.fixture.json';
import { ISOS, madeUpBank } from './filmiso.bank';
import { applyFilmIsoBin, filmIsoBin, isoName, readFilmIsoBin } from '../src/filmiso';
import { profilesBin } from '../src/om3';
import { parseLook } from '../src/pack';
import { crc32 } from '../src/format';

const sha = (b: Uint8Array) => createHash('sha256').update(b).digest('hex');
const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');

describe('FILMISO.BIN as card/mkfilmiso.py makes it', () => {
  const bank = madeUpBank(), lb = profilesBin(bank, 42);
  it('the made-up list\'s LOOKS.BIN is the one the fixture was made from', () => {
    expect(sha(lb)).toBe(fixture.looks_sha256);
  });
  it('the same 176 bytes', () => {
    expect(hex(filmIsoBin(lb, bank))).toBe(fixture.filmiso_hex);
  });
  it('v0.41-beta8 writes the same LOOKS.BIN as v0.41-beta6 and v0.28', () => {
    expect(sha(profilesBin(bank, 41))).toBe(fixture.looks_sha256);
    expect(sha(profilesBin(bank, 28))).toBe(fixture.looks_sha256);
  });
  it('no ISO set: every entry 0, each still tied to its record', () => {
    const none = madeUpBank();
    none.flat().forEach((l) => { if (l) delete l.film_iso; });
    const b = filmIsoBin(profilesBin(none, 42), none), d = new DataView(b.buffer);
    for (let j = 0; j < 20; j++) {
      expect(d.getUint16(16 + 8 * j + 4, true)).toBe(0);
      expect(d.getUint32(16 + 8 * j, true)).toBe(crc32(lb.subarray(32 + 64 * j, 96 + 64 * j)));
    }
  });
});

describe('reading a FILMISO.BIN back', () => {
  const bank = madeUpBank(), lb = profilesBin(bank, 42), file = filmIsoBin(lb, bank);
  it('Open… puts each film\'s ISO back on the looks it was made for', () => {
    const fresh = madeUpBank();
    fresh.flat().forEach((l) => { if (l) delete l.film_iso; });
    expect(applyFilmIsoBin(fresh, profilesBin(fresh, 28), readFilmIsoBin(file))).toEqual({ matched: 17, looks: 17 });
    const got: Record<number, number> = {};
    fresh.flat().forEach((l, j) => { if (l?.film_iso) got[j] = l.film_iso; });
    expect(got).toEqual(ISOS);
  });
  it('a film changed since keeps its own ISO', () => {
    const other = madeUpBank();
    other[0][0]!.hue[0] += 1; other[0][0]!.film_iso = 400;
    expect(applyFilmIsoBin(other, profilesBin(other, 28), readFilmIsoBin(file)).matched).toBe(16);
    expect(other[0][0]!.film_iso).toBe(400);
  });
  it('refuses a damaged file', () => {
    const bad = file.slice(); bad[20] ^= 1;
    expect(() => readFilmIsoBin(bad)).toThrow(/damaged/);
    expect(() => readFilmIsoBin(file.subarray(0, 100))).toThrow(/not a FILMISO/);
  });
});

describe('a look\'s film_iso', () => {
  const base = { name: 'T', hue: new Array(12).fill(0) };
  it('keeps the camera\'s values and drops anything else', () => {
    expect(parseLook({ ...base, film_iso: 80 }).film_iso).toBe(80);
    expect(parseLook({ ...base, film_iso: 102400 }).film_iso).toBe(102400);
    expect(parseLook({ ...base, film_iso: 100 }).film_iso).toBe(100);
    expect(parseLook({ ...base, film_iso: 150 }).film_iso).toBeUndefined();
    expect(parseLook({ ...base, film_iso: '400' }).film_iso).toBeUndefined();
    expect(parseLook(base).film_iso).toBeUndefined();
  });
  it('names as the camera shows them', () => {
    expect([80, 100, 200, 102400].map(isoName)).toEqual(['ISO L80', 'ISO L100', 'ISO 200', 'ISO 102400']);
  });
});
