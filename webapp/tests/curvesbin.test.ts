import { describe, expect, it } from 'vitest';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { curvesBin, readCurvesBin } from '../src/curvesbin';
import { filmLook, type Film } from '../src/om3films';
import { mixForOld, mixFromOld, oldMixMatrix } from '../src/mixsteps';
import { crc32 } from '../src/format';
import frozen from './camerafilms-v0295.fixture.json';
import { emptyBank, profilesBin, PER } from '../src/om3';

// CURVES.BIN v1 (docs/FORMATS.md on try/v0.30, card/mkcurves.py): the standard 20 with their curves + mix, made against
// the camera's 20 as released in v0.29.5's LOOKS.BIN; sha256 and Portra 400's entry from the RGB Curves session's
// reference build (mkcurves.py, 2026-11-15).
// The 20 as they were then (frozen in the fixture): the films themselves have changed since (owner's settings, 2026-12-13).
const CAMERA_FILMS = (frozen.films as unknown as Film[]).map((f) => ({ ...f, color_mix: mixFromOld(f.mix) }));
const bank = emptyBank();
CAMERA_FILMS.forEach((f, i) => { bank[Math.floor(i / PER)][i % PER] = filmLook(f); });
const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');

describe('CURVES.BIN', () => {
  const looks = profilesBin(bank, 28), curves = curvesBin(looks, bank);
  it('goes with a LOOKS.BIN equal to v0.29.5\'s (the camera\'s built-in films)', () => {
    expect(hex(looks)).toBe(hex(new Uint8Array(readFileSync(new URL('../../releases/v0.29.5/LOOKS.BIN', import.meta.url)))));
  });
  it('matches the reference build byte for byte', () => {
    expect(curves.length).toBe(432);
    expect(hex(curves.subarray(0, 8))).toBe(hex(new Uint8Array([0x4f, 0x4d, 0x33, 0x4b, 1, 0, 0xb0, 1])));
    expect(hex(curves.subarray(32, 52))).toBe('1c8fb44b' + '00f0000000001201' + '0000ffffff00' + '0000');
    // The Color Mix was converted to the new steps and back: near the reference's numbers, which then go in for the check sum
    const ref = curves.slice(), dv = new DataView(ref.buffer);
    CAMERA_FILMS.forEach((f, j) => {
      const now = oldMixMatrix([...new Int8Array(ref.slice(44 + 20 * j, 50 + 20 * j))]).flat(), old = f.mix ?? [0, 0, 0, 0, 0, 0];
      oldMixMatrix(old).flat().forEach((x, i) => expect(Math.abs(x - now[i]), f.name).toBeLessThan(0.05));
      old.forEach((x, i) => dv.setInt8(44 + 20 * j + i, x));
    });
    dv.setUint32(8, crc32(ref.subarray(12)), true);
    expect(createHash('sha256').update(ref).digest('hex')).toBe('4c009f9c0e2f62f00bf5eb994b13c031ce34d3f2f2f7526d5d563ba8ac352291');
  });
  it('v3 (firmware v0.43) keeps every Color Mix value, v2 the nearest of the older steps', () => {
    const b3 = emptyBank(); b3[0][0] = filmLook(CAMERA_FILMS[0]); b3[0][0]!.color_mix = [10, -10, 8, -9, 0, 10];
    const lb = profilesBin(b3, 28), c3 = curvesBin(lb, b3, true, true, true), c2 = curvesBin(lb, b3, true, true);
    const only = (b: Uint8Array) => [...readCurvesBin(b).values()][0].mix;
    expect([c3[4], c2[4]]).toEqual([3, 2]);
    expect(only(c3)).toEqual([10, -10, 8, -9, 0, 10]);
    expect([...new Int8Array(c2.slice(44, 50))]).toEqual(mixForOld([10, -10, 8, -9, 0, 10]).mix);
    const bad = c3.slice(); bad[44] = 11; new DataView(bad.buffer).setUint32(8, crc32(bad.subarray(12)), true);
    expect(() => readCurvesBin(bad)).toThrow(/out of range/);
  });
  it('gives a look without curves or mix zero values, still with its check', () => {
    const b2 = emptyBank(); b2[0][0] = filmLook(CAMERA_FILMS[7]);       // Kodachrome 64: mix only
    delete b2[0][0]!.color_mix;
    const lb = profilesBin(b2, 28), c = curvesBin(lb, b2);
    expect(hex(c.subarray(36, 52))).toBe('00'.repeat(16));
    expect(c.subarray(32, 36).some((x) => x)).toBe(true);
  });
});
