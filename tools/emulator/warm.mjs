// Puts a started camera back to one moment, so many scripts run from one start (session_ed1.mjs --serve).
// om-emu's machine snapshot covers the guest: memory, CPUs and devices. The session around it (Player, PlaySession, lab)
// is plain JS state om-emu cannot rewind, so this walks every object reachable from the roots and keeps its contents.
// Not seen: variables inside closures and modules, #private fields. tools/test/emu_test.py --cold runs without this.
const isIndex = (k) => typeof k === 'string' && /^\d+$/.test(k);

function contents(o) {
  if (ArrayBuffer.isView(o)) return { bytes: new Uint8Array(o.buffer, o.byteOffset, o.byteLength).slice() };
  const c = { fields: [] };
  if (o instanceof Map) c.map = [...o];
  else if (o instanceof Set) c.set = [...o];
  else if (Array.isArray(o)) c.items = o.slice();
  for (const k of Reflect.ownKeys(o)) {
    if (c.items && (k === 'length' || isIndex(k))) continue;
    const d = Object.getOwnPropertyDescriptor(o, k);
    if ('value' in d) c.fields.push([k, d.value]);
  }
  return c;
}

function putBack(o, c) {
  if (c.bytes) { new Uint8Array(o.buffer, o.byteOffset, o.byteLength).set(c.bytes); return; }
  if (c.map) { o.clear(); for (const [k, v] of c.map) o.set(k, v); }
  if (c.set) { o.clear(); for (const v of c.set) o.add(v); }
  if (Object.isFrozen(o)) return;
  if (c.items) { o.length = 0; for (const v of c.items) o.push(v); }
  const had = new Set(c.fields.map(([k]) => k));
  for (const k of Reflect.ownKeys(o)) if (!had.has(k) && !(c.items && (k === 'length' || isIndex(k)))) delete o[k];
  for (const [k, v] of c.fields) if (o[k] !== v) o[k] = v;
}

const PAGE = 1 << 16;                        // om-emu's memory snapshot is a list of pages this size
const sameBytes = (a, b) => a.length === b.length && Buffer.compare(a, b) === 0;
const sameList = (a, b) => a === b || (a?.length === b?.length && a !== undefined && a.every((v, i) => Object.is(v, b[i])));
const samePairs = (a, b) => a === b || (a?.length === b?.length && a !== undefined && a.every(([k, v], i) => k === b[i][0] && Object.is(v, b[i][1])));
const sameContents = (a, b) => (a.bytes ? sameBytes(a.bytes, b.bytes)
  : samePairs(a.fields, b.fields) && samePairs(a.map, b.map) && sameList(a.set, b.set) && sameList(a.items, b.items));

// Outside sharePages, whose own variables its closure would keep alive with the whole copy.
const pageList = (list, length) => ({ list, length, subarray: (from) => list[from / PAGE] });
// The snapshot's pages one by one, each shared with the earlier snapshot's when their bytes are the same.
function sharePages(mem, before) {
  const { data } = mem, old = new Map([...(before?.pages ?? [])].map((p, i) => [p, before.data.list[i]]));
  const list = Array.from(mem.pages, (p, i) => {
    const page = data.subarray(i * PAGE, (i + 1) * PAGE), was = old.get(p);
    return was && sameBytes(page, was) ? was : page.slice();
  });
  mem.data = pageList(list, data.length);
}

// machine: om-emu's machine at a stop. keep: large objects nothing writes (the firmware image). -> a function that puts
// everything back, as often as it is called; it also takes off every debugger trace, watch and probe.
// before: an earlier warmStart's function: what did not change since is kept once for both.
export function warmStart({ machine, roots, keep, before }) {
  const kept = new Map(), left = new Set(keep), stack = [...roots];
  while (stack.length) {
    const o = stack.pop();
    if (o === null || typeof o !== 'object' || kept.has(o) || left.has(o)) continue;
    if (o instanceof ArrayBuffer || o instanceof SharedArrayBuffer || o instanceof WeakMap || o instanceof RegExp) continue;
    let c = contents(o);
    const was = before?.kept.get(o);
    if (was && sameContents(c, was)) c = was;
    kept.set(o, c);
    if (c.map) for (const [k, v] of c.map) stack.push(k, v);
    for (const v of c.set ?? c.items ?? []) stack.push(v);
    for (const [, v] of c.fields ?? []) stack.push(v);
  }
  const snap = machine.snapshot();
  sharePages(snap.mem, before?.snap.mem);
  const back = () => {
    machine.setExecTrace(null); machine.setMmioTrace(null); machine.setIrqTrace(null);
    machine.setWatchpoints([]); machine.setProbes([], null);
    machine.restore(snap);
    for (const [o, c] of kept) putBack(o, c);
  };
  return Object.assign(back, { kept, snap });
}
