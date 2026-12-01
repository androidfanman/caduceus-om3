import { describe, expect, it } from 'vitest';
import { applyCurvesBin, curvesBin, grainByte, readCurvesBin } from '../src/curvesbin';
import { CAMERA_FILMS, filmLook } from '../src/om3films';
import { emptyBank, profilesBin, setGrainStrength } from '../src/om3';
import type { Look } from '../src/pack';

// Card grain (CURVES.BIN v2, docs/FORMATS.md): each entry's byte 18 = the film's G, its Film Grain strength, Grain
// Size and Halation Radius as the camera keeps them (firmware gs_wr / rz_wr). Made-up looks, not anyone's own.
const look = (f: (l: Look) => void, i = 0) => { const l = filmLook(CAMERA_FILMS[i]); f(l); return l; };
const bankOf = (...ls: Look[]) => { const b = emptyBank(); ls.forEach((l, i) => { b[0][i] = l; }); return b; };

describe('CURVES.BIN grain byte (v2)', () => {
  it('G is 0 when the grain is what the level gives at Medium and the radius is Bloom', () => {
    expect(grainByte(look((l) => { delete l.film_grain; }))).toBe(0);
    expect(grainByte(look((l) => setGrainStrength(l, 3)))).toBe(0);
    expect(grainByte(look((l) => setGrainStrength(l, 5)))).toBe(0);
  });
  it('G carries Film Grain 1 / 4, Fine / Coarse and the Halation Radius', () => {
    expect(grainByte(look((l) => setGrainStrength(l, 4)))).toBe(0x80 | 1 << 3 | 4);
    expect(grainByte(look((l) => { setGrainStrength(l, 2); l.grain_size = 1; }))).toBe(0x80 | 0 << 3 | 2);
    expect(grainByte(look((l) => { setGrainStrength(l, 4); l.grain_size = 3; l.halation = 2; l.halation_radius = 3; })))
      .toBe(0x80 | 3 << 5 | 2 << 3 | 4);
    expect(grainByte(look((l) => { delete l.film_grain; l.halation = 1; l.halation_radius = 1; }))).toBe(0x88 | 1 << 5);
  });
  it('leaves out a radius when Halation is off (the row is hidden then)', () => {
    expect(grainByte(look((l) => { delete l.film_grain; delete l.halation; l.halation_radius = 2; }))).toBe(0);
  });

  const a = look((l) => { setGrainStrength(l, 4); l.grain_size = 3; l.halation = 3; l.halation_radius = 2; }, 0);
  const b = look((l) => { setGrainStrength(l, 1); l.grain_size = 1; }, 1);
  const c = look((l) => { setGrainStrength(l, 3); }, 2);
  const bank = bankOf(a, b, c), lb = profilesBin(bank, 41);

  it('v1 by default: version 1 and byte 18 zero, whatever the grain (firmware before v0.41-b6 needs that)', () => {
    const v1 = curvesBin(lb, bank);
    expect(v1[4]).toBe(1);
    for (let j = 0; j < 20; j++) expect(v1[32 + 20 * j + 18]).toBe(0);
  });
  it('v2: version 2, each film\'s G at entry byte 18, byte 19 zero, the CRC over it', () => {
    const v2 = curvesBin(lb, bank, true);
    expect(v2[4]).toBe(2);
    expect([0, 1, 2, 3].map((j) => v2[32 + 20 * j + 18])).toEqual([0x80 | 2 << 5 | 2 << 3 | 4, 0x80 | 0 << 3 | 1, 0, 0]);
    expect([0, 1, 2].map((j) => v2[32 + 20 * j + 19])).toEqual([0, 0, 0]);
    expect(readCurvesBin(v2).size).toBeGreaterThan(0);   // its own reader takes it (CRC, ranges)
  });
  it('LOOKS.BIN for v0.41-b6 is the v0.28 one (the films match their entries either way)', () => {
    expect(Buffer.from(lb).equals(Buffer.from(profilesBin(bank, 28)))).toBe(true);
  });
  it('Open… a v2 file puts the grain and radius back on the looks it was made for', () => {
    const v2 = curvesBin(lb, bank, true);
    const plain = (l: Look) => { const x = structuredClone(l); delete x.grain_strength; delete x.grain_size; delete x.halation_radius; return x; };
    const back = bankOf(plain(a), plain(b), plain(c));
    expect(applyCurvesBin(back, readCurvesBin(v2)).matched).toBe(3);
    expect([back[0][0]!.grain_strength, back[0][0]!.grain_size, back[0][0]!.halation_radius]).toEqual([4, 3, 2]);
    expect([back[0][1]!.grain_strength, back[0][1]!.grain_size]).toEqual([1, 1]);
    expect([back[0][2]!.grain_strength, back[0][2]!.grain_size, back[0][2]!.halation_radius]).toEqual([undefined, undefined, undefined]);
  });
  it('Open… a v1 file leaves the looks\' grain and radius as they are', () => {
    const back = bankOf(structuredClone(a));
    applyCurvesBin(back, readCurvesBin(curvesBin(profilesBin(back, 28), back)));
    expect([back[0][0]!.grain_strength, back[0][0]!.grain_size, back[0][0]!.halation_radius]).toEqual([4, 3, 2]);
  });
  it('refuses what the camera refuses: a G in a v1 file, a G without bit 7 or out of range', () => {
    const v2 = curvesBin(lb, bank, true);
    const asV1 = v2.slice(); asV1[4] = 1;                  // the version is outside the CRC
    expect(() => readCurvesBin(asV1)).toThrow(/unused bytes/);
    for (const g of [0x04, 0x86, 0x98]) {
      const bad = v2.slice(); bad[32 + 18] = g;
      new DataView(bad.buffer).setUint32(8, crc32of(bad), true);
      expect(() => readCurvesBin(bad)).toThrow(/grain/);
    }
  });
});

import { crc32 } from '../src/format';
const crc32of = (b: Uint8Array) => crc32(b.subarray(12));
