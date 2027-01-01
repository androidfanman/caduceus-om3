// Draws preview pictures away from the page (renderqueue.ts sends the work), so LookLab never freezes while it does.
import { runJob } from './renderjob';
import type { FromWorker, ToWorker } from './renderqueue';

const photos = new Map<number, ImageData>();
const reply = (m: FromWorker, move: Transferable[] = []) => (self as unknown as Worker).postMessage(m, move);
self.onmessage = ({ data: m }: MessageEvent<ToWorker>) => {
  if (m.type === 'photo') { photos.set(m.photo, m.img); return; }
  if (m.type === 'drop') { photos.delete(m.photo); return; }
  try {
    const r = runJob(photos.get(m.photo)!, m.job);
    reply({ id: m.id, r }, [r.img.data.buffer]);
  } catch (e) { reply({ id: m.id, error: String((e as Error)?.message ?? e) }); }
};
