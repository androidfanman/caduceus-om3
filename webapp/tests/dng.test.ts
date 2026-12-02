// DNG raw files: the lossless JPEG decoder, the DNG reader and the white balance / colour maths. Made-up data (the
// reader was checked on real DxO PureRAW DNGs against the camera's .ORF of the same shots, which stay private).
import { describe, expect, it } from 'vitest';
import { camToSrgb, decodeDng, planckXy, readDng, type DngInfo } from '../src/dng';
import { decodeLjpeg } from '../src/ljpeg';
import { rawHead, rawOpen, searchKelvin } from '../src/rawfile';

// ---------------------------------------------------------------- a small lossless JPEG encoder (predictor 1)
// Huffman lengths for ssss 0..16: three 2-bit codes, then one code each of 3..15 bits and a 16-bit one, so long codes
// (past the decoder's 9-bit table) are used too.
const BITS = [0, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
const VALS = Array.from({ length: 17 }, (_, i) => i);
function codes(): { code: number; len: number }[] {
  const out: { code: number; len: number }[] = [];
  let code = 0, k = 0;
  for (let l = 1; l <= 16; l++) { for (let i = 0; i < BITS[l - 1]; i++) out[VALS[k++]] = { code: code++, len: l }; code <<= 1; }
  return out;
}
function encodeLjpeg(samples: number[], w: number, h: number, nc: number): Uint8Array {
  const tab = codes(), bytes: number[] = [];
  let acc = 0, n = 0;
  const put = (v: number, len: number) => {
    for (let i = len - 1; i >= 0; i--) {
      acc = (acc << 1) | ((v >> i) & 1); n++;
      if (n === 8) { bytes.push(acc); if (acc === 0xff) bytes.push(0); acc = 0; n = 0; }
    }
  };
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) for (let c = 0; c < nc; c++) {
    const i = (y * w + x) * nc + c;
    const pred = y === 0 && x === 0 ? 32768 : y === 0 ? samples[i - nc] : x === 0 ? samples[i - w * nc] : samples[i - nc];
    let d = (samples[i] - pred) & 0xffff; if (d >= 32768) d -= 65536;
    const ssss = d === -32768 ? 16 : d === 0 ? 0 : 32 - Math.clz32(Math.abs(d));
    put(tab[ssss].code, tab[ssss].len);
    if (ssss && ssss < 16) put(d < 0 ? d + (1 << ssss) - 1 : d, ssss);
  }
  if (n) put(0xff, 8 - n);   // pad with 1 bits
  const dht = [0xff, 0xc4, 0, 19 + 17, 0x00, ...BITS, ...VALS];
  const sof = [0xff, 0xc3, 0, 8 + 3 * nc, 16, h >> 8, h & 255, w >> 8, w & 255, nc, ...Array.from({ length: nc }, (_, c) => [c, 0x11, 0]).flat()];
  const sos = [0xff, 0xda, 0, 6 + 2 * nc, nc, ...Array.from({ length: nc }, (_, c) => [c, 0x00]).flat(), 1, 0, 0];
  return new Uint8Array([0xff, 0xd8, ...dht, ...sof, ...sos, ...bytes, 0xff, 0xd9]);
}

describe('lossless JPEG', () => {
  it('decodes what was encoded, every size of difference included', () => {
    const w = 7, h = 5, nc = 3, s: number[] = [];
    for (let i = 0; i < w * h * nc; i++) s.push((i * 7919 + (i % 3) * 30000) % 65536);
    s[4] = 0; s[5] = 65535; s[8] = 32768 + 1; s[20] = s[17];   // big jumps both ways, and no change
    const j = decodeLjpeg(encodeLjpeg(s, w, h, nc));
    expect([j.width, j.height, j.comps]).toEqual([w, h, nc]);
    expect(Array.from(j.data)).toEqual(s);
  });
  it('refuses a lossy JPEG', () => {
    expect(() => decodeLjpeg(new Uint8Array([0xff, 0xd8, 0xff, 0xc0, 0, 11, 8, 0, 1, 0, 1, 1, 1, 0x11, 0]))).toThrow(/not lossless/);
  });
});

// ---------------------------------------------------------------- a small DNG builder (little-endian TIFF)
type Tag = [number, number, number[]];   // tag, type (3 short, 4 long, 5 rational, 10 srational), values
function tiff(dirs: Tag[][], data: Uint8Array[]): ArrayBuffer {
  // layout: header, data blocks, then each directory with its out-of-line values; SubIFD (330) values and
  // StripOffsets / TileOffsets (273 / 324) given as -1 - index are filled in
  const size: Record<number, number> = { 1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 10: 8 };
  const dataAt: number[] = []; let p = 8;
  for (const d of data) { dataAt.push(p); p += d.length + (d.length & 1); }
  const dirAt: number[] = [];
  for (const d of dirs) { dirAt.push(p); p += 2 + 12 * d.length + 4; for (const [, t, v] of d) { const n = size[t] * v.length; if (n > 4) p += n + (n & 1); } }
  const buf = new ArrayBuffer(p), v = new DataView(buf), u8 = new Uint8Array(buf);
  v.setUint16(0, 0x4949); v.setUint16(2, 42, true); v.setUint32(4, dirAt[0], true);
  data.forEach((d, i) => u8.set(d, dataAt[i]));
  dirs.forEach((d, di) => {
    let o = dirAt[di], ext = o + 2 + 12 * d.length + 4;
    v.setUint16(o, d.length, true);
    for (const [tag, t, vals0] of [...d].sort((a, b) => a[0] - b[0])) {
      const vals = vals0.map((x) => (tag === 330 && x < 0 ? dirAt[-1 - x] : (tag === 273 || tag === 324) && x < 0 ? dataAt[-1 - x] : x));
      const n = size[t] * vals.length, e = o + 2;
      v.setUint16(e, tag, true); v.setUint16(e + 2, t, true); v.setUint32(e + 4, vals.length, true);
      let at = e + 8;
      if (n > 4) { v.setUint32(e + 8, ext, true); at = ext; ext += n + (n & 1); }
      vals.forEach((x, i) => {
        if (t === 3) v.setUint16(at + 2 * i, x, true);
        else if (t === 4) v.setUint32(at + 4 * i, x, true);
        else if (t === 1 || t === 2) v.setUint8(at + i, x);
        else { v.setInt32(at + 8 * i, Math.round(x * 10000), true); v.setInt32(at + 8 * i + 4, 10000, true); }
      });
      o += 12;
    }
  });
  return buf;
}
const CM1 = [1.3, -0.6, 0.05, -0.35, 1.25, 0.1, -0.02, 0.08, 0.6], CM2 = [1.1, -0.45, -0.1, -0.3, 1.15, 0.2, -0.05, 0.12, 0.5];
const top = (extra: Tag[] = []): Tag[] => [
  [254, 4, [1]], [256, 4, [8]], [257, 4, [6]], [50706, 1, [1, 4, 0, 0]], [50721, 10, CM1], [50722, 10, CM2],
  [50778, 3, [17]], [50779, 3, [21]], [50728, 5, [0.5, 1, 0.4]], [274, 3, [1]], ...extra];
/** A Bayer DNG (RGGB, 8 x 6, uncompressed 16-bit, black 100), its raw in IFD0. */
function cfaDng(px: (x: number, y: number) => number, orientation = 1): ArrayBuffer {
  const W = 8, H = 6, d = new Uint8Array(W * H * 2), dv = new DataView(d.buffer);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) dv.setUint16(2 * (y * W + x), px(x, y), true);
  return tiff([[
    [254, 4, [0]], [256, 4, [W]], [257, 4, [H]], [258, 3, [16]], [259, 3, [1]], [262, 3, [32803]], [277, 3, [1]],
    [273, 4, [-1]], [278, 4, [H]], [279, 4, [d.length]], [33421, 3, [2, 2]], [33422, 1, [0, 1, 1, 2]], [50714, 4, [100]],
    [50717, 4, [4100]], [50706, 1, [1, 4, 0, 0]], [50721, 10, CM1], [50722, 10, CM2], [50778, 3, [17]], [50779, 3, [21]],
    [50728, 5, [0.5, 1, 0.4]], [274, 3, [orientation]], [50719, 4, [2, 2]], [50720, 4, [4, 4]],
  ]], [d]);
}
/** A DxO-style DNG: a small preview in IFD0, the raw in a SubIFD as Linear Raw, one lossless JPEG tile. */
function linearDng(samples: number[], w: number, h: number, comp = 7): ArrayBuffer {
  const tile = encodeLjpeg(samples, w, h, 3);
  return tiff([
    top([[330, 4, [-2]]]),
    [[254, 4, [0]], [256, 4, [w]], [257, 4, [h]], [258, 3, [16, 16, 16]], [259, 3, [comp]], [262, 3, [34892]], [277, 3, [3]],
      [322, 4, [w]], [323, 4, [h]], [324, 4, [-1]], [325, 4, [tile.length]], [50717, 4, [60000]]],
  ], [tile]);
}

describe('DNG reader', () => {
  it('reads a Bayer DNG: levels, crop on whole blocks, as-shot white balance, at half size', () => {
    const buf = cfaDng((x, y) => 100 + ((y & 1) === 0 ? ((x & 1) === 0 ? 1000 : 2000) : (x & 1) === 0 ? 2200 : 3000));
    const info = readDng(buf) as DngInfo;
    expect(info.cfa).toEqual([0, 1, 1, 2]);
    expect(info.crop).toEqual({ x: 2, y: 2, w: 4, h: 4 });
    expect(info.black).toEqual([100, 100, 100]); expect(info.white).toBe(4100);
    const d = decodeDng(buf, info);
    expect([d.w, d.h]).toEqual([2, 2]);
    expect(Array.from(d.cam.slice(0, 3))).toEqual([1100, 2200, 3100]);   // red, the two greens averaged, blue
    const h = rawHead(buf, 'a.dng');
    if ('why' in h) throw new Error(h.why);
    expect(h.asShot[0]).toBeCloseTo(2, 3); expect(h.asShot[1]).toBeCloseTo(2.5, 3);
  });
  it('reads a Linear Raw DNG in a SubIFD (DxO PureRAW\'s kind), lossless JPEG', () => {
    const w = 4, h = 4, s: number[] = [];
    for (let i = 0; i < w * h; i++) s.push(6000, 12000, 30000);
    const r = rawOpen(linearDng(s, w, h), 'x.dng'), out = r.develop([1, 1]);
    expect([out.w, out.h]).toEqual([4, 4]);   // small enough to keep whole
    // no white balance and the camera colours (0.1, 0.2, 0.5) through the matrix: finite, green the brightest-ish
    expect(out.rgb.every((v) => Number.isFinite(v))).toBe(true);
  });
  it('sends a JPEG XL DNG to its preview, with the reason', () => {
    const buf = linearDng([0, 0, 0], 1, 1, 52546), h = rawHead(buf, 'lr.dng');
    expect('why' in h && h.why).toMatch(/JPEG XL/);
    expect(() => rawOpen(buf, 'lr.dng')).toThrow(/JPEG XL/);
  });
  it('turns the picture upright', () => {
    const r = rawOpen(cfaDng(() => 500, 6), 'p.dng'), out = r.develop(r.asShot);
    expect([out.w, out.h]).toEqual([2, 2]);
    const r2 = rawOpen(cfaDng((x) => (x < 4 ? 500 : 900), 6), 'p.dng'), o2 = r2.develop([1, 1]);
    // turned a quarter clockwise: the bright right half becomes the bottom row
    expect(o2.rgb[1]).toBeLessThan(o2.rgb[(1 * 2 + 0) * 3 + 1]);
  });
});

describe('DNG white balance and colour', () => {
  const info = { cms: [{ kelvin: 2856, m: CM1 }, { kelvin: 6504, m: CM2 }] };
  it('keeps white white through the colour matrix', () => {
    const M = camToSrgb(info, 5000), out = [0, 1, 2].map((i) => M[3 * i] + M[3 * i + 1] + M[3 * i + 2]);
    for (const v of out) expect(v).toBeCloseTo(1, 6);
  });
  it('reads its own kelvin back (the sliders round trip)', () => {
    const buf = cfaDng(() => 500), h = rawHead(buf, 'a.dng');
    if ('why' in h) throw new Error(h.why);
    for (const k of [2800, 4000, 5500, 7500]) {
      const back = h.kelvinForWb(h.wbForKelvin(k));
      expect(Math.abs(back.kelvin - k)).toBeLessThanOrEqual(100); expect(Math.abs(back.tint)).toBeLessThanOrEqual(1);
    }
    expect(h.wbForKelvin(3000)[1]).toBeGreaterThan(h.wbForKelvin(7000)[1]);   // warmer light: more blue gain
    expect(searchKelvin(h.wbForKelvin, [h.wbForKelvin(5000)[0] * 1.1, h.wbForKelvin(5000)[1] * 1.1]).tint).toBeGreaterThan(0);
  });
  it('puts the black-body white points where they belong', () => {
    const [x, y] = planckXy(6504);
    expect(x).toBeCloseTo(0.3135, 3); expect(y).toBeCloseTo(0.3237, 3);
    expect(planckXy(2856)[0]).toBeCloseTo(0.4476, 2);   // Illuminant A (the fit is within 0.001)
  });
});
