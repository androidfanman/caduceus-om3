import { describe, expect, it } from 'vitest';
import { evLabel, exposureLut } from '../src/exposure';

describe('preview Exposure', () => {
  it('0 EV changes nothing; +1 EV doubles the light; black stays black, white clips', () => {
    const z = exposureLut(0);
    for (let i = 0; i < 256; i++) expect(z[i]).toBe(i);
    const up = exposureLut(1), dn = exposureLut(-1);
    expect(up[0]).toBe(0); expect(up[255]).toBe(255); expect(up[200]).toBe(255);
    expect(up[118]).toBeGreaterThan(155); expect(up[118]).toBeLessThan(165);   // 18% grey → 36%
    expect(dn[255]).toBeLessThan(190); expect(dn[255]).toBeGreaterThan(180);
  });
  it('says the stops as on the camera', () => {
    expect(evLabel(0)).toBe('0 EV'); expect(evLabel(1 / 3)).toBe('+1/3 EV'); expect(evLabel(-2 / 3)).toBe('−2/3 EV');
    expect(evLabel(4 / 3)).toBe('+1 1/3 EV'); expect(evLabel(-3)).toBe('−3 EV');
  });
});
