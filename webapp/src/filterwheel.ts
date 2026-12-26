// The Color Filter page's wheel, as the camera draws it for B&W (stock page, item 5396; measured in firmware 1.1, see
// research/notes/2026-12-24-the-color-filter-page-s-wheel.md). Drawn here from numbers: no camera graphics.

/** The filters clockwise from the top, 40 degrees apart, in the camera's order (curves.ts BW_FILTERS numbers). */
export const FILTER_ORDER = [0, 1, 2, 3, 6, 7, 8, 4, 5] as const;
export const FILTER_WHEEL = {
  size: 312, step: 40,
  level: [0, 48, 94, 140],                            // the knob's distance from the center at level Off, +1, +2, +3
  rim: [134, 145.5], shadow: [0.27, 10, 1.6],         // inner and outer edge; the shadow's darkness, reach and fall-off
  color: [                                            // the rim at 10, 30, 50 ... 350 degrees clockwise from the top
    [185, 196, 53], [193, 185, 54], [199, 162, 57], [200, 130, 60], [200, 98, 63], [199, 76, 70], [193, 62, 88], [179, 58, 118], [148, 60, 148],
    [106, 73, 173], [76, 101, 184], [62, 139, 177], [60, 170, 153], [69, 188, 119], [91, 196, 86], [121, 199, 68], [150, 200, 58], [171, 199, 54]],
  middle: [168, 159, 138], tint: 0.86, dark: [0.48, 2.6],   // the inside: gray in the center, tinted and darker toward the rim
  tick: [132, 146], bar: 8, dot: 2.6,
} as const;
const W = FILTER_WHEEL, clamp = (v: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, v));

/** Where the knob sits for a filter and level, in the wheel's picture, y down. */
export function filterKnob(filter: number, level: number): [number, number] {
  const a = (FILTER_ORDER.indexOf(filter as 0) * W.step * Math.PI) / 180, r = W.level[level];
  return [W.size / 2 + r * Math.sin(a), W.size / 2 - r * Math.cos(a)];
}

/** The filter and level nearest a point of the picture (for a click or a drag). */
export function filterAt(x: number, y: number): { filter: number; level: number } {
  const dx = x - W.size / 2, dy = W.size / 2 - y, r = Math.hypot(dx, dy);
  const turn = (Math.atan2(dx, dy) * 180) / Math.PI + 360, spoke = Math.round(turn / W.step) % FILTER_ORDER.length;
  const off = W.level.map((at) => Math.abs(at - r)), level = off.indexOf(Math.min(...off));
  return { filter: FILTER_ORDER[spoke], level };
}

/** The rim's color at an angle, degrees clockwise from the top. */
export function filterHue(deg: number): [number, number, number] {
  const n = W.color.length, at = (((deg - 10) / 20) % n + n) % n, i = Math.floor(at);
  return W.color[i].map((v, k) => v + (W.color[(i + 1) % n][k] - v) * (at - i)) as [number, number, number];
}

/** The rim, its shadow and the inside, R, G, B, A, the top row first. The inside has the filters' colors, or is dark on None. */
export function filterWheelPixels(colored: boolean): Uint8ClampedArray<ArrayBuffer> {
  const n = W.size, px = new Uint8ClampedArray(4 * n * n), mid = (n - 1) / 2, [r0, r1] = W.rim, [dark, reach, power] = W.shadow;
  const hues = Array.from({ length: 720 }, (_, i) => filterHue(i / 2)), cover = (v: number) => clamp(v + 0.5, 0, 1);
  for (let row = 0; row < n; row++) for (let col = 0; col < n; col++) {
    const x = col - mid, y = mid - row, r = Math.hypot(x, y);
    if (r > r1 + reach) continue;
    const c = hues[Math.round(((Math.atan2(x, y) * 180) / Math.PI + 360) * 2) % 720], t = Math.min(1, r / r0);
    const rim = cover(r - r0), inside = cover(r1 - r);
    const ground = colored ? W.middle.map((v, i) => (v + (c[i] * W.tint - v) * t * t * (3 - 2 * t)) * (1 - W.dark[0] * t ** W.dark[1])) : [0, 0, 0];
    const see = colored ? 0.22 + 0.69 * Math.sin((Math.min(1, t * 1.05) * Math.PI) / 2) ** 1.5 : 0.21 + 0.16 * t ** 2;
    const under = see * (1 - rim), a = under + rim, shade = (1 - inside) * dark * clamp(1 - (r - r1) / reach, 0, 1) ** power, alpha = a * inside + shade;
    px.set([...c.map((v, i) => ((ground[i] * under + v * rim) * inside) / alpha), 255 * alpha], 4 * (row * n + col));
  }
  return px;
}
