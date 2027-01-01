// The OM-3's own look for a developed raw file (src/orf.ts gives linear sRGB): the camera's tone curve for Picture Mode
// Natural (contrast 0, Normal gradation), measured 2026-11-30 against the camera's own JPEGs of five of the owner's
// Natural-mode RAW+JPEG shots (ISO 200..800, daylight, overcast and indoor; the photos stay private, only this curve is
// here): the median JPEG value for each linear level, all three channels pooled. Applied to each channel, with the
// colour that adds pulled back to 70 % (the camera's JPEG is less saturated than a per-channel curve gives): mean
// difference to the camera's JPEG about ΔE 6 (4..10 by photo), against 18..28 for a plain sRGB rendering.
import { brightness } from './lab';

const X = [0, 0.0016144, 0.00187, 0.002166, 0.002509, 0.0029062, 0.0033663, 0.0038993, 0.0045166, 0.0052317, 0.00606,
  0.0070195, 0.0081308, 0.0094181, 0.010909, 0.012636, 0.014637, 0.016954, 0.019639, 0.022748, 0.026349, 0.030521,
  0.035353, 0.040951, 0.047434, 0.054944, 0.063643, 0.073719, 0.085391, 0.09891, 0.11457, 0.13271, 0.15372, 0.17806,
  0.20625, 0.2389, 0.27673, 0.32054, 0.37129, 0.43007, 0.49816, 0.57703, 0.66839, 0.77421, 0.89678, 1.0388, 1.2032];
const Y = [0, 0.0118, 0.0125, 0.014, 0.0157, 0.0185, 0.0205, 0.0235, 0.0275, 0.0392, 0.051, 0.0588, 0.0706, 0.0824,
  0.098, 0.1137, 0.1373, 0.1569, 0.1725, 0.1882, 0.2078, 0.2275, 0.251, 0.2824, 0.3176, 0.3529, 0.4078, 0.4627, 0.5176,
  0.5647, 0.6078, 0.6431, 0.6784, 0.7176, 0.7647, 0.8078, 0.8314, 0.851, 0.8784, 0.898, 0.9137, 0.9333, 0.949, 0.9647,
  0.976, 0.99, 1];
/** The colour the per-channel curve adds, kept at this share (fitted: 0.6..0.8 all within ΔE 0.1). */
export const RAW_CHROMA = 0.7;

/** A lookup table of the tone curve over linear 0..LUT_MAX (4096 steps), for speed. */
const LUT_MAX = 1.25, LUT_N = 4096;
const LUT = (() => {
  const t = new Float32Array(LUT_N + 1);
  let j = 1;
  for (let i = 0; i <= LUT_N; i++) {
    const x = (i / LUT_N) * LUT_MAX;
    while (j < X.length - 1 && X[j] < x) j++;
    const x0 = X[j - 1], x1 = X[j], f = x1 > x0 ? Math.min(1, Math.max(0, (x - x0) / (x1 - x0))) : 1;
    t[i] = x >= X[X.length - 1] ? 1 : Y[j - 1] + f * (Y[j] - Y[j - 1]);
  }
  return t;
})();

/** The camera's tone curve: linear (0..) -> display value (0..1). */
export function rawTone(x: number): number {
  if (!(x > 0)) return 0;
  if (x >= LUT_MAX) return 1;
  const p = (x / LUT_MAX) * LUT_N, i = p | 0, f = p - i;
  return LUT[i] + f * (LUT[i + 1] - LUT[i]);
}

/** Linear sRGB (as orf.ts develops it) -> RGBA 0..255 with the camera's look. */
export function rawToRgba(rgb: Float32Array, w: number, h: number): Uint8ClampedArray<ArrayBuffer> {
  const out = new Uint8ClampedArray(w * h * 4), k = RAW_CHROMA;
  for (let i = 0, j = 0; i < w * h * 3; i += 3, j += 4) {
    const r = rgb[i], g = rgb[i + 1], b = rgb[i + 2];
    const y = rawTone(brightness(r, g, b));
    out[j] = 255 * (y + k * (rawTone(r) - y)) + 0.5;
    out[j + 1] = 255 * (y + k * (rawTone(g) - y)) + 0.5;
    out[j + 2] = 255 * (y + k * (rawTone(b) - y)) + 0.5;
    out[j + 3] = 255;
  }
  return out;
}
