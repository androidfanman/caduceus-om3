// Lossless JPEG (ITU T.81 process 14, "SOF3"), the compression inside most DNG files (DxO PureRAW, Adobe DNG
// Converter before JPEG XL): Huffman-coded differences from a predicted neighbour, 2..16 bits a sample, one or more
// interleaved components. Decodes one tile or strip to its samples in file order (row by row, the components of each
// pixel side by side), which is the order DNG lays them out whatever the frame's own width / component split.

export class LjpegError extends Error {}

interface Huff { look: Uint16Array; maxcode: Int32Array; valptr: Int32Array; mincode: Int32Array; vals: Uint8Array }

const LOOK = 9;   // codes up to 9 bits come from one table lookup; longer ones the slow way

function buildHuff(bits: Uint8Array, vals: Uint8Array): Huff {
  const look = new Uint16Array(1 << LOOK);   // (length << 8) | value, 0 = longer than LOOK
  const maxcode = new Int32Array(18).fill(-1), valptr = new Int32Array(17), mincode = new Int32Array(17);
  let code = 0, k = 0;
  for (let l = 1; l <= 16; l++) {
    valptr[l] = k; mincode[l] = code;
    for (let i = 0; i < bits[l - 1]; i++, k++, code++) {
      if (l <= LOOK) {
        const lo = code << (LOOK - l), hi = (code + 1) << (LOOK - l);
        for (let j = lo; j < hi; j++) look[j] = (l << 8) | vals[k];
      }
    }
    maxcode[l] = bits[l - 1] ? code - 1 : -1;
    code <<= 1;
  }
  return { look, maxcode, valptr, mincode, vals };
}

/** One lossless JPEG stream -> its samples (16 bits each), with the frame's size and component count. */
export function decodeLjpeg(src: Uint8Array): { width: number; height: number; comps: number; data: Uint16Array } {
  const n = src.length;
  if (n < 4 || src[0] !== 0xff || src[1] !== 0xd8) throw new LjpegError('not a JPEG stream');
  const tables: (Huff | undefined)[] = [];
  let p = 2, prec = 0, W = 0, H = 0, Nf = 0, restart = 0;
  let compIds: number[] = [];
  for (;;) {
    while (p < n && src[p] !== 0xff) p++;
    while (p < n && src[p] === 0xff) p++;
    if (p >= n) throw new LjpegError('no picture data in the JPEG stream');
    const m = src[p++];
    if (m === 0xd8 || (m >= 0xd0 && m <= 0xd7) || m === 0x01) continue;
    if (m === 0xd9) throw new LjpegError('no picture data in the JPEG stream');
    const len = (src[p] << 8) | src[p + 1], seg = p + 2, end = p + len;
    if (end > n) throw new LjpegError('the JPEG stream is cut short');
    if (m === 0xc4) {                                         // DHT
      let q = seg;
      while (q < end) {
        const tc = src[q] >> 4, th = src[q] & 15, bits = src.subarray(q + 1, q + 17);
        let total = 0; for (let i = 0; i < 16; i++) total += bits[i];
        if (tc === 0) tables[th] = buildHuff(bits, src.subarray(q + 17, q + 17 + total));
        q += 17 + total;
      }
    } else if (m === 0xc3) {                                  // SOF3, lossless Huffman
      prec = src[seg]; H = (src[seg + 1] << 8) | src[seg + 2]; W = (src[seg + 3] << 8) | src[seg + 4]; Nf = src[seg + 5];
      compIds = Array.from({ length: Nf }, (_, i) => src[seg + 6 + 3 * i]);
    } else if (m >= 0xc0 && m <= 0xcf && m !== 0xc4 && m !== 0xc8 && m !== 0xcc) {
      throw new LjpegError('this JPEG is not lossless (a lossy-compressed DNG)');
    } else if (m === 0xdd) {                                  // DRI
      restart = (src[seg] << 8) | src[seg + 1];
    } else if (m === 0xda) {                                  // SOS: the data follows
      if (!W || !H || !Nf) throw new LjpegError('the JPEG stream has no frame header');
      const Ns = src[seg];
      if (Ns !== Nf) throw new LjpegError('this JPEG\'s components are in separate scans, which is not read');
      const huff: Huff[] = [];
      for (let i = 0; i < Ns; i++) {
        const id = src[seg + 1 + 2 * i], t = tables[src[seg + 2 + 2 * i] >> 4];
        if (!t) throw new LjpegError('the JPEG stream is missing a Huffman table');
        huff[compIds.indexOf(id) >= 0 ? compIds.indexOf(id) : i] = t;
      }
      const ss = src[seg + 1 + 2 * Ns], pt = src[seg + 3 + 2 * Ns] & 15;
      return { width: W, height: H, comps: Nf, data: scan(src, end, W, H, Nf, huff, ss, pt, prec, restart) };
    }
    p = end;
  }
}

function scan(src: Uint8Array, start: number, W: number, H: number, Nf: number, huff: Huff[], ss: number, pt: number, prec: number, restart: number): Uint16Array {
  const n = src.length, out = new Uint16Array(W * H * Nf), row = W * Nf;
  let pos = start, buf = 0, bits = 0;
  const fill = () => {
    while (bits <= 24) {
      let b = 0;
      if (pos < n) {
        b = src[pos++];
        if (b === 0xff) { if (src[pos] === 0) pos++; else { pos = n; b = 0; } }   // stuffed 0xFF, or a marker: zeros from here
      }
      buf = ((buf << 8) | b) >>> 0; bits += 8;
    }
  };
  const decode = (h: Huff): number => {
    if (bits < 16) fill();
    const e = h.look[(buf >>> (bits - LOOK)) & ((1 << LOOK) - 1)];
    if (e) { bits -= e >> 8; return e & 255; }
    for (let l = LOOK + 1; l <= 16; l++) {
      const code = (buf >>> (bits - l)) & ((1 << l) - 1);
      if (code <= h.maxcode[l]) { bits -= l; return h.vals[h.valptr[l] + code - h.mincode[l]]; }
    }
    throw new LjpegError('the JPEG stream is damaged (a bad Huffman code)');
  };
  const diff = (h: Huff): number => {
    const s = decode(h);
    if (s === 0) return 0;
    if (s === 16) return 32768;
    if (bits < s) fill();
    const v = (buf >>> (bits - s)) & ((1 << s) - 1);
    bits -= s;
    return v < 1 << (s - 1) ? v - (1 << s) + 1 : v;
  };
  const first = 1 << (prec - pt - 1);
  let untilRestart = restart || Infinity, fresh = true;   // the row after a restart predicts as the first row does
  for (let y = 0; y < H; y++) {
    const o = y * row;
    for (let x = 0; x < W; x++) {
      if (untilRestart-- === 0) {                             // a restart marker: realign to the byte, skip it
        bits = 0; buf = 0;
        while (pos < n - 1 && !(src[pos] === 0xff && src[pos + 1] >= 0xd0 && src[pos + 1] <= 0xd7)) pos++;
        pos += 2; untilRestart = restart - 1; fresh = true;
      }
      for (let c = 0; c < Nf; c++) {
        const i = o + x * Nf + c;
        let pred: number;
        if (fresh && x === 0) pred = first;
        else if (fresh || (y === 0)) pred = out[i - Nf];
        else if (x === 0) pred = out[i - row];
        else {
          const a = out[i - Nf], b = out[i - row], cc = out[i - row - Nf];
          switch (ss) {
            case 1: pred = a; break;
            case 2: pred = b; break;
            case 3: pred = cc; break;
            case 4: pred = a + b - cc; break;
            case 5: pred = a + ((b - cc) >> 1); break;
            case 6: pred = b + ((a - cc) >> 1); break;
            case 7: pred = (a + b) >> 1; break;
            default: pred = a;
          }
        }
        out[i] = (pred + diff(huff[c])) & 0xffff;
      }
    }
    fresh = false;
  }
  if (pt) for (let i = 0; i < out.length; i++) out[i] <<= pt;
  return out;
}
