// TIFF photos for "Your photos" (browsers other than Safari can't open TIFF themselves). A small reader for the TIFFs
// photo apps write: either byte order, strips or tiles, chunky or planar, no compression, LZW, Deflate or PackBits,
// the horizontal predictor, 8- or 16-bit greyscale, RGB (alpha ignored) or palette, the Orientation tag, and the first
// largest image of the file. A matrix / curve ICC profile (Adobe RGB, ProPhoto, Display P3 …) is converted to sRGB, so
// wide-gamut exports don't look dull. Big pictures are box-averaged down while they are read (`maxSide`), so a 80 MP
// scan never needs a full-size copy in memory. Not read: JPEG inside TIFF, BigTIFF, CMYK / YCbCr / Lab, floating point.

export class TiffError extends Error {}

export interface TiffImage {
  width: number; height: number;
  /** RGBA, 8 bits, sRGB (alpha 255). */
  data: Uint8ClampedArray;
  /** The embedded colour profile's name, if any, and whether it was converted to sRGB. */
  profile?: string; converted?: boolean;
}

/** True for the bytes of a TIFF (II*\0 or MM\0*), BigTIFF included (it is refused later with a message). */
export function isTiff(b: Uint8Array): boolean {
  return b.length >= 4 && ((b[0] === 0x49 && b[1] === 0x49 && (b[2] === 42 || b[2] === 43) && b[3] === 0) ||
    (b[0] === 0x4d && b[1] === 0x4d && b[2] === 0 && (b[3] === 42 || b[3] === 43)));
}

export const TYPE_SIZE: Record<number, number> = { 1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 6: 1, 7: 1, 8: 2, 9: 4, 10: 8, 11: 4, 12: 8, 13: 4 };
export interface Entry { type: number; count: number; at: number }   // `at`: where the value starts in the file

export class Ifd {
  constructor(private v: DataView, private le: boolean, readonly e: Map<number, Entry>) {}
  has(tag: number) { return this.e.has(tag); }
  nums(tag: number): number[] {
    const x = this.e.get(tag);
    if (!x) return [];
    const { v, le } = this, out: number[] = [];
    const sz = TYPE_SIZE[x.type] ?? 1;
    if (x.at + sz * x.count > v.byteLength) throw new TiffError('This TIFF is incomplete (a tag points past its end).');
    for (let i = 0; i < x.count; i++) {
      const o = x.at + i * sz;
      switch (x.type) {
        case 1: case 2: case 7: out.push(v.getUint8(o)); break;
        case 6: out.push(v.getInt8(o)); break;
        case 3: out.push(v.getUint16(o, le)); break;
        case 8: out.push(v.getInt16(o, le)); break;
        case 4: case 13: out.push(v.getUint32(o, le)); break;
        case 9: out.push(v.getInt32(o, le)); break;
        case 5: out.push(v.getUint32(o, le) / (v.getUint32(o + 4, le) || 1)); break;
        case 10: out.push(v.getInt32(o, le) / (v.getInt32(o + 4, le) || 1)); break;
        case 11: out.push(v.getFloat32(o, le)); break;
        case 12: out.push(v.getFloat64(o, le)); break;
        default: out.push(0);
      }
    }
    return out;
  }
  num(tag: number, dflt: number): number { const n = this.nums(tag); return n.length ? n[0] : dflt; }
  bytes(tag: number): Uint8Array | null {
    const x = this.e.get(tag);
    if (!x) return null;
    const n = (TYPE_SIZE[x.type] ?? 1) * x.count;
    if (x.at + n > this.v.byteLength) return null;
    return new Uint8Array(this.v.buffer, this.v.byteOffset + x.at, n);
  }
}

/** The directory at `off` (its entries; offsets in the file). */
export function ifdAt(v: DataView, le: boolean, off: number): Ifd {
  const n = v.getUint16(off, le), e = new Map<number, Entry>();
  for (let i = 0; i < n; i++) {
    const p = off + 2 + i * 12;
    const tag = v.getUint16(p, le), type = v.getUint16(p + 2, le), count = v.getUint32(p + 4, le);
    const size = (TYPE_SIZE[type] ?? 1) * count;
    e.set(tag, { type, count, at: size <= 4 ? p + 8 : v.getUint32(p + 8, le) });
  }
  return new Ifd(v, le, e);
}

export function readIfds(v: DataView): { le: boolean; ifds: Ifd[] } {
  if (v.byteLength < 8) throw new TiffError('This file is too short to be a TIFF.');
  const b0 = v.getUint8(0);
  const le = b0 === 0x49;
  if (!le && b0 !== 0x4d) throw new TiffError('This is not a TIFF file.');
  const magic = v.getUint16(2, le);
  if (magic === 43) throw new TiffError('This is a BigTIFF (a TIFF over 4 GB), which LookLab can\'t read: save it as a normal TIFF or a JPEG.');
  if (magic !== 42) throw new TiffError('This is not a TIFF file.');
  const ifds: Ifd[] = [];
  const seen = new Set<number>();
  let off = v.getUint32(4, le);
  while (off && !seen.has(off) && ifds.length < 64) {
    seen.add(off);
    if (off + 2 > v.byteLength) break;
    const n = v.getUint16(off, le);
    if (off + 2 + n * 12 + 4 > v.byteLength) break;
    ifds.push(ifdAt(v, le, off));
    off = v.getUint32(off + 2 + n * 12, le);
  }
  if (!ifds.length) throw new TiffError('This TIFF has no picture in it.');
  return { le, ifds };
}

// ---------------------------------------------------------------- decompression
function packBits(src: Uint8Array, want: number): Uint8Array {
  const out = new Uint8Array(want);
  let i = 0, o = 0;
  while (i < src.length && o < want) {
    const n = src[i++] << 24 >> 24;
    if (n >= 0) { for (let k = 0; k <= n && i < src.length && o < want; k++) out[o++] = src[i++]; }
    else if (n !== -128) { const b = src[i++]; for (let k = 0; k < 1 - n && o < want; k++) out[o++] = b; }
  }
  return out;
}

/** TIFF LZW: codes MSB first, 9 to 12 bits, Clear 256, End 257, the code width growing one code early. */
function lzw(src: Uint8Array, want: number): Uint8Array {
  const out = new Uint8Array(want);
  const pre = new Int32Array(4096), suf = new Uint8Array(4096), len = new Uint16Array(4096);
  for (let i = 0; i < 256; i++) { pre[i] = -1; suf[i] = i; len[i] = 1; }
  let next = 258, width = 9, old = -1, o = 0, bitPos = 0;
  const total = src.length * 8;
  const emit = (code: number) => {   // writes the string of `code`; returns its first byte
    const n = len[code];
    let p = o + n - 1, c = code;
    while (c >= 0) { if (p < want) out[p] = suf[c]; p--; c = pre[c]; }
    o += n;
    let f = code; while (pre[f] >= 0) f = pre[f];
    return suf[f];
  };
  while (bitPos + width <= total && o < want) {
    let code = 0;
    for (let k = 0; k < width; k++) { const bit = bitPos + k; code = (code << 1) | ((src[bit >> 3] >> (7 - (bit & 7))) & 1); }
    bitPos += width;
    if (code === 257) break;
    if (code === 256) { next = 258; width = 9; old = -1; continue; }
    if (old < 0) { if (code > 255) break; emit(code); old = code; continue; }
    if (code < next) {
      const first = emit(code);
      if (next < 4096) { pre[next] = old; suf[next] = first; len[next] = len[old] + 1; next++; }
    } else if (code === next && next < 4096) {
      let f = old; while (pre[f] >= 0) f = pre[f];
      pre[next] = old; suf[next] = suf[f]; len[next] = len[old] + 1; next++;
      emit(code);
    } else break;   // damaged
    old = code;
    if (next + 1 >= 1 << width && width < 12) width++;
  }
  return out;
}

async function inflate(src: Uint8Array, want: number): Promise<Uint8Array> {
  const out = new Uint8Array(want);
  try {
    const s = new Blob([src as BlobPart]).stream().pipeThrough(new DecompressionStream('deflate'));
    const r = s.getReader();
    let o = 0;
    for (;;) {
      const { done, value } = await r.read();
      if (done) break;
      const n = Math.min(value.length, want - o);
      out.set(value.subarray(0, n), o); o += n;
      if (o >= want) { r.cancel().catch(() => {}); break; }
    }
  } catch { /* a damaged block: what was read is kept, the rest stays black */ }
  return out;
}

// ---------------------------------------------------------------- colour profile
const s15 = (d: DataView, o: number) => d.getInt32(o, false) / 65536;
/** A matrix / curve ICC profile -> (8-bit RGB -> 8-bit sRGB), or null when it is sRGB already or not that kind. */
function iccToSrgb(icc: Uint8Array): { name: string; map: ((r: number, g: number, b: number, out: Uint8ClampedArray, o: number) => void) | null } {
  const d = new DataView(icc.buffer, icc.byteOffset, icc.byteLength);
  const tags = new Map<string, [number, number]>();
  let name = '';
  try {
    const n = d.getUint32(128, false);
    for (let i = 0; i < n && 144 + 12 * i <= icc.length; i++) {
      const p = 132 + 12 * i;
      tags.set(String.fromCharCode(icc[p], icc[p + 1], icc[p + 2], icc[p + 3]), [d.getUint32(p + 4, false), d.getUint32(p + 8, false)]);
    }
    const dt = tags.get('desc');
    if (dt) {
      const [o] = dt, kind = String.fromCharCode(...icc.subarray(o, o + 4));
      if (kind === 'desc') { const l = d.getUint32(o + 8, false); name = String.fromCharCode(...icc.subarray(o + 12, o + 12 + Math.max(0, l - 1))); }
      else if (kind === 'mluc') { const l = d.getUint32(o + 20, false), at = o + d.getUint32(o + 24, false); for (let k = 0; k + 1 < l; k += 2) name += String.fromCharCode(d.getUint16(at + k, false)); }
    }
  } catch { return { name, map: null }; }
  name = name.replace(/\0+$/, '').trim();
  if (/sRGB/i.test(name)) return { name, map: null };
  try {
    const col = (t: string) => { const x = tags.get(t); if (!x) throw new Error(); return [s15(d, x[0] + 8), s15(d, x[0] + 12), s15(d, x[0] + 16)]; };
    const R = col('rXYZ'), G = col('gXYZ'), B = col('bXYZ');
    const trc = (t: string): Float32Array => {
      const x = tags.get(t); if (!x) throw new Error();
      const o = x[0], kind = String.fromCharCode(...icc.subarray(o, o + 4)), lut = new Float32Array(256);
      if (kind === 'curv') {
        const n = d.getUint32(o + 8, false);
        if (n === 0) for (let i = 0; i < 256; i++) lut[i] = i / 255;
        else if (n === 1) { const g = d.getUint16(o + 12, false) / 256; for (let i = 0; i < 256; i++) lut[i] = (i / 255) ** g; }
        else for (let i = 0; i < 256; i++) { const f = (i / 255) * (n - 1), a = Math.floor(f), b = Math.min(n - 1, a + 1), w = f - a;
          lut[i] = (d.getUint16(o + 12 + 2 * a, false) * (1 - w) + d.getUint16(o + 12 + 2 * b, false) * w) / 65535; }
      } else if (kind === 'para') {
        const fn = d.getUint16(o + 8, false), np = [1, 3, 4, 5, 7][fn];
        if (np === undefined) throw new Error();
        const p = Array.from({ length: np }, (_, k) => s15(d, o + 12 + 4 * k));
        const [g, a = 1, b = 0, c = 0, dd = 0, e = 0, f = 0] = p;
        for (let i = 0; i < 256; i++) {
          const x = i / 255;
          lut[i] = fn === 0 ? x ** g : fn === 1 ? (x >= -b / a ? (a * x + b) ** g : 0)
            : fn === 2 ? (x >= -b / a ? (a * x + b) ** g + c : c) : fn === 3 ? (x >= dd ? (a * x + b) ** g : c * x)
            : (x >= dd ? (a * x + b) ** g + e : c * x + f);
        }
      } else throw new Error();
      return lut;
    };
    const lr = trc('rTRC'), lg = trc('gTRC'), lb = trc('bTRC');
    // device -> XYZ (D50) -> Bradford D50 -> D65 -> linear sRGB
    const toXYZ = [[R[0], G[0], B[0]], [R[1], G[1], B[1]], [R[2], G[2], B[2]]];
    const brad = [[0.9555766, -0.0230393, 0.0631636], [-0.0282895, 1.0099416, 0.0210077], [0.0122982, -0.0204830, 1.3299098]];
    const srgb = [[3.2404542, -1.5371385, -0.4985314], [-0.9692660, 1.8760108, 0.0415560], [0.0556434, -0.2040259, 1.0572252]];
    const mul = (a: number[][], b: number[][]) => a.map((r) => [0, 1, 2].map((j) => r[0] * b[0][j] + r[1] * b[1][j] + r[2] * b[2][j]));
    const M = mul(mul(srgb, brad), toXYZ);
    const enc = new Uint8Array(4096);
    for (let i = 0; i < 4096; i++) { const x = i / 4095; enc[i] = Math.round(255 * (x <= 0.0031308 ? 12.92 * x : 1.055 * x ** (1 / 2.4) - 0.055)); }
    const q = (x: number) => enc[x <= 0 ? 0 : x >= 1 ? 4095 : (x * 4095 + 0.5) | 0];
    const [m0, m1, m2] = M;
    return { name, map: (r, g, b, out, o) => {
      const x = lr[r], y = lg[g], z = lb[b];
      out[o] = q(m0[0] * x + m0[1] * y + m0[2] * z); out[o + 1] = q(m1[0] * x + m1[1] * y + m1[2] * z); out[o + 2] = q(m2[0] * x + m2[1] * y + m2[2] * z);
    } };
  } catch { return { name, map: null }; }
}

// ---------------------------------------------------------------- the picture
export interface TiffOptions {
  /** Read at most this many pixels on the long side (box-averaged by a whole factor while reading). */
  maxSide?: number;
}

/** Reads the TIFF in `src` as an sRGB RGBA picture. Throws TiffError with a message for files it can't read. */
export async function decodeTiff(src: ArrayBuffer | Uint8Array, opt: TiffOptions = {}): Promise<TiffImage> {
  const bytes = src instanceof Uint8Array ? src : new Uint8Array(src);
  const v = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const { le, ifds } = readIfds(v);
  // the largest picture: some files put a small preview first
  const area = (f: Ifd) => (f.has(273) || f.has(324) ? f.num(256, 0) * f.num(257, 0) : 0);
  const ifd = ifds.reduce((a, b) => (area(b) > area(a) ? b : a));
  const W = ifd.num(256, 0), H = ifd.num(257, 0);
  if (!W || !H) throw new TiffError('This TIFF has no picture in it.');
  const comp = ifd.num(259, 1), photo = ifd.num(262, -1), spp = ifd.num(277, 1), planar = ifd.num(284, 1), pred = ifd.num(317, 1);
  const bitsAll = ifd.nums(258), bits = bitsAll.length ? bitsAll[0] : 1;
  const fmt = ifd.num(339, 1);
  if (comp === 6 || comp === 7) throw new TiffError('This TIFF is saved with JPEG compression inside, which LookLab can\'t read: save it as a TIFF without compression, LZW or ZIP, or as a JPEG.');
  if (![1, 5, 8, 32946, 32773].includes(comp)) throw new TiffError(`This TIFF uses a compression LookLab can't read (${comp}): save it without compression, LZW or ZIP, or as a JPEG.`);
  if (fmt !== 1) throw new TiffError('This TIFF stores its colours as floating-point numbers (32-bit), which LookLab can\'t read: save it as 8 or 16 bits.');
  if (bits !== 8 && bits !== 16 || bitsAll.some((b) => b !== bits)) throw new TiffError(`This TIFF has ${bitsAll.join('/') || bits}-bit colours: LookLab reads 8 and 16 bits.`);
  const grey = photo === 0 || photo === 1, rgb = photo === 2, pal = photo === 3;
  if (!grey && !rgb && !pal) throw new TiffError(photo === 5 ? 'This TIFF is CMYK (for print): save it as RGB.' : 'This TIFF\'s colours are stored in a way LookLab can\'t read (only greyscale and RGB): save it as RGB.');
  if (rgb && spp < 3) throw new TiffError('This TIFF is damaged (RGB with fewer than 3 colours).');
  if (pred !== 1 && pred !== 2) throw new TiffError('This TIFF uses a predictor LookLab can\'t read: save it without compression, or as a JPEG.');
  const B = bits >> 3;   // bytes per sample
  const cmap = pal ? ifd.nums(320) : [];
  if (pal && cmap.length < 3 << bits) throw new TiffError('This TIFF\'s palette is missing.');

  // blocks: strips or tiles
  const tiled = ifd.has(322) && ifd.has(324);
  const bw = tiled ? ifd.num(322, W) : W, bh = tiled ? ifd.num(323, H) : Math.min(H, ifd.num(278, H) || H);
  const across = Math.ceil(W / bw), down = Math.ceil(H / bh), perPlane = across * down;
  const offs = ifd.nums(tiled ? 324 : 273);
  let counts = ifd.nums(tiled ? 325 : 279);
  const planes = planar === 2 && spp > 1 ? spp : 1, sppBlock = planes > 1 ? 1 : spp;
  const blockBytes = bw * bh * sppBlock * B;
  if (offs.length < perPlane * planes) throw new TiffError('This TIFF is incomplete (picture data missing).');
  if (counts.length < offs.length) counts = offs.map((o, i) => (comp === 1 ? blockBytes : Math.max(0, (offs[i + 1] ?? bytes.length) - o)));

  // output: box-averaged by a whole factor k
  const k = Math.max(1, Math.ceil(Math.max(W, H) / (opt.maxSide ?? Infinity)));
  const OW = Math.ceil(W / k), OH = Math.ceil(H / k);
  const acc = k === 1 ? new Uint16Array(OW * OH * 3) : new Uint32Array(OW * OH * 3);
  const ox = new Uint32Array(W); for (let x = 0; x < W; x++) ox[x] = (x / k) | 0;
  const max = (1 << bits) - 1;

  for (let p = 0; p < planes; p++) for (let by = 0; by < down; by++) for (let bx = 0; bx < across; bx++) {
    const idx = p * perPlane + by * across + bx;
    const off = offs[idx], cnt = Math.min(counts[idx], Math.max(0, bytes.length - off));
    const raw = bytes.subarray(off, off + cnt);
    const blk = comp === 1 ? raw : comp === 5 ? lzw(raw, blockBytes) : comp === 32773 ? packBits(raw, blockBytes) : await inflate(raw, blockBytes);
    const rows = Math.min(bh, H - by * bh), cols = Math.min(bw, W - bx * bw);
    const stride = bw * sppBlock;   // samples per block row (tiles are padded to bw)
    const sample = B === 1 ? (i: number) => (i < blk.length ? blk[i] : 0)
      : le ? (i: number) => (2 * i + 1 < blk.length ? blk[2 * i] | blk[2 * i + 1] << 8 : 0) : (i: number) => (2 * i + 1 < blk.length ? blk[2 * i] << 8 | blk[2 * i + 1] : 0);
    const row = new Uint32Array(stride);
    for (let r = 0; r < rows; r++) {
      for (let i = 0; i < stride; i++) row[i] = sample(r * stride + i);
      if (pred === 2) for (let i = sppBlock; i < stride; i++) row[i] = (row[i] + row[i - sppBlock]) & max;
      const y = by * bh + r, base = ((y / k) | 0) * OW;
      for (let c = 0; c < cols; c++) {
        const x = bx * bw + c, o = (base + ox[x]) * 3, s = c * sppBlock;
        if (planes > 1) { if (p < 3 && !grey) acc[o + p] += B === 1 ? row[s] * 257 : row[s]; else if (p === 0) { const g = B === 1 ? row[s] * 257 : row[s], w = photo === 0 ? 65535 - g : g; acc[o] += w; acc[o + 1] += w; acc[o + 2] += w; } continue; }
        if (rgb) { const m = B === 1 ? 257 : 1; acc[o] += row[s] * m; acc[o + 1] += row[s + 1] * m; acc[o + 2] += row[s + 2] * m; }
        else if (grey) { const g = B === 1 ? row[s] * 257 : row[s], w = photo === 0 ? 65535 - g : g; acc[o] += w; acc[o + 1] += w; acc[o + 2] += w; }
        else { const n = 1 << bits, ii = row[s]; acc[o] += cmap[ii]; acc[o + 1] += cmap[n + ii]; acc[o + 2] += cmap[2 * n + ii]; }
      }
    }
  }

  // averages -> 8 bits, then the colour profile
  let data = new Uint8ClampedArray(OW * OH * 4);
  for (let y = 0; y < OH; y++) {
    const nh = Math.min(k, H - y * k);
    for (let x = 0; x < OW; x++) {
      const n = nh * Math.min(k, W - x * k), i = y * OW + x;
      data[4 * i] = acc[3 * i] / n / 257; data[4 * i + 1] = acc[3 * i + 1] / n / 257; data[4 * i + 2] = acc[3 * i + 2] / n / 257; data[4 * i + 3] = 255;   // the clamped array rounds
    }
  }
  const icc = ifd.bytes(34675);
  let profile: string | undefined, converted = false;
  if (icc && icc.length > 132 && !grey) {
    const t = iccToSrgb(icc);
    profile = t.name || undefined;
    if (t.map) { for (let i = 0; i < data.length; i += 4) t.map(data[i], data[i + 1], data[i + 2], data, i); converted = true; }
  }
  // Orientation (1 = upright): 2 mirror, 3 rotate 180, 4 flip, 5..8 the turned ones
  const ori = ifd.num(274, 1);
  let w = OW, h = OH;
  if (ori >= 2 && ori <= 8) {
    const turned = ori >= 5, nw = turned ? OH : OW, nh = turned ? OW : OH, out = new Uint8ClampedArray(data.length);
    for (let y = 0; y < OH; y++) for (let x = 0; x < OW; x++) {
      let tx: number, ty: number;
      switch (ori) {
        case 2: tx = OW - 1 - x; ty = y; break;
        case 3: tx = OW - 1 - x; ty = OH - 1 - y; break;
        case 4: tx = x; ty = OH - 1 - y; break;
        case 5: tx = y; ty = x; break;
        case 6: tx = OH - 1 - y; ty = x; break;
        case 7: tx = OH - 1 - y; ty = OW - 1 - x; break;
        default: tx = y; ty = OW - 1 - x;   // 8
      }
      const s = 4 * (y * OW + x), d = 4 * (ty * nw + tx);
      out[d] = data[s]; out[d + 1] = data[s + 1]; out[d + 2] = data[s + 2]; out[d + 3] = 255;
    }
    data = out; w = nw; h = nh;
  }
  return { width: w, height: h, data, ...(profile ? { profile } : {}), converted };
}
