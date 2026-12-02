// OM-3 raw files: the camera's white balance by kelvin, the development and the camera's tone curve. Made-up data
// (the decoder itself was checked against the camera's own JPEGs of real files, which stay private).
import { describe, expect, it } from 'vitest';
import { developHalf, kelvinForWb, wbForKelvin, type OrfInfo } from '../src/orf';
import { rawToRgba, rawTone } from '../src/rawlook';

const info = (o: Partial<OrfInfo> = {}): OrfInfo => ({
  width: 8, height: 6, stripOffset: 0, stripBytes: 0, crop: { x: 2, y: 2, w: 4, h: 2 }, black: [100, 100, 100, 100], white: 1100,
  wb: [2, 1.5], wbPresets: [{ kelvin: 3000, wb: [1.3, 3.3] }, { kelvin: 5300, wb: [2.2, 1.75] }, { kelvin: 7500, wb: [2.6, 1.4] }],
  matrix: [1, 0, 0, 0, 1, 0, 0, 0, 1], orientation: 1, preview: null, model: 'OM-3', ...o,
});

describe('raw white balance', () => {
  it('gives the camera\'s own gains at its presets, between them by 1/K', () => {
    expect(wbForKelvin(info(), 5300)).toEqual([2.2, 1.75]);
    const mid = wbForKelvin(info(), 4000);
    expect(mid[0]).toBeGreaterThan(1.3); expect(mid[0]).toBeLessThan(2.2);
    expect(mid[1]).toBeLessThan(3.3); expect(mid[1]).toBeGreaterThan(1.75);
  });
  it('reads gains back as kelvin and tint (as the sliders show them)', () => {
    expect(kelvinForWb(info(), [2.2, 1.75])).toEqual({ kelvin: 5300, tint: 0 });
    const k = kelvinForWb(info(), wbForKelvin(info(), 4200));
    expect(Math.abs(k.kelvin - 4200)).toBeLessThanOrEqual(50);
    expect(kelvinForWb(info(), [2.2 * 1.1, 1.75 * 1.1]).tint).toBeGreaterThan(0);   // more red and blue: towards magenta
  });
});

describe('raw development', () => {
  it('takes off the black level, applies the gains, keeps the crop, half size', () => {
    const I = info(), raw = new Uint16Array(I.width * I.height).fill(100);
    // the crop's first RGGB block: R 600, G 300 / 300, B 400 (black 100, white 1100: 0.5, 0.2, 0.3 of the range)
    const at = (x: number, y: number, v: number) => { raw[y * I.width + x] = v; };
    at(2, 2, 600); at(3, 2, 300); at(2, 3, 300); at(3, 3, 400);
    const d = developHalf(raw, I, [2, 1.5]);
    expect([d.w, d.h]).toEqual([2, 1]);
    expect(Array.from(d.rgb.slice(0, 3)).map((x) => +x.toFixed(4))).toEqual([1, 0.2, 0.45]);
  });
  it('turns the picture upright from its orientation', () => {
    const I = info({ orientation: 6 }), d = developHalf(new Uint16Array(48).fill(100), I, [1, 1]);
    expect([d.w, d.h]).toEqual([1, 2]);
  });
});

describe('the camera\'s tone curve', () => {
  it('runs from black to white, never down', () => {
    expect(rawTone(0)).toBe(0);
    expect(rawTone(2)).toBe(1);
    let last = 0;
    for (let x = 0; x <= 1.3; x += 0.001) { const y = rawTone(x); expect(y).toBeGreaterThanOrEqual(last - 1e-6); last = y; }
  });
  it('a grey stays grey, a colour keeps its hue', () => {
    const o = rawToRgba(new Float32Array([0.18, 0.18, 0.18, 0.3, 0.1, 0.05]), 2, 1);
    expect(o[0]).toBe(o[1]); expect(o[1]).toBe(o[2]);
    expect(o[4]).toBeGreaterThan(o[5]); expect(o[5]).toBeGreaterThan(o[6]);
  });
});
