// The Color Mix page's wheel, as the camera draws it. Keep the numbers in sync with firmware/rgbpics.py (MX_*).

import { MIX_MAX, mixMatrix } from './curves';
import { clamp, clamp01, enc } from './lab';
import { apply } from './matrix';

export const MIX_WHEEL = {
  size: 320, start: [30, 150, -90], degStep: 5, r0: 87, rStep: 327 / 64, grey: 219, sat: [0.05, 0.62], alpha: [34, 128, 86],
  main: 0.6, rest: 0.21, mark: [4, 0.75], rim: [148.5, 10.3], shadow: [0.37, 11, 1.8], divider: [1, 100, 0.86],
} as const;
const W = MIX_WHEEL;

/** A color's dot (0 red, 1 green, 2 blue) in the wheel's picture, y down. */
export function mixDot(j: number, hue: number, sat: number): [number, number] {
  const a = ((W.start[j] + W.degStep * hue) * Math.PI) / 180, r = W.r0 + W.rStep * sat;
  return [W.size / 2 + r * Math.cos(a), W.size / 2 - r * Math.sin(a)];
}

/** The full color of the hue Color Mix gives a muted color j at a hue step. */
export function mixHue(j: number, hue: number): [number, number, number] {
  const muted = [0, 1, 2].map((c) => (c === j ? W.main : W.rest)), first = Math.min(Math.floor(hue), MIX_MAX - 1);
  const at = (step: number) => {
    const v = [0, 0, 0, 0, 0, 0]; v[2 * j] = step;
    return apply(mixMatrix(v), muted);
  };
  const below = at(first), above = at(first + 1), lin = below.map((v, c) => v + (hue - first) * (above[c] - v));   // between two steps: between their colors
  const c = lin.map(enc), hi = Math.max(...c), lo = Math.min(...c);
  return c.map((v) => Math.round((W.grey * (v - lo)) / (hi - lo))) as [number, number, number];
}

/** The gradient, the rim and its shadow, R, G, B, A, the top row first; the lines over them are the page's. */
export function mixWheelPixels(): Uint8ClampedArray<ArrayBuffer> {
  const n = W.size, px = new Uint8ClampedArray(4 * n * n), mid = (n - 1) / 2, [a0, a1, full] = W.alpha, [s0, s1] = W.sat;
  const [corner, width] = W.rim, [dark, reach, power] = W.shadow, side = corner * Math.cos(Math.PI / 12), cover = (v: number) => clamp01(v + 0.5);
  const mixed = (v: number, k: number) => v * k + W.grey * (1 - k);
  const hues = [0, 1, 2].map((j) => Array.from({ length: 241 }, (_, i) => mixHue(j, clamp((i / 2 - 60) / W.degStep, -MIX_MAX, MIX_MAX))));
  for (let row = 0; row < n; row++) for (let col = 0; col < n; col++) {
    const x = col - mid, y = mid - row, r = Math.hypot(x, y);
    const deg = ((Math.atan2(y, x) * 180) / Math.PI + 390) % 360, out = r * Math.cos((((deg % 30) - 15) * Math.PI) / 180) - side;   // out past the nearest of the 12 sides
    if (out > reach) continue;
    const j = Math.min(2, Math.floor(deg / 120));   // from red's third's start
    const c = hues[j][Math.round(2 * (deg - 120 * j))];
    const k = Math.max(s0, s0 + (s1 - s0) * (r - W.r0 + MIX_MAX * W.rStep) / (2 * MIX_MAX * W.rStep)), t = Math.min(1, r / full);
    const rim = cover(out + width), inside = cover(-out), under = ((a0 + (a1 - a0) * t * t * (3 - 2 * t)) / 255) * (1 - rim), a = under + rim;
    const alpha = a * inside + (1 - inside) * dark * clamp01(1 - out / reach) ** power;
    px.set([...c.map((v) => ((mixed(v, k) * under + mixed(v, s1) * rim) * inside) / alpha), 255 * alpha], 4 * (row * n + col));
  }
  return px;
}
