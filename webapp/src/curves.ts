// Per-film R / G / B tone curves (Caduceus for OM-3, branch feature/rgb-curves, camera-tested test 4, 2026-11-15).
// Each channel has 5 points at 0 / 25 / 50 / 75 / 100 % of the camera's 12-bit gamma output, each an offset of
// -7..+7 steps of 48 (1.2 % of full scale). The camera bends its R, G and B gamma tables by a cubic (Catmull-Rom) through
// the points (firmware cv_prm / cv_d in st_run, in the same pass as split toning); this is the same integer maths as
// research/rgbcurves/model.py, bit for bit. Not in LOOKS.BIN or the photo code yet: set on the camera's RGB row.
import mixNumbers from './data/color_mix.json';
import { I3, mul, primaryShift, type Matrix } from './matrix';
import type { Look } from './pack';
import bwf from './data/bwfilters.json';

export type Channel = 'r' | 'g' | 'b';
export interface RgbCurves { r: number[]; g: number[]; b: number[] }   // 5 offsets each, -7..7
export const CURVE_POINTS = 5, CURVE_MAX = 7, CURVE_STEP = 48;
export const CHANNELS: Channel[] = ['r', 'g', 'b'];
const X = [0, 1024, 2048, 3072, 4096];
const H = [1024, 1024, 1024, 1024];
const INV = H.map((h) => Math.trunc((1 << 24) / h));

const tdiv = (a: number, b: number) => Math.trunc(a / b);   // the CPU's div: truncates toward zero
export const flatCurves = (): RgbCurves => ({ r: [0, 0, 0, 0, 0], g: [0, 0, 0, 0, 0], b: [0, 0, 0, 0, 0] });
export const curveIsFlat = (v: number[]) => v.every((x) => !x);
export const hasCurves = (l: Look) => !!l.rgb && CHANNELS.some((c) => !curveIsFlat(l.rgb![c]));

/** A channel's 5 offsets -> the firmware's block (Y[5], A[4], B[4]). */
function prm(v: number[]) {
  const Y = v.map((x) => Math.max(-CURVE_MAX, Math.min(CURVE_MAX, x)) * CURVE_STEP);
  const d = [0, 1, 2, 3].map((i) => tdiv((Y[i + 1] - Y[i]) * 4096, H[i]));
  const m = [d[0], (d[0] + d[1]) >> 1, (d[1] + d[2]) >> 1, (d[2] + d[3]) >> 1, d[3]];   // Catmull-Rom tangents
  return { Y, A: [0, 1, 2, 3].map((i) => (H[i] * m[i]) >> 12), B: [0, 1, 2, 3].map((i) => (H[i] * m[i + 1]) >> 12) };
}

/** The curve's change D(t) at a 12-bit table value t (0..4095), as the camera. */
export function curveDelta(v: number[]): (t: number) => number {
  if (curveIsFlat(v)) return () => 0;
  const { Y, A, B } = prm(v);
  return (t: number) => {
    t = Math.max(0, Math.min(4095, Math.round(t)));
    const i = Math.min(3, t >> 10);
    const s = ((t - X[i]) * INV[i]) >> 12, s2 = (s * s) >> 12, s3 = (s2 * s) >> 12;
    const h00 = 2 * s3 - 3 * s2 + 4096, h10 = s3 - 2 * s2 + s, h01 = 3 * s2 - 2 * s3, h11 = s3 - s2;
    return Math.floor((h00 * Y[i] + h10 * A[i] + h01 * Y[i + 1] + h11 * B[i]) / 4096);   // asr 12
  };
}

/** A parsed `rgb` field, or undefined when missing, flat or malformed. */
export function parseCurves(v: unknown): RgbCurves | undefined {
  if (!v || typeof v !== 'object') return undefined;
  const o = v as Record<string, unknown>, out = flatCurves();
  for (const c of CHANNELS) {
    const a = o[c];
    if (a === undefined) continue;
    if (!Array.isArray(a) || a.length !== CURVE_POINTS || !a.every((x) => Number.isInteger(x) && Math.abs(x) <= CURVE_MAX)) return undefined;
    out[c] = a.slice();
  }
  return CHANNELS.some((c) => !curveIsFlat(out[c])) ? out : undefined;
}

// Color Mix per film: for red, green and blue a hue and a saturation, -10..+10 each, stored [hue R, sat R, hue G, sat G,
// hue B, sat B]. One step is 10 on Lightroom's Calibration slider for that primary. Hue moves the color toward the next one
// (red -> yellow, green -> cyan, blue -> purple), saturation makes it stronger. The camera puts a 3 x 3 of ours into its
// own color matrix, before the curves, split toning and the 12 colors: the camera's light to Lightroom's, Lightroom's hue,
// its saturation, and back, each row summing to 1, so grays stay gray (firmware mx_mat, research/sl-steps/color_mix.py, which
// makes the numbers). Up to firmware v0.42 a mix had other steps: mixsteps.ts.
export const MIX_NUMBERS = mixNumbers;
export const MIX_N = 6, MIX_MAX = mixNumbers.max;
export const flatMix = (): number[] => [0, 0, 0, 0, 0, 0];

/** Color Channels (the camera's Picture Mode row, Channel Swap in the code and formats): 1 R-G, 2 G-B, 3 R-B swap two
 *  channels, 4 GBR and 5 BRG turn the three round (absent = Off). Output channel i takes the camera's channel p[i],
 *  before the colour mix (ours = Mix x P). 6 and up is black and white: every output channel = w x Mix (bwWeights), so
 *  the photo is gray, the mix works as a color filter and Halation glows gray. The value is 6 + the camera's Color
 *  Filter (0 None .. 8 Cyan), with bits 4..5 = its level (0 Off .. 3) XOR 2, so the camera's own level +2 adds nothing.
 *  Kept in CURVES.BIN v2 entry byte 19, the photo code's byte 45 and the photo's XMP. */
export const CHANNEL_CHOICES = [[0, 'Off'], [6, 'B&W'], [1, 'R-G'], [2, 'G-B'], [3, 'R-B'], [4, 'GBR'], [5, 'BRG']] as const;   // the row's order
export const BW_FILTERS = ['None', ...bwf.names];
export const BW_LEVELS = ['Off', '+1', '+2', '+3'];
export const BW_LEVEL = 2;                          // the camera's own
export const SWAP_P: (number[] | null)[] = [null, [1, 0, 2], [0, 2, 1], [2, 1, 0], [1, 2, 0], [2, 0, 1]];
export const isBwSwap = (s: number | undefined) => !!s && (s & 15) >= 6;
export const bwFilter = (s: number) => (s & 15) - 6;
export const bwLevel = (s: number) => s >> 4 ^ BW_LEVEL;
export const bwSwap = (filter: number, level = BW_LEVEL) => 6 + filter | (level ^ BW_LEVEL) << 4;
export const parseSwap = (v: unknown): number | undefined => (Number.isInteger(v) && (v as number) >= 1 && (v as number) < 0x40
  && ((v as number) < 6 || (((v as number) & 15) >= 6 && ((v as number) & 15) < 6 + BW_FILTERS.length)) ? v as number : undefined);
/** The value for firmware up to v0.42-beta, which refuses a whole CURVES.BIN with one above 10: the first four filters at
 *  the level +2 as they are (any level but Off reads as +2), the other filters as plain B&W. */
export const swapBeforeLevels = (s: number) => (s <= 10 ? s : bwFilter(s) <= 4 && bwLevel(s) ? bwSwap(bwFilter(s)) : bwSwap(0));
export function swapName(s: number | undefined): string {
  if (!s) return 'Off';
  if (!isBwSwap(s)) return CHANNEL_CHOICES.find(([v]) => v === s)![1];
  return bwFilter(s) ? `B&W ${BW_FILTERS[bwFilter(s)]} ${BW_LEVELS[bwLevel(s)]}` : 'B&W';
}
/** Black and white's weights for red, green and blue (sum 256): the brightness of the camera's filter (firmware sw_bw). */
export const bwWeights = (s: number): number[] => (bwFilter(s) && bwLevel(s) ? bwf.filters[bwFilter(s) - 1][bwLevel(s) - 1] : bwf.none);
/** The colour-mix matrix `mx` (or none) with the swap `s` applied first: Mix x P (B&W: every row w x Mix). Null when
 *  both are off. */
export function withSwap(mx: number[][] | null, s: number | undefined): number[][] | null {
  const m = mx ?? [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
  const w = s && isBwSwap(s) ? bwWeights(s) : undefined;
  if (w) {
    const row = [0, 1, 2].map((c) => (w[0] * m[0][c] + w[1] * m[1][c] + w[2] * m[2][c]) / 256);
    return [row, row.slice(), row.slice()];
  }
  const p = s ? SWAP_P[s] : null;
  if (!p) return mx;
  return m.map((r) => [0, 1, 2].map((c) => r[p.indexOf(c)]));
}
export const mixIsFlat = (v?: number[]) => !v || v.every((x) => !x);
export const hasMix = (l: Look) => !mixIsFlat(l.color_mix);

/** The mix as the camera's 3 x 3 (rows: output R, G, B; 1.0 = no change), in the whole numbers the firmware has. */
export function mixMatrix(v: number[]): number[][] {
  const { shift, scene, back, hue, sat } = mixNumbers, one = 1 << shift, down = 2 * shift - 8;
  const by = (k: 0 | 1, u: number) => I3.map((j) => u * Math.max(-MIX_MAX, Math.min(MIX_MAX, v[2 * j + k] | 0)));
  const each = (m: Matrix, f: (x: number, diagonal: boolean) => number) => m.map((r, i) => r.map((x, c) => f(x, i === c)));
  const change = each(mul(primaryShift(by(1, -sat), by(1, -sat), one), primaryShift(by(0, hue), by(0, -hue), one)), (x, d) => (x >> shift) - (d ? one : 0));
  const m = each(mul(back, each(mul(change, scene), (x) => x >> shift)), (x) => (x + (1 << (down - 1))) >> down);
  for (const i of I3) m[i][i] = 256 - m[i][(i + 1) % 3] - m[i][(i + 2) % 3];
  return each(m, (x) => x / 256);
}

/** A parsed `color_mix` field, or undefined when missing, flat or malformed. */
export function parseMix(v: unknown, top = MIX_MAX): number[] | undefined {
  if (!Array.isArray(v) || v.length !== MIX_N || !v.every((x) => Number.isInteger(x) && Math.abs(x) <= top)) return undefined;
  return mixIsFlat(v) ? undefined : v.slice();
}
