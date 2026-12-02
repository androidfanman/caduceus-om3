// Raw files in "Your photos": the OM-3's .ORF (src/orf.ts) and DNG (src/dng.ts: DxO PureRAW, Adobe DNG Converter,
// cameras that shoot DNG), behind one face for the preview: the as-shot white balance, the white balance for a colour
// temperature, kelvin and tint for some gains, and the development to linear sRGB (src/rawlook.ts gives it the
// camera's look). White balance is red and blue gains with green 1, as the ORF stores it; Tint scales red and blue
// together, 0.008 stops a step.

import { camToSrgb, decodeDng, isDng, neutralForXy, planckXy, readDng, type DngInfo, type DngPreview } from './dng';
import { decodeOrf, developHalf, kelvinForWb as orfKelvin, readOrf, wbForKelvin as orfWb, type OrfInfo } from './orf';

export type Gains = [number, number];

export class RawError extends Error {}

/** A raw file's name (by its extension). */
export const isRawName = (name: string) => /\.(orf|dng)$/i.test(name);

/** What the white balance controls need. */
export interface RawHead {
  kind: 'orf' | 'dng';
  asShot: Gains;
  wbForKelvin(kelvin: number): Gains;
  kelvinForWb(wb: Gains): { kelvin: number; tint: number };
  /** Camera colours, white-balanced with these gains -> linear sRGB. */
  matrix(wb: Gains): number[];
}
/** A raw file read whole: it can be developed. */
export interface RawPhoto extends RawHead {
  /** Linear sRGB (0..1, may pass 1), about half size, upright. */
  develop(wb: Gains, green?: number): { w: number; h: number; rgb: Float32Array };
}
/** A DNG that can't be developed here: its own JPEG preview stands in, when it has one big enough. */
export type RawPreviewOnly = DngPreview;

/** A preview smaller than this (long side) is no use as the photo. */
export const MIN_PREVIEW = 1000;

/** The white balance notes of a raw file (the start of an ORF is enough; a DNG is read whole), or the preview to show
 *  for a DNG that can't be developed. Throws RawError with a message for files that can't be read at all. */
export function rawHead(buf: ArrayBuffer, name: string): RawHead | RawPreviewOnly {
  try {
    if (/\.dng$/i.test(name) || isDng(buf)) {
      const d = readDng(buf);
      if ('why' in d) return d;
      return dngHead(d);
    }
    return orfHead(readOrf(buf));
  } catch (e) { throw e instanceof RawError ? e : new RawError(`${name}: ${(e as Error).message}`); }
}

/** A raw file read whole, ready to develop (it must be one rawHead didn't send to its preview). */
export function rawOpen(buf: ArrayBuffer, name: string): RawPhoto {
  const h = rawHead(buf, name);
  if ('why' in h) throw new RawError(`${name}: ${h.why}`);
  try {
    if (h.kind === 'orf') {
      const info = readOrf(buf), data = decodeOrf(buf, info);
      return { ...h, develop: (wb, green = 1) => developHalf(data, info, wb, green) };
    }
    const info = readDng(buf) as DngInfo, d = decodeDng(buf, info);
    return { ...h, develop: (wb, green = 1) => developDng(d, info, wb, green, h.matrix(wb)) };
  } catch (e) { throw new RawError(`${name}: ${(e as Error).message}`); }
}

function orfHead(info: OrfInfo): RawHead {
  return { kind: 'orf', asShot: info.wb, wbForKelvin: (k) => orfWb(info, k), kelvinForWb: (wb) => orfKelvin(info, wb), matrix: () => info.matrix };
}

function dngHead(info: DngInfo): RawHead {
  const wbForKelvin = (k: number): Gains => { const n = neutralForXy(info, planckXy(k), k); return [1 / n[0], 1 / n[2]]; };
  const kelvinForWb = (wb: Gains) => searchKelvin(wbForKelvin, wb);
  let asShot: Gains;
  if (info.neutral) asShot = [1 / info.neutral[0], 1 / info.neutral[2]];
  else if (info.whiteXY) {
    // the white point given as xy: its temperature found by matching the xy, then its neutral at that temperature
    let best = 5500, err = Infinity;
    for (let k = 2000; k <= 14000; k += 50) { const p = planckXy(k), e = Math.hypot(p[0] - info.whiteXY[0], p[1] - info.whiteXY[1]); if (e < err) { err = e; best = k; } }
    const n = neutralForXy(info, info.whiteXY, best); asShot = [1 / n[0], 1 / n[2]];
  } else asShot = wbForKelvin(5500);
  return { kind: 'dng', asShot, wbForKelvin, kelvinForWb, matrix: (wb) => camToSrgb(info, kelvinForWb(wb).kelvin) };
}

/** The kelvin whose gains have the same red : blue as these (2000..14000 K, 50 K steps), and the tint left over
 *  (+ = more red and blue than the locus: towards magenta), as the Temperature / Tint sliders show them. */
export function searchKelvin(wbForKelvin: (k: number) => Gains, wb: Gains): { kelvin: number; tint: number } {
  let best = 5300, err = Infinity;
  for (let k = 2000; k <= 14000; k += 50) {
    const q = wbForKelvin(k), e = Math.abs(Math.log(q[0] / q[1]) - Math.log(wb[0] / wb[1]));
    if (e < err) { err = e; best = k; }
  }
  const q = wbForKelvin(best);
  return { kelvin: best, tint: Math.round(Math.log2(Math.sqrt(wb[0] * wb[1]) / Math.sqrt(q[0] * q[1])) / 0.008) };
}

/** A decoded DNG developed: black off, scaled to the white level, the gains, the colour matrix, turned upright. */
export function developDng(d: { w: number; h: number; cam: Uint16Array }, info: Pick<DngInfo, 'black' | 'white' | 'orientation'>, wb: Gains, green: number, M: number[]): { w: number; h: number; rgb: Float32Array } {
  const { w, h, cam } = d, rgb = new Float32Array(w * h * 3), [b0, b1, b2] = info.black;
  const gR = wb[0] / (info.white - b0), gG = green / (info.white - b1), gB = wb[1] / (info.white - b2);
  for (let i = 0; i < cam.length; i += 3) {
    const R = Math.max(0, cam[i] - b0) * gR, G = Math.max(0, cam[i + 1] - b1) * gG, B = Math.max(0, cam[i + 2] - b2) * gB;
    rgb[i] = M[0] * R + M[1] * G + M[2] * B;
    rgb[i + 1] = M[3] * R + M[4] * G + M[5] * B;
    rgb[i + 2] = M[6] * R + M[7] * G + M[8] * B;
  }
  return orient(rgb, w, h, info.orientation);
}

/** EXIF orientation applied (2..8). */
export function orient(rgb: Float32Array, w: number, h: number, o: number): { w: number; h: number; rgb: Float32Array } {
  if (o < 2 || o > 8) return { w, h, rgb };
  const turned = o >= 5, W2 = turned ? h : w, H2 = turned ? w : h, out = new Float32Array(rgb.length);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let X: number, Y: number;
    switch (o) {
      case 2: X = w - 1 - x; Y = y; break;
      case 3: X = w - 1 - x; Y = h - 1 - y; break;
      case 4: X = x; Y = h - 1 - y; break;
      case 5: X = y; Y = x; break;
      case 6: X = h - 1 - y; Y = x; break;
      case 7: X = h - 1 - y; Y = w - 1 - x; break;
      default: X = y; Y = w - 1 - x;   // 8
    }
    const s = (y * w + x) * 3, t = (Y * W2 + X) * 3;
    out[t] = rgb[s]; out[t + 1] = rgb[s + 1]; out[t + 2] = rgb[s + 2];
  }
  return { w: W2, h: H2, rgb: out };
}

