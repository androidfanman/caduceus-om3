// Film ISO (firmware v0.41-beta8): a film's own ISO, and its card file OM3MOD/FILMISO.BIN (docs/FORMATS.md on the beta
// line; card/mkfilmiso.py makes the same bytes). The camera holds the film's ISO in the photo modes while the film is
// the Picture Mode, and only with the release's OM3MOD/CODE.BIN on the card (ISOLOCK.BIN in v0.41-beta8 – beta9).
import { crc32 } from './format';
import type { Look } from './pack';

type Bank = (Look | null)[][];

/** The camera's stills list (ISO number -> its setting value, Sv x 256: the firmware's own table): L80 and L100 (the
 *  camera's ISO LOW: 80 = 1194, 100 = 1280), then ISO 200 .. 102400 in 1/3 steps (ISO 100 = 1280, + 256 a stop). */
export const ISO_VALUES: readonly (readonly [number, number])[] = [[80, 1194], [100, 1280], [200, 1536], [250, 1621],
  [320, 1706], [400, 1792], [500, 1877], [640, 1962], [800, 2048], [1000, 2133], [1250, 2218], [1600, 2304],
  [2000, 2389], [2500, 2474], [3200, 2560], [4000, 2645], [5000, 2730], [6400, 2816], [8000, 2901], [10000, 2986],
  [12800, 3072], [16000, 3157], [20000, 3242], [25600, 3328], [32000, 3413], [40000, 3498], [51200, 3584],
  [64000, 3669], [80000, 3754], [102400, 3840]];
const SV = new Map(ISO_VALUES), ISO_OF = new Map(ISO_VALUES.map(([n, s]) => [s, n]));
export const isFilmIso = (n: unknown): n is number => typeof n === 'number' && SV.has(n);
/** As the camera shows it: "ISO L80", "ISO L100" (ISO LOW), "ISO 200" ... */
export const isoName = (n: number) => (n < 200 ? `ISO L${n}` : `ISO ${n}`);

export const FI_MAGIC = 'OMPI', FI_VERSION = 1, FI_LEN = 176, FI_COUNT = 20;
const LOOKS_LEN = 1632;

/** FILMISO.BIN for a LOOKS.BIN and its bank: 'OMPI' | u16 1 | u16 176 | CRC-32 of 12..175 | u16 20 | u16 0 | 20 x
 *  { u32 the CRC-32 of LOOKS.BIN record j, u16 the ISO (Sv x 256, 0 = none), u16 0 }. Record j is COLOR k look v at
 *  5k + v, as in LOOKS.BIN; an empty number never has an ISO. */
export function filmIsoBin(looks: Uint8Array, bank: Bank): Uint8Array {
  if (looks.length !== LOOKS_LEN) throw new Error('not a LOOKS.BIN');
  const b = new Uint8Array(FI_LEN), d = new DataView(b.buffer);
  for (let i = 0; i < 4; i++) b[i] = FI_MAGIC.charCodeAt(i);
  d.setUint16(4, FI_VERSION, true); d.setUint16(6, FI_LEN, true); d.setUint16(12, FI_COUNT, true);
  for (let j = 0; j < FI_COUNT; j++) {
    const o = 16 + 8 * j, iso = bank[Math.floor(j / 5)]?.[j % 5]?.film_iso;
    d.setUint32(o, crc32(looks.subarray(32 + 64 * j, 96 + 64 * j)), true);
    d.setUint16(o + 4, iso !== undefined ? SV.get(iso) ?? 0 : 0, true);
  }
  d.setUint32(8, crc32(b.subarray(12)), true);
  return b;
}

/** A FILMISO.BIN -> { CRC-32 of the LOOKS.BIN record it was made for: ISO number (0 = none) }. Throws on a bad file. */
export function readFilmIsoBin(b: Uint8Array): Map<number, number> {
  const d = new DataView(b.buffer, b.byteOffset, b.byteLength);
  if (b.length !== FI_LEN || String.fromCharCode(...b.subarray(0, 4)) !== FI_MAGIC || d.getUint16(6, true) !== FI_LEN) throw new Error('This is not a FILMISO.BIN (wrong size or header).');
  if (d.getUint16(4, true) !== FI_VERSION || d.getUint16(12, true) !== FI_COUNT) throw new Error('This FILMISO.BIN has an unknown version.');
  if (crc32(b.subarray(12)) !== d.getUint32(8, true)) throw new Error('This FILMISO.BIN is damaged (checksum).');
  const m = new Map<number, number>();
  for (let j = 0; j < FI_COUNT; j++) {
    const o = 16 + 8 * j, sv = d.getUint16(o + 4, true);
    const iso = sv ? ISO_OF.get(sv) : 0;
    if (iso === undefined) throw new Error(`This FILMISO.BIN has an ISO the camera does not take (${sv}).`);
    m.set(d.getUint32(o, true), iso);
  }
  return m;
}

/** A FILMISO.BIN's ISOs back on the looks of the LOOKS.BIN it was saved with (matched by each record's CRC-32, as the
 *  camera does; `lb` = the bank's LOOKS.BIN as v0.28 and later write it). A look that matches takes the file's ISO (or
 *  none); the others keep theirs. */
export function applyFilmIsoBin(bank: Bank, lb: Uint8Array, entries: Map<number, number>): { matched: number; looks: number } {
  let matched = 0, looks = 0;
  bank.forEach((row, k) => row.forEach((l, v) => {
    if (!l) return;
    looks++;
    const r = 5 * k + v, iso = entries.get(crc32(lb.subarray(32 + 64 * r, 96 + 64 * r)));
    if (iso === undefined) return;
    matched++;
    if (iso) l.film_iso = iso; else delete l.film_iso;
  }));
  return { matched, looks };
}
