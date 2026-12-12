// Quicker raw photos (owner 2026-12-02: "when i click to view another photo ... it seems to lag"). Most of opening a raw
// photo (about 0.6 s, the page frozen) is unpacking its sensor data; developing it is quick. So the unpacked data of the
// last few raw photos is kept, the photos beside the one on show are unpacked ahead of time, and a raw photo not
// unpacked yet is unpacked away from the page (rawworker.ts) before it opens.
import { developDng, RawError, rawHead, rawOpen as openRaw, type RawPhoto } from './rawfile';
import { decodeOrf, developHalf, readOrf } from './orf';
import { decodeDng, readDng, type DngInfo } from './dng';

type Unpacked = { kind: 'orf'; data: Uint16Array } | { kind: 'dng'; d: { w: number; h: number; cam: Uint16Array } };

/** How many raw photos stay unpacked (about 40 MB each for the OM-3): the one on show and two each side. */
const KEEP = 5;
const ready = new Map<string, Unpacked>();          // oldest first
const failed = new Set<string>();

/** Tells files apart without reading them whole: name, size and 4096 bytes spread over the file. */
export function fingerprint(buf: ArrayBuffer, name: string): string {
  const b = new Uint8Array(buf), step = Math.max(1, Math.floor(b.length / 4096));
  let h = 0;
  for (let i = 0; i < b.length; i += step) h = (Math.imul(h, 31) + b[i]) | 0;
  return `${name}|${b.length}|${h >>> 0}`;
}
function keep(key: string, u: Unpacked) {
  ready.delete(key); ready.set(key, u);
  while (ready.size > KEEP) ready.delete(ready.keys().next().value as string);
}

/** rawfile.ts's rawOpen, with the unpacked sensor data kept (and taken from what was unpacked ahead). */
export function rawOpen(buf: ArrayBuffer, name: string): RawPhoto {
  const h = rawHead(buf, name);
  if ('why' in h) return openRaw(buf, name);           // says why, as before
  const key = fingerprint(buf, name), have = ready.get(key);
  try {
    if (h.kind === 'orf') {
      const info = readOrf(buf);
      const data = have?.kind === 'orf' ? have.data : decodeOrf(buf, info);
      keep(key, { kind: 'orf', data });
      return { ...h, develop: (wb, green = 1) => developHalf(data, info, wb, green) };
    }
    const info = readDng(buf) as DngInfo;
    const d = have?.kind === 'dng' ? have.d : decodeDng(buf, info);
    keep(key, { kind: 'dng', d });
    return { ...h, develop: (wb, green = 1) => developDng(d, info, wb, green, h.matrix(wb)) };
  } catch (e) { throw new RawError(`${name}: ${(e as Error).message}`); }
}

// ---------------------------------------------------------------- unpacking away from the page
let worker: Worker | null = null, workerFailed = false;
const waiting = new Map<string, (ok: boolean) => void>();
function startWorker(): Worker | null {
  if (worker || workerFailed) return worker;
  try {
    worker = new Worker(new URL('./rawworker.ts', import.meta.url), { type: 'module' });
    worker.onmessage = (e: MessageEvent<{ key: string; kind?: 'orf' | 'dng'; data?: Uint16Array; d?: { w: number; h: number; cam: Uint16Array }; error?: string }>) => {
      const m = e.data;
      if (m.error) failed.add(m.key); else keep(m.key, m.kind === 'orf' ? { kind: 'orf', data: m.data! } : { kind: 'dng', d: m.d! });
      waiting.get(m.key)?.(!m.error); waiting.delete(m.key);
    };
    worker.onerror = () => { workerFailed = true; worker = null; for (const f of waiting.values()) f(false); waiting.clear(); };
  } catch { workerFailed = true; worker = null; }
  return worker;
}
const busy = new Map<string, Promise<boolean>>();   // by key
/** Unpacks the raw file away from the page; true when it is ready (rawOpen then takes it at once). */
export async function unpackAhead(file: Blob, name: string): Promise<boolean> {
  const buf = await file.arrayBuffer(), key = fingerprint(buf, name);
  if (ready.has(key)) { keep(key, ready.get(key)!); return true; }
  if (failed.has(key)) return false;
  const on = busy.get(key);
  if (on) return on;
  const w = startWorker();
  if (!w) return false;
  const p = new Promise<boolean>((ok) => { waiting.set(key, ok); w.postMessage({ key, buf, name }, [buf]); }).finally(() => busy.delete(key));
  busy.set(key, p);
  return p;
}
/** The photos beside the one on show, unpacked one after the other (nearest first) while nothing else is. */
let aheadSeq = 0;
export async function unpackBeside(files: { file: Blob; name: string }[]) {
  const seq = ++aheadSeq;
  for (const f of files.slice(0, KEEP - 1)) { if (seq !== aheadSeq) return; await unpackAhead(f.file, f.name); }
}
