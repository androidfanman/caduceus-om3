// Exposure, for the preview only (owner 2026-12-02: "an exposure slider ... so I can see how the film sims look
// under/over exposed"; it "wont translate to the camera in anyway"). Nothing of it goes into looks, links, files or the
// card. The photo is made lighter or darker before the film is put on, as if shot that many stops over or under: its
// colours to linear light, times 2^EV, back (what goes past white clips, as in a JPEG).

/** sRGB value (0–255) → the value after `stops` of exposure, for every input value. */
export function exposureLut(stops: number): Uint8ClampedArray {
  const lut = new Uint8ClampedArray(256), k = 2 ** stops;
  for (let i = 0; i < 256; i++) {
    const c = i / 255, lin = c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
    const o = Math.min(1, lin * k), s = o <= 0.0031308 ? o * 12.92 : 1.055 * o ** (1 / 2.4) - 0.055;
    lut[i] = Math.round(s * 255);
  }
  return lut;
}

const kept = new WeakMap<ImageData, { stops: number; img: ImageData }>();
/** The photo at `stops` of exposure (the photo itself at 0); one copy kept per photo. */
export function exposed(d: ImageData, stops: number): ImageData {
  if (!stops) return d;
  const have = kept.get(d);
  if (have && have.stops === stops) return have.img;
  const lut = exposureLut(stops), o = d.data, out = new ImageData(d.width, d.height), p = out.data;
  for (let i = 0; i < o.length; i += 4) { p[i] = lut[o[i]]; p[i + 1] = lut[o[i + 1]]; p[i + 2] = lut[o[i + 2]]; p[i + 3] = o[i + 3]; }
  kept.set(d, { stops, img: out });
  return out;
}

/** "+1 1/3 EV", "−2/3 EV", "0 EV". */
export function evLabel(v: number): string {
  if (!v) return '0 EV';
  const n = Math.abs(v), whole = Math.floor(n + 1e-9), third = Math.round((n - whole) * 3);
  return `${v > 0 ? '+' : '−'}${whole || ''}${third ? `${whole ? ' ' : ''}${third}/3` : ''} EV`;
}
