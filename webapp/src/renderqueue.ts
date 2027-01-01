// The page's side of the render workers: what to draw next. Two workers: one for the quick small pictures shown while a
// slider moves, one for the full-size ones, so a big picture under way never holds up the next quick one.
import { runJob, type Rendered, type RenderJob } from './renderjob';

export type ToWorker = { type: 'photo'; photo: number; img: ImageData } | { type: 'drop'; photo: number } | { type: 'draw'; id: number; photo: number; job: RenderJob };
export type FromWorker = { id: number; r: Rendered; error?: undefined } | { id: number; r?: undefined; error: string };
/** The part of a Worker used here (a stand-in in the tests). */
export interface Port {
  postMessage(m: ToWorker): void;
  onmessage: ((e: MessageEvent<FromWorker>) => void) | null;
  onerror: ((e: ErrorEvent) => void) | null;
}
/** `target`: the picture on the page it is for. A higher `rank` goes first. `draft`: a quick small one. */
export interface Request { target: string; photo: ImageData; job: RenderJob; draft?: boolean; rank?: number; done: (r: Rendered) => void }
type Queued = Request & { id: number };

/** How many bytes of photos a worker keeps. */
const KEEP_BYTES = 96 << 20;

class Lane {
  private port: Port | null | undefined;
  private waiting = new Map<string, Queued>();
  private now: Queued | null = null;
  private sent = new Map<number, number>();   // photo number -> bytes, the least used first

  constructor(private readonly start: () => Port | null, private readonly finish: (q: Queued, r: Rendered) => void, private readonly number: (d: ImageData) => number) {}

  add(q: Queued) { this.waiting.set(q.target, q); this.next(); }
  remove(target: string) { this.waiting.delete(target); }

  private next() {
    if (this.now || !this.waiting.size) return;
    const q = [...this.waiting.values()].reduce((a, b) => ((b.rank ?? 0) > (a.rank ?? 0) ? b : a));
    this.waiting.delete(q.target); this.now = q;
    if (this.port === undefined) this.open();
    if (this.port) this.send(this.port, q); else this.onPage(q);
  }
  private open() {
    try { this.port = this.start(); } catch { this.port = null; }
    if (!this.port) return;
    this.port.onmessage = ({ data: m }) => {
      if (m.error !== undefined) console.error(`Preview: ${m.error}`);
      if (this.now?.id === m.id) this.end(m.r);
    };
    this.port.onerror = () => { this.port = null; if (this.now) this.onPage(this.now); };   // no worker: draw on the page from here on
  }
  private send(port: Port, q: Queued) {
    const photo = this.number(q.photo), bytes = this.sent.get(photo);
    this.sent.delete(photo); this.sent.set(photo, bytes ?? q.photo.data.byteLength);
    if (bytes === undefined) port.postMessage({ type: 'photo', photo, img: q.photo });
    let total = [...this.sent.values()].reduce((a, b) => a + b, 0);
    for (const [n, size] of this.sent) {
      if (total <= KEEP_BYTES || n === photo) break;
      this.sent.delete(n); total -= size; port.postMessage({ type: 'drop', photo: n });
    }
    port.postMessage({ type: 'draw', id: q.id, photo, job: q.job });
  }
  private onPage(q: Queued) { setTimeout(() => { if (this.now === q) this.end(runJob(q.photo, q.job)); }, 0); }
  private end(r?: Rendered) {
    const q = this.now!;
    this.now = null;
    try { if (r) this.finish(q, r); } finally { this.next(); }
  }
}

export class RenderQueue {
  private id = 0;
  private photos = 0;
  private numbers = new WeakMap<ImageData, number>();
  /** For each target: its newest request, the newest one shown, and the newest photo. */
  private state = new Map<string, { asked: number; shown: number; photo: ImageData }>();
  private lanes: { draft: Lane; full: Lane };

  constructor(start: () => Port | null) {
    const finish = (q: Queued, r: Rendered) => this.finish(q, r);
    const number = (d: ImageData) => { let n = this.numbers.get(d); if (n === undefined) this.numbers.set(d, n = ++this.photos); return n; };
    this.lanes = { draft: new Lane(start, finish, number), full: new Lane(start, finish, number) };
  }

  /** Draws a picture; one still waiting for the same target and size class is dropped. */
  draw(q: Request) {
    const id = ++this.id, s = this.state.get(q.target);
    this.state.set(q.target, { asked: id, shown: s?.shown ?? 0, photo: q.photo });
    if (q.draft) this.lanes.full.remove(q.target);          // what the full size would show is out of date
    this.lanes[q.draft ? 'draft' : 'full'].add({ ...q, id });
  }
  /** Nothing more for this target: it shows something else now. */
  cancel(target: string) {
    this.state.delete(target);
    this.lanes.draft.remove(target); this.lanes.full.remove(target);
  }
  /** A small picture is shown unless a later one is there already, so a drag always shows progress. A full-size one only
   *  when nothing newer was asked for. */
  private finish(q: Queued, r: Rendered) {
    const s = this.state.get(q.target);
    if (!s || s.photo !== q.photo || (q.draft ? q.id < s.shown : q.id !== s.asked)) return;
    s.shown = q.id;
    q.done(r);
  }
}

/** The long side for a quick picture of a w x h photo that takes about `ms`, from the time a pixel took lately; null when
 *  the full size is about as quick. */
export function draftSide(w: number, h: number, msPerPixel: number, ms = 50): number | null {
  const long = Math.max(w, h), k = Math.sqrt(ms / (msPerPixel * w * h)), side = Math.round((long * k) / 64) * 64;   // in steps, so the reduced photo is reused
  return k >= 0.8 ? null : Math.max(384, side);
}
