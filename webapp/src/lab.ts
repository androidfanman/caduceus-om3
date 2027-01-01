// The color math every module shares, with no other imports: sRGB and light, HSV, the JPEG's Y / Cb / Cr, CIE Lab and CIEDE2000.
// Its Python twin is research/sl-steps/color_space.py. Values are 0..1.
export type RGB = [number, number, number];

export const clamp = (x: number, lo: number, hi: number) => (x < lo ? lo : x > hi ? hi : x);
export const clamp01 = (x: number) => clamp(x, 0, 1);

/** sRGB to light, and back. */
export const dec = (x: number) => (x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4));
export const enc = (x: number) => (x <= 0.0031308 ? 12.92 * x : 1.055 * Math.pow(x, 1 / 2.4) - 0.055);
/** The brightness of linear sRGB (CIE Y). */
export const brightness = (r: number, g: number, b: number) => 0.2126 * r + 0.7152 * g + 0.0722 * b;

/** The JPEG's Y, Cb and Cr of R, G, B, and back. One number a call, so a loop over a photo makes no arrays. */
export const yOf = (r: number, g: number, b: number) => 0.299 * r + 0.587 * g + 0.114 * b;
export const cbOf = (r: number, g: number, b: number) => -0.168736 * r - 0.331264 * g + 0.5 * b;
export const crOf = (r: number, g: number, b: number) => 0.5 * r - 0.418688 * g - 0.081312 * b;
export const redOf = (y: number, cr: number) => y + 1.402 * cr;
export const greenOf = (y: number, cb: number, cr: number) => y - 0.344136 * cb - 0.714136 * cr;
export const blueOf = (y: number, cb: number) => y + 1.772 * cb;

export function hsvToRgb(h: number, s: number, v: number): RGB {
  h = ((h % 360) + 360) % 360;
  const f = (n: number) => { const k = (n + h / 60) % 6; return v - v * s * Math.max(0, Math.min(k, 4 - k, 1)); };
  return [f(5), f(3), f(1)];
}
export function rgbToHsv([r, g, b]: RGB): RGB {
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn;
  let h = 0;
  if (d > 1e-9) h = mx === r ? 60 * (((g - b) / d) % 6) : mx === g ? 60 * ((b - r) / d + 2) : 60 * ((r - g) / d + 4);
  return [(h + 360) % 360, mx > 1e-9 ? d / mx : 0, mx];
}
/** sRGB (0..1) -> CIE Lab (D65). */
export const lab = (c: RGB): RGB => labOfLight(dec(c[0]), dec(c[1]), dec(c[2]));
/** CIE L*a*b* of linear light. */
export function labOfLight(r: number, g: number, b: number): RGB {
  const X = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047, Y = brightness(r, g, b), Z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;
  const f = (t: number) => (t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116);
  return [116 * f(Y) - 16, 500 * (f(X) - f(Y)), 200 * (f(Y) - f(Z))];
}
/** CIEDE2000 between two Lab colors. */
export function de2000([l1, a1, b1]: RGB, [l2, a2, b2]: RGB): number {
  const rad = Math.PI / 180, far = 25 ** 7, mean = ((Math.hypot(a1, b1) + Math.hypot(a2, b2)) / 2) ** 7;
  const g = 1 + (1 - Math.sqrt(mean / (mean + far))) / 2;
  const c1 = Math.hypot(a1 * g, b1), c2 = Math.hypot(a2 * g, b2), turn = (y: number, x: number) => ((Math.atan2(y, x) / rad) + 360) % 360;
  const h1 = turn(b1, a1 * g), h2 = turn(b2, a2 * g), gray = c1 * c2 === 0;
  const by = gray ? 0 : ((h2 - h1 + 540) % 360) - 180, dh = 2 * Math.sqrt(c1 * c2) * Math.sin((by / 2) * rad);
  const l = (l1 + l2) / 2, c = (c1 + c2) / 2, h = gray ? h1 + h2 : (h1 + by / 2 + 360) % 360, cos = (d: number) => Math.cos(d * rad);
  const t = 1 - 0.17 * cos(h - 30) + 0.24 * cos(2 * h) + 0.32 * cos(3 * h + 6) - 0.2 * cos(4 * h - 63);
  const sl = 1 + (0.015 * (l - 50) ** 2) / Math.sqrt(20 + (l - 50) ** 2), sc = 1 + 0.045 * c, sh = 1 + 0.015 * c * t;
  const rt = -2 * Math.sqrt(c ** 7 / (c ** 7 + far)) * Math.sin(60 * Math.exp(-(((h - 275) / 25) ** 2)) * rad);
  const dc = (c2 - c1) / sc;
  return Math.sqrt(((l2 - l1) / sl) ** 2 + dc ** 2 + (dh / sh) ** 2 + (rt * dc * dh) / sh);
}
