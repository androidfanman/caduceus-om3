// Save backup / Import backup (owner 2026-12-12): one file with everything LookLab keeps in this browser (your lists,
// saved film sims, settings and kept photos), to move it to another browser or computer, or to keep it safe.
//
// File: "LLBACKUP", a 4-byte little-endian manifest length, the manifest (JSON), then the photo bytes one after the
// other. The manifest has LookLab's localStorage keys and every LookLab IndexedDB database (stores, indexes, records);
// a Blob / ArrayBuffer / typed array inside a record is a tag {__llbak, i} pointing at its bytes.

export const MAGIC = 'LLBACKUP';

/** LookLab's own storage: everything starting with these (and the old Look Lab's key). */
export const isLookLabKey = (k: string) => k.startsWith('caduceus.') || k === 'om3-looklab';

export interface StoreDump {
  name: string; keyPath: string | string[] | null; autoIncrement: boolean;
  indexes: { name: string; keyPath: string | string[]; unique: boolean; multiEntry: boolean }[];
  records: { key?: unknown; value: unknown }[];
}
export interface DbDump { name: string; version: number; stores: StoreDump[] }
export interface Backup { made: string; from: string; local: Record<string, string>; idb: DbDump[] }

interface BlobRef { type: string; size: number; kind: 'blob' | 'ab' | 'u8' }
interface Manifest extends Backup { format: 1; blobs: BlobRef[] }

type Tag = { __llbak: 'blob' | 'ab' | 'u8' | 'date'; i?: number; t?: number };

/** Replaces binary values with tags, collecting their bytes in `out`. */
function pack(v: unknown, out: Blob[], refs: BlobRef[]): unknown {
  if (v instanceof Blob) { out.push(v); refs.push({ type: v.type, size: v.size, kind: 'blob' }); return { __llbak: 'blob', i: refs.length - 1 }; }
  if (v instanceof ArrayBuffer) { out.push(new Blob([v])); refs.push({ type: '', size: v.byteLength, kind: 'ab' }); return { __llbak: 'ab', i: refs.length - 1 }; }
  if (ArrayBuffer.isView(v)) {
    const b = new Uint8Array(v.buffer, v.byteOffset, v.byteLength).slice();
    out.push(new Blob([b])); refs.push({ type: '', size: b.byteLength, kind: 'u8' }); return { __llbak: 'u8', i: refs.length - 1 };
  }
  if (v instanceof Date) return { __llbak: 'date', t: v.getTime() };
  if (Array.isArray(v)) return v.map((x) => pack(x, out, refs));
  if (v && typeof v === 'object') {
    const o: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) o[k] = pack(x, out, refs);
    return o;
  }
  return v;
}

function unpack(v: unknown, get: (i: number) => Blob | ArrayBuffer | Uint8Array): unknown {
  if (Array.isArray(v)) return v.map((x) => unpack(x, get));
  if (v && typeof v === 'object') {
    const t = v as Tag;
    if (typeof t.__llbak === 'string') return t.__llbak === 'date' ? new Date(t.t ?? 0) : get(t.i ?? -1);
    const o: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) o[k] = unpack(x, get);
    return o;
  }
  return v;
}

/** The backup file. */
export function encodeBackup(b: Backup): Blob {
  const parts: Blob[] = [], refs: BlobRef[] = [];
  const idb = b.idb.map((d) => ({ ...d, stores: d.stores.map((s) => ({ ...s, records: s.records.map((r) => pack(r, parts, refs) as StoreDump['records'][number]) })) }));
  const man: Manifest = { format: 1, made: b.made, from: b.from, local: b.local, idb, blobs: refs };
  const json = new TextEncoder().encode(JSON.stringify(man));
  const head = new Uint8Array(12);
  head.set(new TextEncoder().encode(MAGIC));
  new DataView(head.buffer).setUint32(8, json.byteLength, true);
  return new Blob([head, json, ...parts]);
}

/** Reads a backup file; throws on anything that is not one. */
export function decodeBackup(buf: ArrayBuffer): Backup {
  const u = new Uint8Array(buf);
  if (u.byteLength < 12 || new TextDecoder().decode(u.subarray(0, 8)) !== MAGIC) throw new Error('This is not a LookLab backup file.');
  const n = new DataView(buf).getUint32(8, true);
  const man = JSON.parse(new TextDecoder().decode(u.subarray(12, 12 + n))) as Manifest;
  if (man.format !== 1) throw new Error('This backup was made by a newer version.');
  let at = 12 + n;
  const vals = man.blobs.map((r) => {
    const bytes = u.slice(at, at + r.size); at += r.size;
    if (bytes.byteLength !== r.size) throw new Error('The backup file is cut short.');
    return r.kind === 'blob' ? new Blob([bytes], { type: r.type }) : r.kind === 'ab' ? bytes.buffer : bytes;
  });
  if (at !== u.byteLength) throw new Error('The backup file has extra bytes at its end.');
  const get = (i: number) => { const v = vals[i]; if (v === undefined) throw new Error('The backup file is damaged.'); return v; };
  return {
    made: man.made, from: man.from, local: man.local,
    idb: man.idb.map((d) => ({ ...d, stores: d.stores.map((s) => ({ ...s, records: s.records.map((r) => unpack(r, get) as StoreDump['records'][number]) })) })),
  };
}

export interface Counts { lists: number; looks: number; saved: number; photos: number; rawPhotos: number; settings: number }

/** What the owner sees: lists, looks in them, saved film sims, kept photos (and how many of them are raw). */
export function countBackup(b: Pick<Backup, 'local' | 'idb'>): Counts {
  const json = (k: string) => { try { return JSON.parse(b.local[k] ?? 'null'); } catch { return null; } };
  const lists = json('caduceus.om3.lists.v1')?.lists ?? {};
  let looks = 0;
  for (const bank of Object.values(lists)) if (Array.isArray(bank)) for (const row of bank) if (Array.isArray(row)) looks += row.filter(Boolean).length;
  for (const more of Object.values(json('caduceus.om3.lists.v1')?.more ?? {})) if (Array.isArray(more)) looks += more.filter(Boolean).length;
  const saved = json('caduceus.om3.saved.v1')?.looks;
  const photos = b.idb.find((d) => d.name === 'caduceus.om3.photos')?.stores.find((s) => s.name === 'photos')?.records ?? [];
  return {
    lists: Object.keys(lists).length, looks,
    saved: Array.isArray(saved) ? saved.length : 0,
    photos: photos.length,
    rawPhotos: photos.filter((r) => (r.value as { raw?: unknown })?.raw).length,
    settings: Object.keys(b.local).length,
  };
}

// ------------------------------------------------------------------ the browser side (reading and writing storage)

const req = <T>(r: IDBRequest<T>) => new Promise<T>((ok, fail) => { r.onsuccess = () => ok(r.result); r.onerror = () => fail(r.error); });

function openDb(name: string, version?: number, upgrade?: (db: IDBDatabase) => void): Promise<IDBDatabase> {
  return new Promise((ok, fail) => {
    const r = version ? indexedDB.open(name, version) : indexedDB.open(name);
    if (upgrade) r.onupgradeneeded = () => upgrade(r.result);
    r.onsuccess = () => ok(r.result);
    r.onerror = () => fail(r.error);
    r.onblocked = () => fail(new Error(`Storage "${name}" is in use: close LookLab's other tabs, then import again.`));
  });
}

/** Reads LookLab's storage in this browser. Read only: nothing is written or changed. */
export async function collect(from: string): Promise<Backup> {
  const local: Record<string, string> = {};
  for (let i = 0; i < localStorage.length; i++) {
    const k = localStorage.key(i);
    if (k && isLookLabKey(k)) local[k] = localStorage.getItem(k) ?? '';
  }
  const idb: DbDump[] = [];
  const names = (await indexedDB.databases()).filter((d) => d.name && isLookLabKey(d.name));
  for (const info of names) {
    // opened at its own version (no version given), so no upgrade can run
    const db = await openDb(info.name!);
    const stores: StoreDump[] = [];
    for (const sn of Array.from(db.objectStoreNames)) {
      const s = db.transaction(sn, 'readonly').objectStore(sn);
      const keys = s.keyPath === null ? await req(s.getAllKeys()) : null;
      const values = await req(s.getAll());
      stores.push({
        name: sn, keyPath: s.keyPath as StoreDump['keyPath'], autoIncrement: s.autoIncrement,
        indexes: Array.from(s.indexNames).map((n) => { const x = s.index(n); return { name: n, keyPath: x.keyPath as string, unique: x.unique, multiEntry: x.multiEntry }; }),
        records: values.map((value, i) => (keys ? { key: keys[i], value } : { value })),
      });
    }
    idb.push({ name: db.name, version: db.version, stores });
    db.close();
  }
  return { made: new Date().toISOString(), from, local, idb };
}

/** Replaces LookLab's storage in this browser with the backup's. */
export async function restore(b: Backup) {
  for (const k of Object.keys(localStorage)) if (isLookLabKey(k) && !(k in b.local)) localStorage.removeItem(k);
  for (const [k, v] of Object.entries(b.local)) localStorage.setItem(k, v);
  for (const d of b.idb) {
    const have = (await indexedDB.databases()).find((x) => x.name === d.name)?.version ?? 0;
    const db = await openDb(d.name, Math.max(have, d.version), (db) => {
      for (const s of d.stores) if (!db.objectStoreNames.contains(s.name)) {
        const os = db.createObjectStore(s.name, { keyPath: s.keyPath ?? undefined, autoIncrement: s.autoIncrement });
        for (const x of s.indexes) os.createIndex(x.name, x.keyPath, { unique: x.unique, multiEntry: x.multiEntry });
      }
    });
    for (const s of d.stores) {
      const tx = db.transaction(s.name, 'readwrite'), os = tx.objectStore(s.name);
      os.clear();
      for (const r of s.records) os.put(r.value, s.keyPath === null ? r.key as IDBValidKey : undefined);
      await new Promise<void>((ok, fail) => { tx.oncomplete = () => ok(); tx.onerror = () => fail(tx.error); tx.onabort = () => fail(tx.error); });
    }
    db.close();
  }
}
