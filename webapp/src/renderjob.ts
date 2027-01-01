// One preview picture: a film on a photo, at the photo's size or smaller. Runs in the render workers (renderworker.ts), or
// on the page when those cannot start (renderqueue.ts).
import { exposed } from './exposure';
import type { Look } from './pack';
import { type HueSteps, cropRect, lastHalation, renderLook } from './preview';

export interface RenderJob {
  look: Look;
  aspect: string;        // Image Aspect, for the Border
  stops: number;         // the preview's Exposure
  hueSteps: HueSteps;    // the firmware's (a worker has its own copy of preview.ts)
  side: number;          // the picture's long side, px; the photo's own or more = full size
}
export interface Rendered { img: ImageData; halation: typeof lastHalation; ms: number }

/** The photo averaged down to `side` px on its long side. */
export function shrink(src: ImageData, side: number): ImageData {
  const k = side / Math.max(src.width, src.height);
  if (k >= 1) return src;
  const w = Math.max(1, Math.round(src.width * k)), h = Math.max(1, Math.round(src.height * k)), out = new ImageData(w, h), s = src.data, d = out.data;
  const edge = (i: number, n: number, N: number) => Math.floor((i * N) / n);
  for (let y = 0, p = 0; y < h; y++) {
    const y0 = edge(y, h, src.height), y1 = edge(y + 1, h, src.height);
    for (let x = 0; x < w; x++, p += 4) {
      const x0 = edge(x, w, src.width), x1 = edge(x + 1, w, src.width), n = (x1 - x0) * (y1 - y0);
      let r = 0, g = 0, b = 0;
      for (let yy = y0; yy < y1; yy++) for (let q = 4 * (yy * src.width + x0), end = q + 4 * (x1 - x0); q < end; q += 4) { r += s[q]; g += s[q + 1]; b += s[q + 2]; }
      d[p] = r / n; d[p + 1] = g / n; d[p + 2] = b / n; d[p + 3] = 255;
    }
  }
  return out;
}
const small = new WeakMap<ImageData, ImageData>();   // the last reduced copy of each photo
function sized(src: ImageData, side: number): ImageData {
  const have = small.get(src), long = Math.max(src.width, src.height);
  if (side >= long) return src;
  if (have && Math.max(have.width, have.height) === side) return have;
  const out = shrink(src, side);
  small.set(src, out);
  return out;
}

export function runJob(photo: ImageData, job: RenderJob): Rendered {
  const t = performance.now(), src = exposed(sized(photo, job.side), job.stops), img = new ImageData(src.width, src.height);
  renderLook(src, img, job.look, { advice: true, camera: 'om3', crop: cropRect(src.width, src.height, job.aspect), hueSteps: job.hueSteps });
  return { img, halation: lastHalation, ms: performance.now() - t };
}
