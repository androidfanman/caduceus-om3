import { describe, expect, it } from 'vitest';
import { countBackup, decodeBackup, encodeBackup, type Backup } from '../src/backup';

describe('LookLab backup file', () => {
  const b: Backup = {
    made: '2026-12-12T10:00:00.000Z', from: 'LookLab',
    local: {
      'caduceus.om3.lists.v1': JSON.stringify({ current: 'A', lists: { A: [[{ name: 'x' }, null], [null]], B: [[{ name: 'y' }]] }, more: { A: [{ name: 'z' }] } }),
      'caduceus.om3.saved.v1': JSON.stringify({ looks: [{ name: 's' }] }),
    },
    idb: [{ name: 'caduceus.om3.photos', version: 1, stores: [{ name: 'photos', keyPath: 'id', autoIncrement: false, indexes: [],
      records: [{ value: { id: 'p1', raw: new Uint8Array([1, 2, 3]), at: new Date(5) } }, { value: { id: 'p2', jpeg: new Blob([new Uint8Array([9])], { type: 'image/jpeg' }) } }] }] }],
  };
  it('reads back what it wrote, photos included', async () => {
    const back = decodeBackup(await encodeBackup(b).arrayBuffer());
    expect(back.local).toEqual(b.local);
    const recs = back.idb[0].stores[0].records.map((r) => r.value as Record<string, unknown>);
    expect(Array.from(recs[0].raw as Uint8Array)).toEqual([1, 2, 3]);
    expect((recs[0].at as Date).getTime()).toBe(5);
    expect((recs[1].jpeg as Blob).type).toBe('image/jpeg');
  });
  it('counts lists, films (after FILM 20 too), saved film sims and photos', () => {
    expect(countBackup(b)).toEqual({ lists: 2, looks: 3, saved: 1, photos: 2, rawPhotos: 1, settings: 2 });
  });
  it('refuses other files', () => {
    expect(() => decodeBackup(new TextEncoder().encode('not a backup at all').buffer as ArrayBuffer)).toThrow(/not a LookLab backup/);
  });
});
