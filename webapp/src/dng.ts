// DNG raw files in LookLab (owner 2026-11-30: "allowing .dng … to be uploaded"): the DNGs DxO PureRAW writes (Linear
// Raw: already demosaiced and denoised, 3 colours a pixel, 16 bits, lossless JPEG in tiles) and the Bayer ones (CFA,
// as Adobe DNG Converter and many cameras write them, uncompressed or lossless JPEG). Read at about half size, in the
// camera's own colours, with the black and white levels, the as-shot white balance (AsShotNeutral) and the colour
// matrices for the two calibration lights (ColorMatrix1 / 2), all from the file. src/rawfile.ts develops it the way it
// develops an .ORF. Not read: JPEG XL (Lightroom's newer DNGs) and lossy DNGs: those show their own preview, when it
// is big enough. Tag numbers and maths from Adobe's DNG specification 1.7.

import { decodeLjpeg } from './ljpeg';
import { ifdAt, type Ifd } from './tiff';

export class DngError extends Error {}

export interface DngInfo {
  le: boolean;
  /** The raw picture's directory. */
  raw: Ifd;
  cfa: number[] | null;                // 2 x 2 colour of each Bayer position (0 R, 1 G, 2 B); null for Linear Raw
  width: number; height: number;
  /** The area to show (DefaultCrop inside ActiveArea), in the raw picture's pixels. */
  crop: { x: number; y: number; w: number; h: number };
  black: [number, number, number];
  white: number;
  linear: number[] | null;              // LinearizationTable
  /** As shot: the camera's neutral (a grey in camera colours, green 1), and the as-shot white point when given
   *  instead (x, y). */
  neutral: [number, number, number] | null; whiteXY: [number, number] | null;
  /** XYZ -> camera for the calibration lights (kelvin); one matrix when only one is given. */
  cms: { kelvin: number; m: number[] }[];
  orientation: number;
  model: string;
}

/** A DNG that can't be developed here, but has a JPEG preview (offset and length) of this size, or none. */
export interface DngPreview { preview: { offset: number; length: number; w: number; h: number } | null; orientation: number; why: string }

/** Kelvin of the EXIF LightSource values DNG uses for CalibrationIlluminant. */
const LIGHT_K: Record<number, number> = {
  1: 5500, 2: 4150, 3: 2850, 4: 5500, 9: 5500, 10: 6500, 11: 7500, 12: 6430, 13: 5000, 14: 4150, 15: 3450, 16: 2940,
  17: 2856, 18: 4874, 19: 6774, 20: 5503, 21: 6504, 22: 7504, 23: 5003, 24: 3200,
};

const T = {
  NewSubFileType: 254, Width: 256, Height: 257, Bits: 258, Compression: 259, Photometric: 262, Make: 271, Model: 272,
  StripOffsets: 273, Orientation: 274, Spp: 277, RowsPerStrip: 278, StripBytes: 279, TileWidth: 322, TileLength: 323,
  TileOffsets: 324, TileBytes: 325, SubIFDs: 330, XMP: 700, CFARepeat: 33421, CFAPattern: 33422, DNGVersion: 50706,
  UniqueModel: 50708, Linearization: 50712, BlackRepeat: 50713, Black: 50714, White: 50717, CropOrigin: 50719,
  CropSize: 50720, CM1: 50721, CM2: 50722, AsShotNeutral: 50728, AsShotWhiteXY: 50729, Ill1: 50778, Ill2: 50779,
  ActiveArea: 50829,
};

/** True for the bytes of a DNG (a TIFF with a DNGVersion tag). */
export function isDng(buf: ArrayBuffer): boolean {
  try { return !!dirs(buf).top.has(T.DNGVersion); } catch { return false; }
}

function dirs(buf: ArrayBuffer): { v: DataView; le: boolean; top: Ifd; all: Ifd[] } {
  const v = new DataView(buf);
  if (buf.byteLength < 16) throw new DngError('This file is too short to be a DNG.');
  const le = v.getUint8(0) === 0x49;
  if ((!le && v.getUint8(0) !== 0x4d) || v.getUint16(2, le) !== 42) throw new DngError('This is not a DNG file.');
  const all: Ifd[] = [], seen = new Set<number>();
  const add = (off: number, depth: number) => {
    if (!off || seen.has(off) || off + 2 > buf.byteLength || all.length > 64) return;
    seen.add(off);
    const d = ifdAt(v, le, off);
    all.push(d);
    if (depth < 2) for (const s of d.nums(T.SubIFDs)) add(s, depth + 1);
    return d;
  };
  let off = v.getUint32(4, le);
  const top = add(off, 0);
  if (!top) throw new DngError('This DNG has no picture in it.');
  for (let i = 0; i < 8 && off; i++) {              // the rest of the main chain (rare in DNGs)
    const n = v.getUint16(off, le);
    off = off + 2 + n * 12 + 4 <= buf.byteLength ? v.getUint32(off + 2 + n * 12, le) : 0;
    if (off) add(off, 1);
  }
  return { v, le, top, all };
}

/** The facts needed to develop a DNG, or why it can't be developed (with its JPEG preview, if any). */
export function readDng(buf: ArrayBuffer): DngInfo | DngPreview {
  const { v, le, top, all } = dirs(buf);
  if (!top.has(T.DNGVersion)) throw new DngError('This is not a DNG file.');
  const raw = all.find((d) => d.num(T.NewSubFileType, 0) === 0 && [32803, 34892].includes(d.num(T.Photometric, 0)));
  const preview = bestPreview(v, all), orientation = top.num(T.Orientation, 1);
  if (!raw) return { preview, orientation, why: 'This DNG has no raw picture in it.' };
  const comp = raw.num(T.Compression, 1), bits = raw.nums(T.Bits)[0] ?? 16, spp = raw.num(T.Spp, 1);
  const photo = raw.num(T.Photometric, 0);
  const no = (why: string): DngPreview => ({ preview, orientation, why });
  if (comp === 52546) return no('This DNG is compressed with JPEG XL (Lightroom\'s newer DNGs), which LookLab can\'t read yet.');
  if (comp === 34892) return no('This is a lossy-compressed DNG, which LookLab can\'t develop.');
  if (comp !== 1 && comp !== 7) return no(`This DNG uses a compression LookLab can't read (${comp}).`);
  if (comp === 1 && bits !== 16 && bits !== 8) return no(`This DNG stores ${bits}-bit values without compression, which LookLab can't read.`);
  if (raw.num(284, 1) !== 1) return no('This DNG stores its colours in separate planes, which LookLab can\'t read.');
  let cfa: number[] | null = null;
  if (photo === 32803) {
    const dim = raw.nums(T.CFARepeat), pat = raw.nums(T.CFAPattern);
    if (spp !== 1 || (dim.length && (dim[0] !== 2 || dim[1] !== 2)) || pat.length !== 4 || pat.some((c) => c > 2) || pat.filter((c) => c === 1).length !== 2)
      return no('This DNG\'s sensor pattern isn\'t a plain 2 x 2 Bayer one (X-Trans and others aren\'t read).');
    cfa = pat;
  } else if (spp !== 3) return no('This DNG\'s raw picture isn\'t 3 colours a pixel.');
  const width = raw.num(T.Width, 0), height = raw.num(T.Height, 0);
  if (!width || !height) throw new DngError('This DNG is damaged (no picture size).');
  // the area to show: DefaultCrop inside ActiveArea
  const aa = raw.nums(T.ActiveArea);
  const [aT, aL, aB, aR] = aa.length === 4 ? aa : [0, 0, height, width];
  const co = raw.nums(T.CropOrigin), cs = raw.nums(T.CropSize);
  let cx = aL + Math.round(co[0] ?? 0), cy = aT + Math.round(co[1] ?? 0);
  let cw = Math.round(cs[0] ?? aR - aL), ch = Math.round(cs[1] ?? aB - aT);
  if (cfa) { const dx = (cx - aL) & 1, dy = (cy - aT) & 1; cx -= dx; cy -= dy; cw += dx; ch += dy; }   // whole Bayer blocks
  cw = Math.max(1, Math.min(cw, width - cx)); ch = Math.max(1, Math.min(ch, height - cy));
  // levels: black per colour (the average over its repeat pattern), white the first value
  const bl = raw.nums(T.Black), rep = raw.nums(T.BlackRepeat);
  const black: [number, number, number] = [0, 0, 0];
  if (bl.length) {
    if (cfa) {
      const rr = rep[0] || 1, rc = rep[1] || 1, sum = [0, 0, 0], cnt = [0, 0, 0];
      for (let y = 0; y < 2; y++) for (let x = 0; x < 2; x++) {
        const c = cfa[y * 2 + x], b = bl[((y % rr) * rc + (x % rc)) % bl.length];
        sum[c] += b; cnt[c]++;
      }
      for (let c = 0; c < 3; c++) black[c] = sum[c] / (cnt[c] || 1);
    } else for (let c = 0; c < 3; c++) black[c] = bl[c % bl.length];
  }
  // the white level as the tag gives it (DxO PureRAW's own "DxO:WhiteLevel" in its XMP, about half of it, is not
  // the scale: measured 2026-11-30 against the camera's .ORF of the same shots, the tag's 65535 puts a DxO DNG within
  // a quarter stop of the .ORF developed here, slightly brighter, as DxO's vignetting correction lifts the corners)
  const white = raw.nums(T.White)[0] ?? (bits >= 16 ? 65535 : (1 << bits) - 1);
  const lin = raw.nums(T.Linearization);
  const cm1 = top.nums(T.CM1), cm2 = top.nums(T.CM2);
  const cms: DngInfo['cms'] = [];
  if (cm1.length === 9) cms.push({ kelvin: LIGHT_K[top.num(T.Ill1, 21)] ?? 6504, m: cm1 });
  if (cm2.length === 9) cms.push({ kelvin: LIGHT_K[top.num(T.Ill2, 21)] ?? 6504, m: cm2 });
  if (!cms.length) return no('This DNG has no colour matrix, so its colours can\'t be worked out.');
  cms.sort((a, b) => a.kelvin - b.kelvin);
  const n = top.nums(T.AsShotNeutral), xy = top.nums(T.AsShotWhiteXY);
  const txt = (tag: number) => { const b = top.bytes(tag); return b ? new TextDecoder().decode(b).replace(/\0.*$/s, '').trim() : ''; };
  return {
    le, raw, cfa, width, height, crop: { x: cx, y: cy, w: cw, h: ch }, black, white,
    linear: lin.length > 1 ? lin : null,
    neutral: n.length === 3 && n.every((x) => x > 0) ? [n[0] / n[1], 1, n[2] / n[1]] : null,
    whiteXY: xy.length === 2 ? [xy[0], xy[1]] : null,
    cms, orientation, model: txt(T.UniqueModel) || txt(T.Model),
  };
}

/** The largest JPEG preview in the file (baseline JPEG, one strip). */
function bestPreview(v: DataView, all: Ifd[]): DngPreview['preview'] {
  let best: DngPreview['preview'] = null;
  for (const d of all) {
    const comp = d.num(T.Compression, 1), ph = d.num(T.Photometric, -1);
    if (!(comp === 7 || comp === 6) || !(ph === 6 || ph === 2) || (d.nums(T.Bits)[0] ?? 8) !== 8) continue;
    const off = d.nums(T.StripOffsets), len = d.nums(T.StripBytes);
    if (off.length !== 1 || len.length !== 1 || off[0] + len[0] > v.byteLength) continue;
    const w = d.num(T.Width, 0), h = d.num(T.Height, 0);
    if (w * h > (best ? best.w * best.h : 0)) best = { offset: off[0], length: len[0], w, h };
  }
  return best;
}

/** The raw picture at about half size, in camera colours (0..65535 before the black level is taken off), the crop
 *  applied: each Bayer 2 x 2 block (or k x k Linear Raw pixels) becomes one pixel. Not turned upright. */
export function decodeDng(buf: ArrayBuffer, info: DngInfo, maxSide = 2600): { w: number; h: number; cam: Uint16Array } {
  const { raw, le, cfa, crop, width: W, height: H, linear } = info;
  const bytes = new Uint8Array(buf);
  const comp = raw.num(T.Compression, 1), bits = raw.nums(T.Bits)[0] ?? 16, spp = cfa ? 1 : 3;
  const k = cfa ? 2 : Math.max(1, Math.ceil(Math.max(crop.w, crop.h) / maxSide));
  const OW = Math.ceil(crop.w / k), OH = Math.ceil(crop.h / k);
  const acc = new Uint32Array(OW * OH * 3), cnt = new Uint8Array(OW * OH * 3);
  const tiled = raw.has(T.TileOffsets);
  const bw = tiled ? raw.num(T.TileWidth, W) : W, bh = tiled ? raw.num(T.TileLength, H) : Math.min(H, raw.num(T.RowsPerStrip, H) || H);
  const offs = raw.nums(tiled ? T.TileOffsets : T.StripOffsets), lens = raw.nums(tiled ? T.TileBytes : T.StripBytes);
  const across = Math.ceil(W / bw), down = Math.ceil(H / bh);
  if (offs.length < across * down) throw new DngError('This DNG is incomplete (picture data missing).');
  const lut = linear ? Uint16Array.from({ length: 65536 }, (_, i) => linear[Math.min(i, linear.length - 1)]) : null;
  const x1 = crop.x + crop.w, y1 = crop.y + crop.h;
  for (let by = 0; by < down; by++) {
    const ty = by * bh;
    if (ty >= y1 || ty + bh <= crop.y) continue;
    for (let bx = 0; bx < across; bx++) {
      const tx = bx * bw;
      if (tx >= x1 || tx + bw <= crop.x) continue;
      const i = by * across + bx, off = offs[i], len = Math.min(lens[i] ?? 0, bytes.length - off);
      let s: Uint16Array | Uint8Array, stride: number;
      if (comp === 7) {
        const j = decodeLjpeg(bytes.subarray(off, off + len));
        s = j.data; stride = (j.width * j.comps);
        if (s.length < bw * spp) throw new DngError('This DNG\'s tiles don\'t match its picture size.');
        if (stride !== bw * spp) stride = bw * spp;      // the frame splits a row differently: same samples, in order
      } else if (bits === 16) {
        const n = Math.floor(len / 2);
        s = new Uint16Array(n);
        const dv = new DataView(buf, off, n * 2);
        for (let q = 0; q < n; q++) s[q] = dv.getUint16(2 * q, le);
        stride = bw * spp;
      } else { s = bytes.subarray(off, off + len); stride = bw * spp; }
      const rows = Math.min(bh, H - ty), cols = Math.min(bw, W - tx);
      for (let r = 0; r < rows; r++) {
        const y = ty + r;
        if (y < crop.y || y >= y1) continue;
        const oy = ((y - crop.y) / k) | 0, so = r * stride;
        if (so + cols * spp > s.length) break;
        for (let c = 0; c < cols; c++) {
          const x = tx + c;
          if (x < crop.x || x >= x1) continue;
          const o = (oy * OW + (((x - crop.x) / k) | 0)) * 3;
          if (cfa) {
            const ch = cfa[((y - crop.y) & 1) * 2 + ((x - crop.x) & 1)], val = s[so + c];
            acc[o + ch] += lut ? lut[val] : val; cnt[o + ch]++;
          } else {
            const q = so + c * 3;
            if (lut) { acc[o] += lut[s[q]]; acc[o + 1] += lut[s[q + 1]]; acc[o + 2] += lut[s[q + 2]]; }
            else { acc[o] += s[q]; acc[o + 1] += s[q + 1]; acc[o + 2] += s[q + 2]; }
            cnt[o]++; cnt[o + 1]++; cnt[o + 2]++;
          }
        }
      }
    }
  }
  const cam = new Uint16Array(OW * OH * 3);
  const sc = bits === 8 && comp === 1 && !lut ? 257 : 1;
  for (let i = 0; i < cam.length; i++) cam[i] = cnt[i] ? Math.min(65535, Math.round((acc[i] / cnt[i]) * sc)) : 0;
  return { w: OW, h: OH, cam };
}

// ---------------------------------------------------------------- colour

/** The black-body (Planckian) white point for a colour temperature, CIE xy (Kim et al. 2002, 1667..25000 K). */
export function planckXy(kelvin: number): [number, number] {
  const t = Math.max(1667, Math.min(25000, kelvin)), t2 = t * t, t3 = t2 * t;
  const x = t <= 4000 ? -0.2661239e9 / t3 - 0.2343589e6 / t2 + 0.8776956e3 / t + 0.17991
    : -3.0258469e9 / t3 + 2.1070379e6 / t2 + 0.2226347e3 / t + 0.24039;
  const x2 = x * x, x3 = x2 * x;
  const y = t <= 2222 ? -1.1063814 * x3 - 1.3481102 * x2 + 2.18555832 * x - 0.20219683
    : t <= 4000 ? -0.9549476 * x3 - 1.37418593 * x2 + 2.09137015 * x - 0.16748867
      : 3.081758 * x3 - 5.8733867 * x2 + 3.75112997 * x - 0.37001483;
  return [x, y];
}

/** XYZ -> camera at a colour temperature: the two calibration matrices mixed by 1/K, as the DNG spec does. */
export function cmAt(info: Pick<DngInfo, 'cms'>, kelvin: number): number[] {
  const c = info.cms;
  if (c.length === 1 || kelvin <= c[0].kelvin) return c[0].m;
  const z = c[c.length - 1];
  if (kelvin >= z.kelvin) return z.m;
  const g = (1 / kelvin - 1 / z.kelvin) / (1 / c[0].kelvin - 1 / z.kelvin);
  return c[0].m.map((v, i) => g * v + (1 - g) * z.m[i]);
}

const mul = (m: number[], v: number[]) => [0, 1, 2].map((i) => m[3 * i] * v[0] + m[3 * i + 1] * v[1] + m[3 * i + 2] * v[2]);

/** The camera's neutral (a grey under that light, in camera colours) for a white point xy. */
export function neutralForXy(info: Pick<DngInfo, 'cms'>, xy: [number, number], kelvin: number): [number, number, number] {
  const XYZ = [xy[0] / xy[1], 1, (1 - xy[0] - xy[1]) / xy[1]], n = mul(cmAt(info, kelvin), XYZ);
  return [n[0] / n[1], 1, n[2] / n[1]];
}

/** Linear sRGB (D65) -> XYZ. */
const SRGB_XYZ = [0.4124564, 0.3575761, 0.1804375, 0.2126729, 0.7151522, 0.072175, 0.0193339, 0.119192, 0.9503041];

/** Camera colours (white-balanced: a grey is 1, 1, 1) -> linear sRGB, at a colour temperature: the matrix for that
 *  light, each row of camera <- sRGB scaled so white stays white, then inverted (as dcraw does). */
export function camToSrgb(info: Pick<DngInfo, 'cms'>, kelvin: number): number[] {
  const cm = cmAt(info, kelvin), cr: number[] = [];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) cr.push(cm[3 * i] * SRGB_XYZ[j] + cm[3 * i + 1] * SRGB_XYZ[3 + j] + cm[3 * i + 2] * SRGB_XYZ[6 + j]);
  for (let i = 0; i < 3; i++) { const s = cr[3 * i] + cr[3 * i + 1] + cr[3 * i + 2] || 1; for (let j = 0; j < 3; j++) cr[3 * i + j] /= s; }
  return inv3(cr);
}

export function inv3(a: number[]): number[] {
  const [A, B, C, D, E, F, G, H, I] = a, det = A * (E * I - F * H) - B * (D * I - F * G) + C * (D * H - E * G);
  return [(E * I - F * H) / det, (C * H - B * I) / det, (B * F - C * E) / det, (F * G - D * I) / det, (A * I - C * G) / det, (C * D - A * F) / det, (D * H - E * G) / det, (B * G - A * H) / det, (A * E - B * D) / det];
}
