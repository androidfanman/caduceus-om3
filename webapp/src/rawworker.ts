// Unpacks a raw photo's sensor data away from the page (rawcache.ts), so LookLab never freezes while it does: its own
// readers, run in a worker; the result goes back without a copy.
import { rawHead } from './rawfile';
import { decodeOrf, readOrf } from './orf';
import { decodeDng, readDng, type DngInfo } from './dng';

self.onmessage = (e: MessageEvent<{ key: string; buf: ArrayBuffer; name: string }>) => {
  const { key, buf, name } = e.data;
  try {
    const h = rawHead(buf, name);
    if ('why' in h) throw new Error(h.why);
    if (h.kind === 'orf') {
      const data = decodeOrf(buf, readOrf(buf));
      (self as unknown as Worker).postMessage({ key, kind: 'orf', data }, [data.buffer]);
    } else {
      const d = decodeDng(buf, readDng(buf) as DngInfo);
      (self as unknown as Worker).postMessage({ key, kind: 'dng', d }, [d.cam.buffer]);
    }
  } catch (err) {
    (self as unknown as Worker).postMessage({ key, error: String((err as Error)?.message ?? err) });
  }
};
