// LookLab's own wheel for the Color wheel (HSL) and Split toning panels: a disc of the 12 colors, gray in the middle and
// stronger toward a solid rim, in the style of the Color Mix wheel. Drawn from the numbers here: no camera graphics.
import { SPLIT_COLOURS, SPLIT_STEPS } from './split';

export const HSL_WHEEL = {
  size: 290, rim: [114, 122],                          // the picture's side; the rim's inner and outer edge
  zero: 64, reach: 34,                                 // HSL: the distance from the center at 0, and how far 5 steps move it
  tint: 100,                                           // Split toning: the distance from the center at strength 10
  gray: 205, color: [0.1, 0.85], alpha: [0.14, 0.62],  // the inside, center to rim: the color's share and how solid it is
  shadow: [0.45, 9], limit: 5,
} as const;
const W = HSL_WHEEL, C = W.size / 2, SECTOR = Math.PI / 6;

/** A point at an angle (radians clockwise from the top) and a distance from the center, y down. */
export const wheelPoint = (a: number, r: number): [number, number] => [C + r * Math.sin(a), C - r * Math.cos(a)];
/** Color i's dot at a Hue / Saturation / Luminance value, -5..+5. */
export const hslDot = (i: number, v: number) => wheelPoint(i * SECTOR, W.zero + (v / W.limit) * W.reach);
/** The tint's dot: its color's direction, further out for a higher strength, 0..10. */
export const tintDot = (i: number, n: number) => wheelPoint(i * SECTOR, (n / SPLIT_STEPS) * W.tint);
/** The color, the HSL value and the tint strength at a point of the picture (not limited to the sliders' ends). */
export function wheelAt(x: number, y: number): { i: number; r: number; hsl: number; tint: number } {
  const r = Math.hypot(x - C, y - C), a = Math.atan2(x - C, C - y);
  return { i: (Math.round(a / SECTOR) + 12) % 12, r, hsl: Math.round(((r - W.zero) / W.reach) * W.limit) || 0, tint: Math.round((r / W.tint) * SPLIT_STEPS) };
}
/** Color i's slice of the disc, as an SVG path. */
export function slicePath(i: number): string {
  const [a, b] = [-0.5, 0.5].map((d) => wheelPoint((i + d) * SECTOR, W.rim[1]).map((v) => v.toFixed(2)).join(','));
  return `M${C},${C}L${a}A${W.rim[1]},${W.rim[1]} 0 0 1 ${b}Z`;
}

/** The disc, its rim and a soft shadow round it, R, G, B, A, the top row first; `scale` picture pixels for each unit. */
export function hslWheelPixels(scale = 2): Uint8ClampedArray<ArrayBuffer> {
  const n = W.size * scale, px = new Uint8ClampedArray(4 * n * n), mid = (n - 1) / 2, [r0, r1] = W.rim, [dark, reach] = W.shadow;
  const rgb = SPLIT_COLOURS.map(([, hex]) => [1, 3, 5].map((k) => parseInt(hex.slice(k, k + 2), 16)));
  const HUES = 1440, hues = new Float32Array(3 * HUES);
  for (let h = 0; h < HUES; h++) {
    const s = (h * 12) / HUES, i = Math.floor(s), f = s - i, t = f * f * (3 - 2 * f);   // each color holds the middle of its slice
    for (let k = 0; k < 3; k++) hues[3 * h + k] = rgb[i][k] + (rgb[(i + 1) % 12][k] - rgb[i][k]) * t;
  }
  const cover = (d: number) => Math.max(0, Math.min(1, d * scale + 0.5));               // smooth edges
  for (let row = 0, p = 0; row < n; row++) for (let col = 0; col < n; col++, p += 4) {
    const x = (col - mid) / scale, y = (mid - row) / scale, r = Math.sqrt(x * x + y * y);
    if (r >= r1 + reach) continue;
    const h = 3 * (Math.round((Math.atan2(x, y) / (2 * Math.PI) + 1) * HUES) % HUES), t = Math.min(1, r / r0);
    const rim = cover(r - r0), inside = cover(r1 - r), share = W.color[0] + (W.color[1] - W.color[0]) * t, k = share + (1 - share) * rim;
    const a = (W.alpha[0] + (W.alpha[1] - W.alpha[0]) * t * t) * (1 - rim) + rim, out = Math.max(0, 1 - Math.max(0, r - r1) / reach);
    const alpha = a * inside + (1 - inside) * dark * out * out;
    for (let c = 0; c < 3; c++) px[p + c] = ((hues[h + c] * k + W.gray * (1 - k)) * a * inside) / alpha;
    px[p + 3] = 255 * alpha;
  }
  return px;
}
