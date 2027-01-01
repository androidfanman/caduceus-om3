// 3 x 3 matrices for color in light, with no other imports: the Color Mix (curves.ts, mixsteps.ts), Lightroom's Calibration,
// the WB shift, the profile exports (camcolour.ts), preset tables (convert.ts) and TIFF profiles (tiff.ts) all use these.
export type Matrix = number[][];
export const I3 = [0, 1, 2];

export const mul = (a: Matrix, b: Matrix): Matrix => a.map((r) => I3.map((c) => r[0] * b[0][c] + r[1] * b[1][c] + r[2] * b[2][c]));
/** One color (R, G, B) through the matrix. */
export const apply = (m: Matrix, [r, g, b]: number[]) => m.map((x) => x[0] * r + x[1] * g + x[2] * b) as [number, number, number];
export function inverse(m: Matrix): Matrix {
  const co = (r: number, c: number) => m[(r + 1) % 3][(c + 1) % 3] * m[(r + 2) % 3][(c + 2) % 3] - m[(r + 1) % 3][(c + 2) % 3] * m[(r + 2) % 3][(c + 1) % 3];
  const det = I3.reduce((t, c) => t + m[0][c] * co(0, c), 0);
  return I3.map((r) => I3.map((c) => co(c, r) / det));
}
/** Column j moves primary j (red, green, blue) by next[j] into the one after it and by prev[j] into the one before. Each row
 *  adds up to `one`, so grays stay gray. */
export function primaryShift(next: number[], prev: number[], one = 1): Matrix {
  const m = [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
  for (const j of I3) { m[(j + 1) % 3][j] = next[j]; m[(j + 2) % 3][j] = prev[j]; }
  for (const i of I3) m[i][i] = one - m[i][(i + 1) % 3] - m[i][(i + 2) % 3];
  return m;
}
