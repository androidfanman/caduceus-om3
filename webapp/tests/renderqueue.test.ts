// The preview's render workers: what is drawn next, what is shown, and drawing on the page when there is no worker.
import { beforeAll, describe, expect, it, vi } from 'vitest';
import { blankProfile } from '../src/om3';
import { shrink, type Rendered, type RenderJob } from '../src/renderjob';
import { RenderQueue, draftSide, type FromWorker, type Port, type Request, type ToWorker } from '../src/renderqueue';

beforeAll(() => {
  vi.stubGlobal('ImageData', class { data: Uint8ClampedArray; constructor(readonly width: number, readonly height: number) { this.data = new Uint8ClampedArray(4 * width * height); } });
});
const photo = (w = 4, h = 2) => new ImageData(w, h);
const job: RenderJob = { look: { ...blankProfile('x'), lens_correction: true }, aspect: '4:3', stops: 0, hueSteps: 'even', side: Infinity };
/** A worker that answers when told to. */
class FakePort implements Port {
  onmessage: Port['onmessage'] = null; onerror: Port['onerror'] = null;
  got: ToWorker[] = [];
  postMessage(m: ToWorker) { this.got.push(m); }
  draws() { return this.got.filter((m) => m.type === 'draw'); }
  answer() { const m = this.draws().at(-1)!; this.onmessage!({ data: { id: m.id, r: { img: photo(), halation: null, ms: 1 } } } as MessageEvent<FromWorker>); }
}
function setup() {
  const ports: FakePort[] = [], shown: string[] = [];
  const q = new RenderQueue(() => { const p = new FakePort(); ports.push(p); return p; });
  const ask = (name: string, o: Partial<Request> = {}) => q.draw({ target: 'after', photo: P, job, done: () => shown.push(name), ...o });
  const P = photo();
  return { q, ports, shown, ask };
}

describe('the render queue', () => {
  it('draws one at a time and keeps only the newest waiting request', () => {
    const { ports, shown, ask } = setup();
    ask('a'); ask('b'); ask('c');
    expect(ports[0].draws()).toHaveLength(1);
    ports[0].answer(); ports[0].answer();
    expect(ports[0].draws()).toHaveLength(2);
    expect(shown).toEqual(['c']);                       // a was out of date, b never drawn
  });
  it('shows every draft of a drag, then the full size, and never an older picture over a newer one', () => {
    const { ports, shown, ask } = setup();
    ask('d1', { draft: true }); ask('d2', { draft: true });
    ports[0].answer();
    ask('full'); ports[1].answer();
    ports[0].answer();
    expect(shown).toEqual(['d1', 'full']);
  });
  it('drops a picture of another photo or a cancelled target', () => {
    const { q, ports, shown, ask } = setup();
    ask('old', { draft: true }); ask('new', { draft: true, photo: photo() });
    ports[0].answer();
    expect(shown).toEqual([]);
    q.cancel('after'); ports[0].answer();
    expect(shown).toEqual([]);
  });
  it('draws the big preview before the small pictures, and sends each photo once', () => {
    const { ports, shown, ask } = setup();
    ask('t1', { target: 't1' }); ask('t2', { target: 't2' }); ask('big', { rank: 2 });
    ports[0].answer(); ports[0].answer(); ports[0].answer();
    expect(shown).toEqual(['t1', 'big', 't2']);
    expect(ports[0].got.filter((m) => m.type === 'photo')).toHaveLength(1);
  });
  it('tells the worker to forget photos past its room', () => {
    const { ports, ask } = setup(), big = () => ({ width: 1, height: 1, data: { byteLength: 60 << 20 } }) as unknown as ImageData;
    ask('a', { photo: big() }); ports[0].answer(); ask('b', { photo: big() });
    expect(ports[0].got.filter((m) => m.type === 'drop')).toEqual([{ type: 'drop', photo: 1 }]);
  });
  it('draws on the page when a worker cannot start, or stops', async () => {
    const one = (start: () => Port | null) => new Promise<Rendered>((done) => new RenderQueue(start).draw({ target: 'after', photo: photo(), job, done }));
    expect((await one(() => null)).img.width).toBe(4);
    expect((await one(() => { throw new Error('blocked'); })).img.width).toBe(4);
    const p = new FakePort(), r = one(() => p);
    p.onerror!({} as ErrorEvent);
    expect((await r).img.width).toBe(4);
  });
  it('goes on after a picture that failed', () => {
    const { ports, shown, ask } = setup(), err = vi.spyOn(console, 'error').mockImplementation(() => {});
    ask('a'); ask('b', { target: 'before' });
    ports[0].onmessage!({ data: { id: ports[0].draws()[0].id, error: 'x' } } as MessageEvent<FromWorker>);
    ports[0].answer();
    expect(shown).toEqual(['b']);
    err.mockRestore();
  });
});

describe('small pictures', () => {
  it('averages the photo down', () => {
    const p = photo(4, 2);
    for (let i = 0; i < 8; i++) p.data.set([i * 10, 100, 0, 255], 4 * i);
    const s = shrink(p, 2);
    expect([s.width, s.height]).toEqual([2, 1]);
    expect([...s.data]).toEqual([25, 100, 0, 255, 45, 100, 0, 255]);
    expect(shrink(p, 4)).toBe(p);
  });
  it('are only used when the full size takes long', () => {
    expect(draftSide(2048, 1536, 5e-6)).toBeNull();
    expect(draftSide(2048, 1536, 1.5e-4)).toBe(640);
    expect(draftSide(2048, 1536, 1)).toBe(384);
  });
});
