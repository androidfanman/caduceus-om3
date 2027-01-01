// Color Mix values made for firmware up to v0.42 (-7..+7, steps of 8 / 256 in the camera's own colors) and the new ones
// (-10..+10, steps of 10 on Lightroom's Calibration sliders), each way. Reference: research/sl-steps/color_mix.py, which also
// converts the films (webapp/scripts/films.py), so a look and its film stay alike.
import { MIX_MAX, MIX_NUMBERS as N, MIX_N, mixMatrix, parseMix } from './curves';
import { clamp, clamp01, de2000, dec, hsvToRgb, labOfLight, type RGB } from './lab';
import { apply, I3, primaryShift, type Matrix } from './matrix';

/** The 3 x 3 firmware up to v0.42 makes of a mix. */
export function oldMixMatrix(v: number[]): Matrix {
  const u = N.old_unit / 256;
  return primaryShift(I3.map((j) => u * (v[2 * j] - v[2 * j + 1])), I3.map((j) => u * (-v[2 * j] - v[2 * j + 1])));
}

/** What two matrices are compared on, in light: 12 hues, muted and stronger, a gray and two skins. */
const LIGHT = [...Array.from({ length: 12 }, (_, i) => [hsvToRgb(30 * i, 0.3, 0.65), hsvToRgb(30 * i, 0.6, 0.65)]).flat(),
  [0.5, 0.5, 0.5], [0.8, 0.6, 0.5], [0.4, 0.25, 0.2]].map((c) => c.map(dec));

const seen = (m: Matrix): RGB[] => LIGHT.map((c) => labOfLight(...(apply(m, c).map(clamp01) as RGB)));
const apart = (a: RGB[], b: RGB[]) => a.reduce((s, x, i) => s + de2000(x, b[i]), 0) / a.length;

/** The straight map, as the camera converts (firmware mx_new), then one step of one value at a time while it comes closer. */
function nearest(v: number[], target: Matrix, map: number[][], make: (v: number[]) => Matrix, top: number): { mix: number[]; off: number } {
  const want = seen(target), half = 1 << (N.map_shift - 1);
  let mix = map.map((r) => clamp((r.reduce((s, a, i) => s + a * v[i], half)) >> N.map_shift, -top, top)), off = apart(want, seen(make(mix)));
  for (;;) {
    let best: number[] | undefined, far = off - 1e-9;
    for (let i = 0; i < MIX_N; i++) for (const d of [-1, 1]) {
      const w = mix.slice(); w[i] += d;
      if (Math.abs(w[i]) > top) continue;
      const e = apart(want, seen(make(w)));
      if (e < far) { far = e; best = w; }
    }
    if (!best) return { mix, off };
    mix = best; off = far;
  }
}

/** A mix made for firmware up to v0.42 in the new steps, or undefined when flat or malformed. */
export function mixFromOld(v: unknown): number[] | undefined {
  const old = parseMix(v, N.old_max);
  return old && parseMix(nearest(old, oldMixMatrix(old), N.old_to_new, mixMatrix, MIX_MAX).mix);
}
/** The mix for the files of firmware up to v0.42, and how far its colors then are from the look's (CIEDE2000, a mean). */
export const mixForOld = (v: number[]) => nearest(v, mixMatrix(v), N.new_to_old, oldMixMatrix, N.old_max);
/** From this difference on, older firmware is said not to have the look's Color Mix. */
export const MIX_OFF = 1;
