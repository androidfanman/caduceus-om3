// The colors behind the H / S / L, Color Mix and split toning sliders are the preview's own.
import { describe, expect, it } from 'vitest';
import { angleOf, chromaOf } from '../src/camcolour';
import { yOf, type RGB } from '../src/lab';
import { blankProfile } from '../src/om3';
import type { Look } from '../src/pack';
import { renderLook } from '../src/preview';
import { balanceTrack, hslTrack, mixTrack, satAllTrack, tintTrack, trackCss } from '../src/slidertrack';

const look = (o: Partial<Look> = {}): Look => ({ ...blankProfile('x'), lens_correction: true, ...o });
const bytes = (c: RGB) => c.map((v) => Math.round(255 * v));
function preview(l: Look, c: RGB): number[] {
  const img = () => ({ width: 1, height: 1, data: new Uint8ClampedArray([...bytes(c), 255]) }) as unknown as ImageData, out = img();
  renderLook(img(), out, l, { advice: true, camera: 'om3' });
  return [...out.data.slice(0, 3)];
}
const near = (a: number[], b: number[]) => a.forEach((v, i) => expect(Math.abs(v - b[i])).toBeLessThanOrEqual(3));

describe('slider tracks', () => {
  it('H, S and L show what the preview makes of the color', () => {
    for (const key of ['hue', 'sat', 'light'] as const) for (let s = 0; s < 12; s++) {
      const track = hslTrack(look(), s, key);
      expect(track).toHaveLength(11);
      for (const v of [-5, -2, 3, 5]) near(bytes(track[v + 5]), preview(look({ [key]: Array.from({ length: 12 }, (_, i) => (i === s ? v : 0)) }), track[5]));
    }
  });
  it('a track keeps the color\'s other two values', () => {
    const l = look({ light: [3, ...new Array(11).fill(0)] });
    expect(hslTrack(l, 0, 'sat')[5]).toEqual(hslTrack(l, 0, 'light')[8]);
    expect(hslTrack(l, 0, 'sat')[5]).not.toEqual(hslTrack(look(), 0, 'sat')[5]);
  });
  it('S goes from pale to strong, L from dark to bright', () => {
    for (let s = 0; s < 12; s++) {
      const sat = hslTrack(look(), s, 'sat'), light = hslTrack(look(), s, 'light');
      expect(chromaOf(sat[10])).toBeGreaterThan(chromaOf(sat[0]));
      expect(yOf(...light[10])).toBeGreaterThan(yOf(...light[0]));
    }
    const all = satAllTrack(look());
    expect(new Set(all.slice(2).map((c) => Math.round(angleOf(c) / 20))).size).toBeGreaterThan(5);
  });
  it('Color Mix shows what the preview makes of red, green and blue', () => {
    const zero = [0, 0, 0, 0, 0, 0], other = [0, 0, 4, 0, 0, -3];
    for (const j of [0, 1, 2]) for (const k of [0, 1] as const) {
      const track = mixTrack(zero, j, k);
      expect(track).toHaveLength(21);
      for (const v of [-10, -4, 5, 10]) near(bytes(track[v + 10]), preview(look({ color_mix: zero.map((_, i) => (i === 2 * j + k ? v : 0)) }), track[10]));
    }
    for (const j of [0, 1, 2]) expect(chromaOf(mixTrack(zero, j, 1)[20])).toBeGreaterThan(chromaOf(mixTrack(zero, j, 1)[0]));
    expect(mixTrack(other, 0, 0)[10]).toEqual(mixTrack(other, 0, 1)[10]);
    expect(mixTrack(other, 0, 0)[10]).not.toEqual(mixTrack(zero, 0, 0)[10]);
  });
  it('the tints start gray and grow toward their color; Balance goes from one to the other', () => {
    const s = { sh_color: 6, sh: 5, hl_color: 1, hl: 5 }, sh = tintTrack(s, 'sh'), hl = tintTrack(s, 'hl'), bal = balanceTrack(s);
    expect(chromaOf(sh[0])).toBeLessThan(0.01);
    expect(chromaOf(sh[10])).toBeGreaterThan(chromaOf(sh[5]));
    expect(sh[10][2]).toBeGreaterThan(sh[10][0]);
    expect(hl[10][0]).toBeGreaterThan(hl[10][2]);
    expect(bal[0][2] - bal[0][0]).toBeGreaterThan(bal[10][2] - bal[10][0]);
    for (const c of balanceTrack(undefined)) expect(chromaOf(c)).toBeLessThan(0.01);
  });
  it('puts the stops under the thumb\'s center', () => {
    expect(trackCss([[0, 0, 0], [0.5, 0.5, 0.5], [1, 1, 1]], 16)).toBe('linear-gradient(90deg, rgb(0 0 0) calc(8.00px + 0.00%), rgb(128 128 128) calc(0.00px + 50.00%), rgb(255 255 255) calc(-8.00px + 100.00%))');
  });
});
