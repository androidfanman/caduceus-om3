// OM-3 raw files (.ORF) in LookLab (owner 2026-11-30: "Real raw (big job)"): read the file, decode the sensor data
// (Olympus's lossless compression, 12 bits a pixel) and develop it at half size (each 2 x 2 Bayer block, RGGB, becomes
// one pixel: 2592 x 1944 for the OM-3, more than the preview uses), with the camera's own black level, white level,
// white balance gains and colour matrix, all read from the file. The result is linear sRGB; the tone and colour that
// make it look like the camera's JPEG are applied after (src/rawlook.ts). The file never leaves the browser.
//
// The file is a TIFF ('IIRO'): IFD0 has the sensor data (one strip); the Exif IFD's MakerNote ("OM SYSTEM" or
// "OLYMPUS" and a little-endian mark; offsets from its own start) has sub-IFDs: 0x2020 CameraSettings (0x0101 / 0x0102 the camera's preview JPEG) and
// 0x2040 ImageProcessing (0x0100 WB_RBLevels, 0x0102.. the levels for each WB preset, 0x0200 ColorMatrix, 0x0600
// BlackLevel2, 0x0612..0x0615 the crop, 0x0805 SensorCalibration = the white level). Tag names as exiftool's.
// The decoder follows dcraw's olympus_load_raw (Dave Coffin), the reference for this format.

export interface OrfInfo {
  width: number; height: number;               // the sensor data's size (with the margins)
  stripOffset: number; stripBytes: number;
  crop: { x: number; y: number; w: number; h: number };
  black: number[];                              // R, Gr, Gb, B
  white: number;
  wb: [number, number];                         // as shot: red and blue gains (green 1)
  wbPresets: { kelvin: number; wb: [number, number] }[];   // the camera's daylight-locus presets, by kelvin
  matrix: number[];                             // camera RGB (white-balanced) -> linear sRGB, 3 x 3, rows
  orientation: number;                          // EXIF orientation (1 = upright)
  preview: { offset: number; length: number } | null;
  model: string;
}

class Reader {
  constructor(readonly dv: DataView) {}
  u16(o: number) { return this.dv.getUint16(o, true); }
  i16(o: number) { return this.dv.getInt16(o, true); }
  u32(o: number) { return this.dv.getUint32(o, true); }
  /** An IFD's entries: tag -> { type, count, at (the value's offset, absolute) }. `base` is what offsets count from. */
  ifd(at: number, base = 0): Map<number, { type: number; count: number; at: number }> {
    const m = new Map<number, { type: number; count: number; at: number }>();
    const n = this.u16(at);
    if (n > 1000) throw new Error('not an OM-3 raw file (a damaged directory)');
    for (let i = 0; i < n; i++) {
      const e = at + 2 + 12 * i, type = this.u16(e + 2), count = this.u32(e + 4);
      const size = ([0, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8, 4][type] ?? 1) * count;
      m.set(this.u16(e), { type, count, at: size <= 4 ? e + 8 : base + this.u32(e + 8) });
    }
    return m;
  }
}

/** The facts LookLab needs from an ORF, or an error saying why it can't be read. */
export function readOrf(buf: ArrayBuffer): OrfInfo {
  const dv = new DataView(buf), r = new Reader(dv);
  if (buf.byteLength < 16 || r.u16(0) !== 0x4949 || (r.u16(2) !== 0x4f52 && r.u16(2) !== 0x5352)) throw new Error('not an Olympus / OM System raw file (.ORF)');
  const ifd0 = r.ifd(r.u32(4));
  const v = (m: Map<number, { type: number; count: number; at: number }>, tag: number, i = 0) => {
    const e = m.get(tag);
    if (!e) return undefined;
    return e.type === 3 ? r.u16(e.at + 2 * i) : e.type === 8 ? r.i16(e.at + 2 * i) : r.u32(e.at + 4 * i);
  };
  const width = v(ifd0, 256)!, height = v(ifd0, 257)!, stripOffset = v(ifd0, 273)!, stripBytes = v(ifd0, 279)!;
  const orientation = v(ifd0, 274) ?? 1;
  const modelE = ifd0.get(272);
  const model = modelE ? new TextDecoder().decode(new Uint8Array(buf, modelE.at, modelE.count)).replace(/\0.*$/s, '').trim() : '';
  const exifAt = v(ifd0, 0x8769);
  if (!width || !height || !stripOffset || !exifAt) throw new Error('this raw file has no sensor data we can find');
  const exif = r.ifd(exifAt);
  const mn = exif.get(0x927c);
  if (!mn) throw new Error('this raw file has no camera notes (MakerNote)');
  const base = mn.at;
  // "OLYMPUS\0II\3\0" (12 bytes) on Olympus cameras, "OM SYSTEM\0\0\0II\4\0" (16) on OM System ones
  const head = new TextDecoder().decode(new Uint8Array(buf, base, 9));
  const ifdAt = head === 'OM SYSTEM' ? 16 : head.startsWith('OLYMPUS') ? 12 : 0;
  if (!ifdAt) throw new Error('this raw file\'s camera notes are not Olympus / OM System ones');
  const top = r.ifd(base + ifdAt, base);
  const sub = (tag: number) => { const e = top.get(tag); return e ? r.ifd(base + r.u32(e.at), base) : null; };
  const ip = sub(0x2040), cs = sub(0x2020);
  if (!ip) throw new Error('this raw file has no image-processing notes');
  const four = (tag: number) => { const e = ip.get(tag); return e ? [0, 1, 2, 3].map((i) => r.u16(e.at + 2 * i)) : null; };
  const wbl = four(0x0100);
  const mat = ip.get(0x0200);
  if (!wbl || !mat) throw new Error('this raw file has no white balance or colour matrix');
  const black = four(0x0600) ?? [256, 256, 256, 256];
  const white = ip.get(0x0805) ? r.i16(ip.get(0x0805)!.at) : 4095;
  const cropX = ip.get(0x0612) ? r.u16(ip.get(0x0612)!.at) : 0, cropY = ip.get(0x0613) ? r.u16(ip.get(0x0613)!.at) : 0;
  const cropW = ip.get(0x0614) ? r.u32(ip.get(0x0614)!.at) : width - cropX, cropH = ip.get(0x0615) ? r.u32(ip.get(0x0615)!.at) : height - cropY;
  // the daylight-locus presets (the fluorescent ones, 4000 / 4500 / 6600 K, are left out)
  const PRESETS: [number, number][] = [[0x0102, 3000], [0x0103, 3300], [0x0104, 3600], [0x0105, 3900], [0x0107, 4300], [0x0109, 4800], [0x010a, 5300], [0x010b, 6000], [0x010d, 7500]];
  const wbPresets = PRESETS.flatMap(([tag, kelvin]) => { const q = four(tag); return q && q[2] ? [{ kelvin, wb: [q[0] / q[2], q[1] / q[2]] as [number, number] }] : []; });
  const matrix = Array.from({ length: 9 }, (_, i) => r.i16(mat.at + 2 * i) / 256);
  let preview: OrfInfo['preview'] = null;
  if (cs) {
    const s = v(cs, 0x0101), l = v(cs, 0x0102);
    if (s && l && base + s + l <= buf.byteLength) preview = { offset: base + s, length: l };
  }
  return {
    width, height, stripOffset, stripBytes, orientation, model, preview,
    crop: { x: cropX, y: cropY, w: cropW, h: cropH },
    black, white, wb: [wbl[0] / (wbl[2] || 256), wbl[1] / (wbl[3] || 256)], wbPresets, matrix,
  };
}

/** The sensor data, 12-bit values (row by row, `info.width` a row), decoded from Olympus's lossless compression. */
export function decodeOrf(buf: ArrayBuffer, info: OrfInfo): Uint16Array {
  const W = info.width, H = info.height, out = new Uint16Array(W * H);
  const src = new Uint8Array(buf, info.stripOffset, Math.min(info.stripBytes, buf.byteLength - info.stripOffset));
  let pos = 7, bitbuf = 0, vbits = 0;                       // dcraw: fseek(ifp, 7, SEEK_CUR)
  // MSB-first bit reader (no 0xFF stuffing in this format)
  const fill = (n: number) => { while (vbits < n) { bitbuf = ((bitbuf << 8) | (pos < src.length ? src[pos] : 0)) >>> 0; pos++; vbits += 8; } };
  const getbits = (n: number) => {
    if (n === 0) return 0;
    fill(n);
    const c = (bitbuf >>> (vbits - n)) & ((1 << n) - 1);
    vbits -= n; bitbuf &= vbits >= 32 ? 0xffffffff : (1 << vbits) - 1;
    return c;
  };
  /** The unary-coded high part: how many 0 bits come before a 1, at most 12 (then no 1 is read). */
  const highBits = () => {
    fill(12);
    const peek = (bitbuf >>> (vbits - 12)) & 0xfff;
    const z = peek === 0 ? 12 : 11 - Math.floor(Math.log2(peek));
    const len = z === 12 ? 12 : z + 1;
    vbits -= len; bitbuf &= vbits >= 32 ? 0xffffffff : (1 << vbits) - 1;
    return z;
  };
  const acarry = [new Int32Array(3), new Int32Array(3)];
  for (let row = 0; row < H; row++) {
    acarry[0].fill(0); acarry[1].fill(0);
    const o = row * W;
    for (let col = 0; col < W; col++) {
      const carry = acarry[col & 1];
      const i = 2 * (carry[2] < 3 ? 1 : 0);
      let nbits = 2 + i;
      while (((carry[0] & 0xffff) >> (nbits + i)) !== 0) nbits++;
      const s3 = getbits(3), low = s3 & 3, sign = (s3 & 4) ? -1 : 0;
      let high = highBits();
      if (high === 12) high = getbits(16 - nbits) >> 1;
      carry[0] = (high << nbits) | getbits(nbits);
      const diff = (carry[0] ^ sign) + carry[1];
      carry[1] = (diff * 3 + carry[1]) >> 5;
      carry[2] = carry[0] > 16 ? 0 : carry[2] + 1;
      let pred: number;
      if (row < 2 && col < 2) pred = 0;
      else if (row < 2) pred = out[o + col - 2];
      else if (col < 2) pred = out[o - 2 * W + col];
      else {
        const w = out[o + col - 2], n = out[o - 2 * W + col], nw = out[o - 2 * W + col - 2];
        if ((w < nw && nw < n) || (n < nw && nw < w)) pred = Math.abs(w - nw) > 32 || Math.abs(n - nw) > 32 ? w + n - nw : (w + n) >> 1;
        else pred = Math.abs(w - nw) > Math.abs(n - nw) ? w : n;
      }
      out[o + col] = (pred + ((diff << 2) | low)) & 0xffff;
    }
  }
  return out;
}

/** The camera's white balance gains (red, blue) for a colour temperature, between its own presets (by 1/K). */
export function wbForKelvin(info: OrfInfo, kelvin: number): [number, number] {
  const p = [...info.wbPresets].sort((a, b) => a.kelvin - b.kelvin);
  if (!p.length) return info.wb;
  const m = 1e6 / kelvin;
  if (kelvin <= p[0].kelvin) return extrap(p[0], p[1] ?? p[0], m);
  if (kelvin >= p[p.length - 1].kelvin) return extrap(p[p.length - 1], p[p.length - 2] ?? p[p.length - 1], m);
  for (let i = 1; i < p.length; i++) if (kelvin <= p[i].kelvin) return lerpWb(p[i - 1], p[i], m);
  return info.wb;
}
function lerpWb(a: { kelvin: number; wb: [number, number] }, b: { kelvin: number; wb: [number, number] }, m: number): [number, number] {
  const ma = 1e6 / a.kelvin, mb = 1e6 / b.kelvin, t = mb === ma ? 0 : (m - ma) / (mb - ma);
  return [Math.exp(Math.log(a.wb[0]) + t * (Math.log(b.wb[0]) - Math.log(a.wb[0]))), Math.exp(Math.log(a.wb[1]) + t * (Math.log(b.wb[1]) - Math.log(a.wb[1])))];
}
const extrap = lerpWb;

/** The colour temperature whose preset gains come closest to these (for showing as-shot white balance in kelvin),
 *  and the tint left over (+ = the as-shot green is lower than the locus: towards magenta). */
export function kelvinForWb(info: OrfInfo, wb: [number, number]): { kelvin: number; tint: number } {
  let best = 5300, err = Infinity;
  for (let k = 2000; k <= 14000; k += 50) {
    const q = wbForKelvin(info, k), e = Math.abs(Math.log(q[0] / q[1]) - Math.log(wb[0] / wb[1]));
    if (e < err) { err = e; best = k; }
  }
  const q = wbForKelvin(info, best);
  // tint: green against the geometric mean of red and blue gains, in 1 / 0.008 stops (as the Tint slider)
  const t = Math.log2(Math.sqrt(wb[0] * wb[1]) / Math.sqrt(q[0] * q[1])) / 0.008;
  return { kelvin: best, tint: Math.round(t) };
}

/** Develop at half size: each RGGB block -> one linear sRGB pixel (0..1, may pass 1 in the highlights), with the
 *  given white balance gains (red, blue; green 1) and an extra green gain for tint; crop and orientation applied. */
export function developHalf(raw: Uint16Array, info: OrfInfo, wb: [number, number], green = 1): { w: number; h: number; rgb: Float32Array } {
  const { crop, black, white, matrix: M } = info, W = info.width;
  const w = crop.w >> 1, h = crop.h >> 1, rgb = new Float32Array(w * h * 3);
  const sc = 1 / (white - Math.min(...black));
  const gR = wb[0] * sc, gB = wb[1] * sc, gG = green * sc;
  const x0 = crop.x & ~1, y0 = crop.y & ~1;
  for (let y = 0; y < h; y++) {
    const r0 = (y0 + 2 * y) * W + x0, r1 = r0 + W;
    for (let x = 0; x < w; x++) {
      const c = 2 * x;
      const R = Math.max(0, raw[r0 + c] - black[0]) * gR;
      const G = (Math.max(0, raw[r0 + c + 1] - black[1]) + Math.max(0, raw[r1 + c] - black[2])) * 0.5 * gG;
      const B = Math.max(0, raw[r1 + c + 1] - black[3]) * gB;
      const q = (y * w + x) * 3;
      rgb[q] = M[0] * R + M[1] * G + M[2] * B;
      rgb[q + 1] = M[3] * R + M[4] * G + M[5] * B;
      rgb[q + 2] = M[6] * R + M[7] * G + M[8] * B;
    }
  }
  return orient(rgb, w, h, info.orientation);
}

/** EXIF orientation applied (1 upright, 3 turned 180°, 6 turn 90° clockwise, 8 turn 90° anticlockwise). */
function orient(rgb: Float32Array, w: number, h: number, o: number): { w: number; h: number; rgb: Float32Array } {
  if (o !== 3 && o !== 6 && o !== 8) return { w, h, rgb };
  const W2 = o === 3 ? w : h, H2 = o === 3 ? h : w, out = new Float32Array(rgb.length);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const [X, Y] = o === 3 ? [w - 1 - x, h - 1 - y] : o === 6 ? [h - 1 - y, x] : [y, w - 1 - x];
    const s = (y * w + x) * 3, d = (Y * W2 + X) * 3;
    out[d] = rgb[s]; out[d + 1] = rgb[s + 1]; out[d + 2] = rgb[s + 2];
  }
  return { w: W2, h: H2, rgb: out };
}
