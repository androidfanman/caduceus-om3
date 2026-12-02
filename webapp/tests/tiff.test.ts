// TIFF photos for "Your photos". The pictures here are made up in the test (gradients), plus one 48 x 40 gradient
// saved by libtiff with LZW and the predictor (tests/tiff-lzw.fixture.tif, made with Pillow).
import { readFileSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
import { describe, expect, it } from 'vitest';
import { decodeTiff, isTiff, TiffError } from '../src/tiff';

interface Tiff {
  w: number; h: number; spp: number; bits: 8 | 16; photo?: number;
  comp?: 1 | 8 | 32773; pred?: 1 | 2; planar?: 1 | 2; tile?: number; be?: boolean;
  orientation?: number; icc?: Uint8Array; sampleFormat?: number; compTag?: number; colormap?: number[];
  thumbFirst?: boolean;
}
/** Writes a TIFF of `px` (samples in order: chunky, row by row). */
function makeTiff(t: Tiff, px: number[]): Uint8Array {
  const le = !t.be, B = t.bits / 8, planar = t.planar ?? 1, comp = t.comp ?? 1, pred = t.pred ?? 1;
  const bw = t.tile ?? t.w, bh = t.tile ?? t.h, across = Math.ceil(t.w / bw), down = Math.ceil(t.h / bh);
  const planes = planar === 2 ? t.spp : 1, sppB = planar === 2 ? 1 : t.spp;
  const blocks: Uint8Array[] = [];
  for (let p = 0; p < planes; p++) for (let by = 0; by < down; by++) for (let bx = 0; bx < across; bx++) {
    const vals: number[] = [];
    for (let r = 0; r < bh; r++) {
      const row: number[] = [];
      for (let c = 0; c < bw; c++) for (let s = 0; s < sppB; s++) {
        const x = bx * bw + c, y = by * bh + r, ch = planar === 2 ? p : s;
        row.push(x < t.w && y < t.h ? px[(y * t.w + x) * t.spp + ch] : 0);
      }
      if (pred === 2) for (let i = row.length - 1; i >= sppB; i--) row[i] = (row[i] - row[i - sppB]) & ((1 << t.bits) - 1);
      if (t.tile === undefined && by * bh + r >= t.h) break;
      vals.push(...row);
    }
    const raw = new Uint8Array(vals.length * B);
    vals.forEach((v, i) => { if (B === 1) raw[i] = v; else if (le) { raw[2 * i] = v & 255; raw[2 * i + 1] = v >> 8; } else { raw[2 * i] = v >> 8; raw[2 * i + 1] = v & 255; } });
    blocks.push(comp === 8 ? new Uint8Array(deflateSync(raw)) : comp === 32773 ? packBits(raw) : raw);
  }
  // layout: header, [thumb IFD], data, extra values, main IFD
  const out: number[] = [];
  const u16 = (v: number) => (le ? [v & 255, v >> 8] : [v >> 8, v & 255]);
  const u32 = (v: number) => (le ? [v & 255, (v >> 8) & 255, (v >> 16) & 255, v >>> 24] : [v >>> 24, (v >> 16) & 255, (v >> 8) & 255, v & 255]);
  out.push(...(le ? [0x49, 0x49] : [0x4d, 0x4d]), ...u16(42), 0, 0, 0, 0);
  const put = (b: ArrayLike<number>) => { const at = out.length; for (let i = 0; i < b.length; i++) out.push(b[i]); if (out.length & 1) out.push(0); return at; };
  const offs = blocks.map((b) => put(b));
  type E = [number, number, number[]];   // tag, type, values
  const ifd = (es: E[], next: number) => {
    es.sort((a, b) => a[0] - b[0]);
    const extra = es.map(([, type, vs]) => { const sz = (type === 3 ? 2 : type === 7 || type === 1 ? 1 : 4) * vs.length; if (sz <= 4) return -1;
      return put(type === 3 ? vs.flatMap(u16) : type === 7 || type === 1 ? vs : vs.flatMap(u32)); });
    const at = out.length;
    out.push(...u16(es.length));
    es.forEach(([tag, type, vs], j) => {
      out.push(...u16(tag), ...u16(type), ...u32(vs.length));
      if (extra[j] >= 0) out.push(...u32(extra[j]));
      else { const b = type === 3 ? vs.flatMap(u16) : type === 7 || type === 1 ? vs : vs.flatMap(u32); out.push(...b, ...new Array(4 - b.length).fill(0)); }
    });
    out.push(...u32(next));
    return at;
  };
  const es: E[] = [[256, 4, [t.w]], [257, 4, [t.h]], [258, 3, new Array(t.spp).fill(t.bits)], [259, 3, [t.compTag ?? comp]],
    [262, 3, [t.photo ?? (t.spp >= 3 ? 2 : 1)]], [277, 3, [t.spp]], [284, 3, [planar]], [317, 3, [pred]]];
  if (t.tile) es.push([322, 4, [bw]], [323, 4, [bh]], [324, 4, offs], [325, 4, blocks.map((b) => b.length)]);
  else es.push([273, 4, offs], [278, 4, [bh]], [279, 4, blocks.map((b) => b.length)]);
  if (t.orientation) es.push([274, 3, [t.orientation]]);
  if (t.sampleFormat) es.push([339, 3, new Array(t.spp).fill(t.sampleFormat)]);
  if (t.icc) es.push([34675, 7, [...t.icc]]);
  if (t.colormap) es.push([320, 3, t.colormap]);
  const fix = (at: number) => { const b = u32(at); for (let i = 0; i < 4; i++) out[4 + i] = b[i]; };
  if (t.thumbFirst) {
    const thumb = put([255, 0, 0]);   // a 1 x 1 red preview before the real picture
    const main = ifd(es, 0);
    fix(ifd([[256, 4, [1]], [257, 4, [1]], [258, 3, [8, 8, 8]], [262, 3, [2]], [273, 4, [thumb]], [277, 3, [3]], [278, 4, [1]], [279, 4, [3]]], main));
  } else fix(ifd(es, 0));
  return Uint8Array.from(out);
}
function packBits(b: Uint8Array): Uint8Array {   // literal runs only, plus one repeat run when bytes repeat
  const out: number[] = [];
  let i = 0;
  while (i < b.length) {
    let r = 1; while (i + r < b.length && b[i + r] === b[i] && r < 128) r++;
    if (r >= 3) { out.push(257 - r, b[i]); i += r; continue; }
    const n = Math.min(128, b.length - i); let k = 0;
    while (k < n && !(i + k + 2 < b.length && b[i + k] === b[i + k + 1] && b[i + k] === b[i + k + 2])) k++;
    const m = Math.max(1, k); out.push(m - 1, ...b.subarray(i, i + m)); i += m;
  }
  return Uint8Array.from(out);
}
/** A gradient: 3 samples per pixel, max = 255 or 65535. */
const grad = (w: number, h: number, max: number, spp = 3) => {
  const px: number[] = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) for (let s = 0; s < spp; s++) px.push(Math.round(((x * 7 + y * 13 + s * 50) % 97) / 96 * max));
  return px;
};
const rgbOf = (d: Uint8ClampedArray, i: number) => [d[4 * i], d[4 * i + 1], d[4 * i + 2]];
const to8 = (v: number) => Math.round(v / 257);

describe('TIFF photos', () => {
  it('knows a TIFF by its first bytes', () => {
    expect(isTiff(Uint8Array.from([0x49, 0x49, 42, 0]))).toBe(true);
    expect(isTiff(Uint8Array.from([0x4d, 0x4d, 0, 42]))).toBe(true);
    expect(isTiff(Uint8Array.from([0xff, 0xd8, 0xff, 0xe0]))).toBe(false);   // a JPEG
  });
  it('reads an 8-bit RGB TIFF without compression', async () => {
    const px = grad(9, 5, 255), img = await decodeTiff(makeTiff({ w: 9, h: 5, spp: 3, bits: 8 }, px));
    expect([img.width, img.height]).toEqual([9, 5]);
    for (let i = 0; i < 45; i++) expect(rgbOf(img.data, i)).toEqual(px.slice(3 * i, 3 * i + 3));
  });
  it('reads a 16-bit big-endian TIFF', async () => {
    const px = grad(7, 4, 65535), img = await decodeTiff(makeTiff({ w: 7, h: 4, spp: 3, bits: 16, be: true }, px));
    for (let i = 0; i < 28; i++) expect(rgbOf(img.data, i)).toEqual(px.slice(3 * i, 3 * i + 3).map(to8));
  });
  it('reads LZW with the predictor (a file saved by libtiff)', async () => {
    const img = await decodeTiff(readFileSync(new URL('./tiff-lzw.fixture.tif', import.meta.url)));
    expect([img.width, img.height]).toEqual([48, 40]);
    for (let y = 0; y < 40; y++) for (let x = 0; x < 48; x++)
      expect(rgbOf(img.data, y * 48 + x)).toEqual([(x * 5 + y * 3) % 256, (x * x + y * 7) % 256, (x * y * 3 + 11) % 256]);
  });
  it('reads Deflate (ZIP) with the predictor, 16-bit', async () => {
    const px = grad(11, 6, 65535), img = await decodeTiff(makeTiff({ w: 11, h: 6, spp: 3, bits: 16, comp: 8, pred: 2 }, px));
    for (let i = 0; i < 66; i++) expect(rgbOf(img.data, i)).toEqual(px.slice(3 * i, 3 * i + 3).map(to8));
  });
  it('reads PackBits greyscale', async () => {
    const px = [0, 0, 0, 0, 10, 20, 30, 40, 255, 255, 255, 128];
    const img = await decodeTiff(makeTiff({ w: 4, h: 3, spp: 1, bits: 8, comp: 32773 }, px));
    px.forEach((v, i) => expect(rgbOf(img.data, i)).toEqual([v, v, v]));
  });
  it('reads tiles and separate colour planes, and ignores alpha', async () => {
    const px = grad(10, 7, 255, 4), img = await decodeTiff(makeTiff({ w: 10, h: 7, spp: 4, bits: 8, planar: 2, tile: 16 }, px));
    expect([img.width, img.height]).toEqual([10, 7]);
    for (let i = 0; i < 70; i++) expect(rgbOf(img.data, i)).toEqual(px.slice(4 * i, 4 * i + 3));
  });
  it('reads a palette TIFF', async () => {
    const n = 256, map = new Array(3 * n).fill(0);
    map[1] = 65535; map[n + 2] = 65535; map[2 * n + 3] = 65535;   // 1 red, 2 green, 3 blue
    const img = await decodeTiff(makeTiff({ w: 3, h: 1, spp: 1, bits: 8, photo: 3, colormap: map }, [1, 2, 3]));
    expect([0, 1, 2].map((i) => rgbOf(img.data, i))).toEqual([[255, 0, 0], [0, 255, 0], [0, 0, 255]]);
  });
  it('takes the largest picture when a small preview comes first', async () => {
    const img = await decodeTiff(makeTiff({ w: 6, h: 4, spp: 3, bits: 8, thumbFirst: true }, grad(6, 4, 255)));
    expect([img.width, img.height]).toEqual([6, 4]);
  });
  it('turns the picture upright from its Orientation tag', async () => {
    const px = grad(5, 3, 255), img = await decodeTiff(makeTiff({ w: 5, h: 3, spp: 3, bits: 8, orientation: 6 }, px));   // 90° clockwise
    expect([img.width, img.height]).toEqual([3, 5]);
    expect(rgbOf(img.data, 2)).toEqual(px.slice(0, 3));                  // the top-left pixel ends at the top right
    expect(rgbOf(img.data, 4 * 3 + 2)).toEqual(px.slice(3 * 4, 3 * 4 + 3));   // the top-right pixel ends at the bottom right
  });
  it('reads big pictures smaller, averaging each block of pixels', async () => {
    const px = [0, 0, 0, 100, 100, 100, 50, 50, 50, 250, 250, 250, 10, 20, 30, 30, 40, 50, 70, 80, 90, 90, 100, 110];
    const img = await decodeTiff(makeTiff({ w: 4, h: 2, spp: 3, bits: 8 }, px), { maxSide: 2 });
    expect([img.width, img.height]).toEqual([2, 1]);
    expect(rgbOf(img.data, 0)).toEqual([Math.round((0 + 100 + 10 + 30) / 4), Math.round((0 + 100 + 20 + 40) / 4), Math.round((0 + 100 + 30 + 50) / 4)]);
    expect(rgbOf(img.data, 1)).toEqual([Math.round((50 + 250 + 70 + 90) / 4), Math.round((50 + 250 + 80 + 100) / 4), Math.round((50 + 250 + 90 + 110) / 4)]);
  });
  it('converts an Adobe RGB picture to sRGB', async () => {
    const img = await decodeTiff(makeTiff({ w: 2, h: 1, spp: 3, bits: 8, icc: adobeRgbProfile() }, [200, 60, 50, 128, 128, 128]));
    expect(img.profile).toBe('Adobe RGB (1998)'); expect(img.converted).toBe(true);
    // expected from the published Adobe RGB and sRGB matrices (D65): a red gets redder, a grey stays grey
    const [r, g, b] = rgbOf(img.data, 0);
    expect(Math.abs(r - 231)).toBeLessThanOrEqual(2); expect(Math.abs(g - 57)).toBeLessThanOrEqual(2); expect(Math.abs(b - 46)).toBeLessThanOrEqual(2);
    const grey = rgbOf(img.data, 1); expect(Math.max(...grey) - Math.min(...grey)).toBeLessThanOrEqual(1); expect(Math.abs(grey[0] - 128)).toBeLessThanOrEqual(2);
  });
  it('says why it can\'t read JPEG-in-TIFF, BigTIFF and floating-point files', async () => {
    await expect(decodeTiff(makeTiff({ w: 2, h: 1, spp: 3, bits: 8, compTag: 7 }, grad(2, 1, 255)))).rejects.toThrow(/JPEG compression/);
    await expect(decodeTiff(Uint8Array.from([0x49, 0x49, 43, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))).rejects.toThrow(/BigTIFF/);
    await expect(decodeTiff(makeTiff({ w: 1, h: 1, spp: 3, bits: 8, sampleFormat: 3 }, [0, 0, 0]))).rejects.toBeInstanceOf(TiffError);
  });
});

/** A minimal Adobe RGB (1998) ICC profile: its D50 colorants and gamma 563/256. */
function adobeRgbProfile(): Uint8Array {
  const tags: [string, number[]][] = [];
  const s15 = (v: number) => { const x = Math.round(v * 65536) >>> 0; return [x >>> 24, (x >> 16) & 255, (x >> 8) & 255, x & 255]; };
  const xyz = (a: number, b: number, c: number) => [...'XYZ '].map((ch) => ch.charCodeAt(0)).concat([0, 0, 0, 0], s15(a), s15(b), s15(c));
  const curv = [...'curv'].map((ch) => ch.charCodeAt(0)).concat([0, 0, 0, 0, 0, 0, 0, 1, 2, 51, 0, 0]);   // gamma 563/256
  const name = 'Adobe RGB (1998)';
  const desc = [...'desc'].map((ch) => ch.charCodeAt(0)).concat([0, 0, 0, 0, 0, 0, 0, name.length + 1], [...name].map((ch) => ch.charCodeAt(0)), [0]);
  tags.push(['desc', desc], ['rXYZ', xyz(0.60974, 0.31111, 0.01947)], ['gXYZ', xyz(0.20528, 0.62567, 0.06087)], ['bXYZ', xyz(0.14919, 0.06322, 0.74457)],
    ['rTRC', curv], ['gTRC', curv], ['bTRC', curv]);
  const head = new Array(128).fill(0), table: number[] = [], body: number[] = [];
  const u32 = (v: number) => [v >>> 24, (v >> 16) & 255, (v >> 8) & 255, v & 255];
  let at = 128 + 4 + 12 * tags.length;
  for (const [sig, data] of tags) { table.push(...[...sig].map((c) => c.charCodeAt(0)), ...u32(at), ...u32(data.length)); body.push(...data); while (body.length % 4) body.push(0); at = 128 + 4 + 12 * tags.length + body.length; }
  const all = [...head, ...u32(tags.length), ...table, ...body];
  all.splice(0, 4, ...u32(all.length));
  return Uint8Array.from(all);
}
