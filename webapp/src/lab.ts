// The color math the preview's modules share, with no other imports: sRGB and light, and the JPEG's Y / Cb / Cr.
// Values are 0..1.
export type RGB = [number, number, number];

export const clamp = (x: number, lo: number, hi: number) => (x < lo ? lo : x > hi ? hi : x);
export const clamp01 = (x: number) => clamp(x, 0, 1);

/** sRGB to light, and back. */
export const dec = (x: number) => (x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4));
export const enc = (x: number) => (x <= 0.0031308 ? 12.92 * x : 1.055 * Math.pow(x, 1 / 2.4) - 0.055);

/** The JPEG's Y, Cb and Cr of R, G, B, and back. One number a call, so a loop over a photo makes no arrays. */
export const yOf = (r: number, g: number, b: number) => 0.299 * r + 0.587 * g + 0.114 * b;
export const cbOf = (r: number, g: number, b: number) => -0.168736 * r - 0.331264 * g + 0.5 * b;
export const crOf = (r: number, g: number, b: number) => 0.5 * r - 0.418688 * g - 0.081312 * b;
export const redOf = (y: number, cr: number) => y + 1.402 * cr;
export const greenOf = (y: number, cb: number, cr: number) => y - 0.344136 * cb - 0.714136 * cr;
export const blueOf = (y: number, cb: number) => y + 1.772 * cb;
