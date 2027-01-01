// The colors behind the H / S / L, the Color Mix and the split toning sliders: one color for each step of the slider, as the camera makes
// it (camcolour.ts, split.ts), so the color under the thumb is the color you get.
import { angleOf, mixAndHsl } from './camcolour';
import { MIX_MAX } from './curves';
import measured from './data/measured_colour.json';
import { blueOf, cbOf, clamp01, crOf, enc, greenOf, redOf, yOf, type RGB } from './lab';
import { MIX_WHEEL } from './mixwheel';
import type { Look } from './pack';
import { OM3_CAL } from './preview';
import { SPLIT_COLOURS, SPLIT_STEPS, bendSplit, fromSteps, type Split } from './split';

export type HslKey = 'hue' | 'sat' | 'light';
const LIMIT = 5, STEPS = Array.from({ length: 2 * LIMIT + 1 }, (_, i) => i - LIMIT);
/** A swatch's share of its color: room for Saturation to go up before the color clips. */
const ROOM = 0.7;
/** The grays the split tints are shown on: where the shadow, the middle and the highlight of a photo sit. */
const GRAY = { sh: 1 / 3, tb: 0.5, hl: 2 / 3 };

const hexRgb = (hex: string) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255) as RGB;
/** Color s of the wheel turned to the angle where its sliders work fully (measured), a little muted. */
function swatch(s: number): RGB {
  const c = hexRgb(SPLIT_COLOURS[s][1]), y = yOf(...c), cb = cbOf(...c), cr = crOf(...c), by = ((measured.camera.peak[s] - angleOf(c)) * Math.PI) / 180;
  const b = ROOM * (cb * Math.cos(by) - cr * Math.sin(by)), r = ROOM * (cb * Math.sin(by) + cr * Math.cos(by));
  return [redOf(y, r), greenOf(y, b, r), blueOf(y, b)].map(clamp01) as RGB;
}
/** A look with nothing but the 12 colors' settings. */
const only = (l: Look, hue: number[], sat: number[], light: number[]): Look => ({ ...l, kind: 'colour', hue, sat, light, color_mix: undefined, swap: undefined });
const at = (v: number[], s: number, x: number) => v.map((old, i) => (i === s ? x : old));

/** Color s at each value (-5..+5) of one of its sliders; its other two stay as the look has them. */
export function hslTrack(l: Look, s: number, key: HslKey): RGB[] {
  const c = swatch(s);
  return STEPS.map((v) => mixAndHsl(only(l, ...(['hue', 'sat', 'light'] as const).map((k) => (k === key ? at(l[k], s, v) : l[k])) as [number[], number[], number[]]), c).map(clamp01) as RGB);
}
/** "Sat. All": the wheel's colors one after the other, each at the saturation of its place on the slider. */
export function satAllTrack(l: Look): RGB[] {
  const none = new Array<number>(12).fill(0);
  return STEPS.map((v, i) => mixAndHsl(only(l, none, new Array<number>(12).fill(v), none), swatch(Math.round((i * 11) / (STEPS.length - 1)))).map(clamp01) as RGB);
}

/** Muted red, green or blue (j = 0, 1, 2) at each value (-10..+10) of its Hue (k = 0) or Sat (k = 1); the rest of the mix stays. */
export function mixTrack(mix: number[], j: number, k: 0 | 1): RGB[] {
  const c = [0, 1, 2].map((i) => enc(i === j ? MIX_WHEEL.main : MIX_WHEEL.rest)) as RGB, none = new Array<number>(12).fill(0);
  return Array.from({ length: 2 * MIX_MAX + 1 }, (_, i) =>
    mixAndHsl({ kind: 'colour', hue: none, sat: none, light: none, color_mix: at(mix, 2 * j + k, i - MIX_MAX) } as Look, c).map(clamp01) as RGB);
}

const tinted = (gray: number, s: Split | undefined, balance = 0): RGB => {
  const px = new Float32Array([gray, gray, gray]);
  bendSplit(px, 1, s, OM3_CAL.split, balance);
  return [...px] as RGB;
};
/** A dark (Shadows) or light (Highlights) gray with its tint at each strength, 0..10. */
export function tintTrack(s: Split, key: 'sh' | 'hl'): RGB[] {
  return Array.from({ length: SPLIT_STEPS + 1 }, (_, n) => tinted(GRAY[key], { ...s, sh: 0, hl: 0, [key]: fromSteps(n) }));
}
/** A middle gray with the look's two tints at each Balance, -5..+5. */
export const balanceTrack = (s: Split | undefined): RGB[] => STEPS.map((b) => tinted(GRAY.tb, s, b));

/** The colors as a CSS gradient whose stops sit where the thumb's center stops (the thumb never reaches the ends). */
export function trackCss(colors: readonly RGB[], thumb = 16): string {
  const stop = (i: number) => { const t = i / (colors.length - 1); return `calc(${(thumb * (0.5 - t)).toFixed(2)}px + ${(100 * t).toFixed(2)}%)`; };
  return `linear-gradient(90deg, ${colors.map((c, i) => `rgb(${c.map((v) => Math.round(255 * v)).join(' ')}) ${stop(i)}`).join(', ')})`;
}
