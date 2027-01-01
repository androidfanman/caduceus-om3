import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';
import { describe, expect, it } from 'vitest';
import { angleOf, chromaOf, renderColours, turn, type Rgb } from '../src/camcolour';
import { fromAdobeStandard, lrProfile, md5, tableBytes, toAdobeStandard } from '../src/lrprofile';
import { mixFromOld } from '../src/mixsteps';
import { blankLook, type Look } from '../src/pack';
import { FILMS, filmLook } from '../src/om3films';
import { renderLook } from '../src/preview';

const B85 = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-:+=^!/*?`\'|()[]{}@%$#';
const N = 32;
const one = (f: (l: Look) => void) => { const l = blankLook('colour', 'x'); f(l); return l; };
it('a film with Color Mix looks in Lightroom as in LookLab (#236)', () => {
  // Portra 400 as it was when Lightroom exported its profile (raw-profile-zero.tif, colors by research/sl-steps/calibration.py)
  const film = one((l) => {
    Object.assign(l.tone, { highlights: 2, shadows: -1, midtones: 2, whites: 5 });
    l.hue[1] = -2; l.hue[6] = -2; l.hue[11] = 1; l.light[0] = -5; l.light[10] = -3; l.sat[0] = 1;
    l.wb = { a_b: 2, g_m: 0 }; l.rgb = { r: [0, -1, 0, 2, 0], g: [0, 0, 1, 3, 0], b: [0, 1, 2, 5, 0] }; l.color_mix = mixFromOld([0, 0, 1, 0, -4, -3]);
  });
  const raw: Record<string, Rgb[]> = JSON.parse(readFileSync(new URL('../../research/sl-steps/data/calibration.json', import.meta.url), 'utf8')).raw;
  const srgb = (c: Rgb) => [[2.0341, -0.7274, -0.3067], [-0.2288, 1.2317, -0.0029], [-0.0086, -0.1533, 1.1619]]   // from ProPhoto RGB in light
    .map((m) => m[0] * c[0] + m[1] * c[1] + m[2] * c[2]).map((x) => (x <= 0.0031308 ? 12.92 * x : 1.055 * x ** (1 / 2.4) - 0.055)) as Rgb;
  const pairs = raw['standard-zero'].map((c, i) => [srgb(c), srgb(raw['profile-zero'][i])])
    .filter((p) => p.flat().every((x) => x > 0.02 && x < 0.98));
  const off = (l: Look) => pairs.reduce((t, [base, want]) => t
    + Math.hypot(...renderColours(l, fromAdobeStandard(Float32Array.from(base))).map((x, i) => x - want[i])), 0) / pairs.length;
  expect(pairs.length).toBeGreaterThan(150);
  expect(off(film)).toBeLessThan(0.0095);   // the profile is from before the new light curve and has the mix of firmware up to v0.42, the film the nearest new steps
  expect(off({ ...film, color_mix: undefined })).toBeGreaterThan(0.03);
});
/** What Lightroom's reader gets out of a profile: its table's bytes. */
function tableOf(xmp: string): { id: string; raw: Buffer } {
  const id = /crs:RGBTable="(\w+)"/.exec(xmp)![1], text = new RegExp(`crs:Table_${id}="([^"]*)"`).exec(xmp)![1];
  const s = text.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&amp;/g, '&');
  const out: number[] = [];
  for (let i = 0; i < s.length; i += 5) {
    const g = [...s.slice(i, i + 5)].map((c) => B85.indexOf(c)), x = g.reduce((t, v, k) => t + v * 85 ** k, 0);
    for (let k = 0; k < g.length - 1; k++) out.push(Math.floor(x / 256 ** k) % 256);
  }
  const b = Buffer.from(out), raw = inflateSync(b.subarray(4));
  expect(raw.length).toBe(b.readUInt32LE(0));
  return { id, raw };
}
/** Table colour at c, straight lines between the points. */
function look3d(raw: Buffer, c: Rgb): Rgb {
  const f = c.map((v) => v * (N - 1)), i = f.map((v) => Math.min(N - 2, Math.floor(v))), out: Rgb = [0, 0, 0];
  for (let k = 0; k < 8; k++) {
    const p = [0, 1, 2].map((a) => i[a] + ((k >> (2 - a)) & 1)), w = [0, 1, 2].reduce((t, a) => t * ((k >> (2 - a)) & 1 ? f[a] - i[a] : 1 - f[a] + i[a]), 1);
    for (let a = 0; a < 3; a++) out[a] += w * (((raw.readUInt16LE(16 + 2 * (((p[0] * N + p[1]) * N + p[2]) * 3 + a)) + Math.round((p[a] * 65535) / (N - 1))) & 0xffff) / 65535);
  }
  return out;
}
/** One colour after a look, as 0..1 values. */
const after = (l: Look, c: Rgb) => [...renderColours(l, Float32Array.from(c))] as Rgb;
const TEST: Rgb[] = [];
for (let r = 0.07; r < 1; r += 0.11) for (let g = 0.05; g < 1; g += 0.11) for (let b = 0.09; b < 1; b += 0.11) TEST.push([r, g, b]);

describe('the camera\'s order (film JPEGs, 2026-12-17)', () => {
  it('bends the RGB curves before the 12 colours: a colour turned grey by its Saturation has no tint of the curves', () => {
    const c: Rgb = [0.7, 0.35, 0.3], curved = one((l) => { l.rgb = { r: [0, 0, 6, 0, 0], g: [0, 0, 0, 0, 0], b: [0, 0, -6, 0, 0] }; });
    const grey = { ...curved, sat: new Array(12).fill(-5) };
    expect(chromaOf(after(grey, c)) / chromaOf(after(curved, c))).toBeLessThan(0.55);
    expect(Math.abs(turn(angleOf(after(grey, c)), angleOf(after(curved, c))))).toBeLessThan(4);
  });
  it('stops Cb and Cr at half the range: a strong cyan gets no brighter green', () => {
    const c: Rgb = [0.1, 0.92, 0.9], o = after(one((l) => { l.sat = new Array(12).fill(5); }), c);
    const free = 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2], cr = -0.5;
    expect(o[0]).toBe(0);
    expect(o[1]).toBeGreaterThan(0.9); expect(o[1]).toBeLessThanOrEqual(Math.min(1, free + 0.344136 * 0.5 - 0.714136 * cr));
  });
});

describe('Lightroom profile', () => {
  it('toAdobeStandard undoes fromAdobeStandard', () => {
    for (const c of TEST.filter((x) => Math.max(...x) - Math.min(...x) < 0.5)) {
      const back = toAdobeStandard([...fromAdobeStandard(Float32Array.from(c))] as Rgb), again = fromAdobeStandard(Float32Array.from(back)), to = fromAdobeStandard(Float32Array.from(c));
      again.forEach((v, i) => expect(Math.abs(v - to[i])).toBeLessThan(0.01));
    }
  });
  it('md5 is the standard one', () => {
    for (const n of [0, 3, 55, 56, 64, 1000]) { const b = new Uint8Array(n).map((_, i) => i * 7); expect(md5(b)).toBe(createHash('md5').update(b).digest('hex').toUpperCase()); }
  });
  it('holds a table Lightroom can read: header, id, colour space', async () => {
    const x = await lrProfile(one((l) => { l.name = 'A & B'; l.hue[1] = 2; })), { id, raw } = tableOf(x);
    expect([0, 4, 8, 12].map((o) => raw.readUInt32LE(o))).toEqual([1, 1, 3, N]);
    expect(raw.length).toBe(16 + N ** 3 * 6 + 28);
    expect([raw.readUInt32LE(raw.length - 28), raw.readUInt32LE(raw.length - 24)]).toEqual([0, 1]);
    expect(createHash('md5').update(raw).digest('hex').toUpperCase()).toBe(id);
    expect(x).toContain('crs:PresetType="Look"');
    expect(x).toContain('crs:CameraProfile="Adobe Standard"');
    expect(x).toContain('A &amp; B');
  });
  it('a look with everything at 0 is only the correction of Adobe Standard: small, greys stay near grey, white is white', () => {
    const b = Buffer.from(tableBytes(blankLook('colour', 'x'))), want = fromAdobeStandard(Float32Array.from(TEST.flat()));
    const off = TEST.flatMap((c, i) => look3d(b, c).map((v, k) => Math.abs(v - want[3 * i + k])));
    expect(off.reduce((t, v) => t + v, 0) / off.length).toBeLessThan(0.002);
    for (let v = 0; v <= 1; v += 0.1) { const g = fromAdobeStandard(Float32Array.from([v, v, v])); expect(Math.max(...g) - Math.min(...g)).toBeLessThan(0.015); expect(Math.abs(g[1] - v)).toBeLessThan(0.05); }
    fromAdobeStandard(Float32Array.from([1, 1, 1])).forEach((v) => expect(v).toBeGreaterThan(0.995));
  });
  it('the table is the camera model, for strong films', () => {
    for (const name of ['Velvia 50', 'Portra 400', 'Aerochrome']) {
      const l = filmLook(FILMS.find((f) => f.name === name)!), b = Buffer.from(tableBytes(l)), want = renderColours(l, fromAdobeStandard(Float32Array.from(TEST.flat())));
      const err = TEST.flatMap((c, i) => look3d(b, c).map((v, k) => Math.abs(v - want[3 * i + k])));
      expect(err.reduce((t, v) => t + v, 0) / err.length, name).toBeLessThan(0.006);
    }
  });
});

describe('the camera\'s colours', () => {
  const orange: Rgb = [0.75, 0.45, 0.25], at = (l: Look) => { const o = renderColours(l, Float32Array.from(orange)); return [o[0], o[1], o[2]] as Rgb; };
  const y = (c: Rgb) => 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2];
  it('Hue turns and Saturation scales a colour without changing its Y', () => {
    const h = at(one((l) => { l.hue[1] = 2; })), s = at(one((l) => { l.sat[1] = -3; }));
    expect(turn(angleOf(orange), angleOf(h))).toBeLessThan(-5);
    expect(chromaOf(s)).toBeLessThan(chromaOf(orange) * 0.8);
    for (const c of [h, s]) expect(y(c)).toBeCloseTo(y(orange), 3);
  });
  it('WB shift: A warms, G greens, and they undo each other', () => {
    const grey = (a_b: number, g_m: number) => [...renderColours(one((l) => { l.wb = { a_b, g_m }; }), Float32Array.from([0.5, 0.5, 0.5]))];
    const warm = grey(5, 0), green = grey(0, 5), back = renderColours(one((l) => { l.wb = { a_b: -5, g_m: 0 }; }), Float32Array.from(warm));
    expect(warm[0]).toBeGreaterThan(0.52); expect(warm[2]).toBeLessThan(0.48);
    expect(green[1]).toBeGreaterThan(green[0] + 0.03); expect(green[1]).toBeGreaterThan(green[2] + 0.03);
    back.forEach((v) => expect(Math.abs(v - 0.5)).toBeLessThan(0.01));
  });
  it('swaps channels, and makes black and white grey', () => {
    const s = at(one((l) => { l.swap = 1; })), g = at(one((l) => { l.swap = 6; }));
    [0.45, 0.75, 0.25].forEach((v, i) => expect(s[i]).toBeCloseTo(v, 2));
    expect(Math.max(...g) - Math.min(...g)).toBeLessThan(0.01);
  });
  it('greys are as in the preview', () => {
    const l = filmLook(FILMS.find((f) => f.name === 'Gold 200')!), n = 26;
    const src = { width: n, height: 1, data: new Uint8ClampedArray(Array.from({ length: n }, (_, i) => [10 * i, 10 * i, 10 * i, 255]).flat()) } as unknown as ImageData;
    const dst = { width: n, height: 1, data: new Uint8ClampedArray(4 * n) } as unknown as ImageData;
    renderLook(src, dst, { ...l, lens_correction: true, advice: { contrast: l.advice.contrast } }, { advice: true, camera: 'om3' });
    const out = renderColours(l, Float32Array.from(Array.from({ length: n }, (_, i) => Array(3).fill((10 * i) / 255)).flat()));
    for (let i = 0; i < n; i++) for (let c = 0; c < 3; c++) expect(Math.abs(out[3 * i + c] * 255 - dst.data[4 * i + c])).toBeLessThan(3);
  });
});
