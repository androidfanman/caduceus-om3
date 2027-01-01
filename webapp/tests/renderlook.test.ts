// The preview's renderer gives the same picture as before it was made faster (the fixture was made by the older one, "color" and
// "black and white" again with the light curve of 2026-12-31).
import { describe, expect, it } from 'vitest';
import { blankProfile } from '../src/om3';
import type { Look } from '../src/pack';
import { renderLook } from '../src/preview';
import fixture from './renderlook.fixture.json';

const picture = (w: number, h: number) => ({ width: w, height: h, data: new Uint8ClampedArray(4 * w * h) }) as unknown as ImageData;
const W = 12, H = 9, photo = picture(W, H);
for (let i = 0; i < W * H; i++) photo.data.set([(i % W) * 23, Math.floor(i / W) * 31, (i * 37) % 256, 255], 4 * i);
function draw(o: Partial<Look>, src = photo): Uint8ClampedArray {
  const b = blankProfile('x'), out = picture(src.width, src.height);
  renderLook(src, out, { ...b, lens_correction: true, ...o, advice: { ...b.advice, ...o.advice } } as Look, { advice: true, camera: 'om3' });
  return out.data;
}

describe('renderLook', () => {
  for (const [name, { look, rgb }] of Object.entries(fixture)) {
    it(`draws ${name} as before`, () => {
      const want = Uint8Array.from(atob(rgb), (c) => c.charCodeAt(0)), got = draw(look as Partial<Look>).filter((_, i) => i % 4 < 3);
      expect(got).toHaveLength(want.length);
      expect(Math.max(...want.map((v, i) => Math.abs(v - got[i])))).toBeLessThanOrEqual(1);   // Math.sin and the like differ between engines
    });
  }
  it('draws the same again with what it kept for the size, also after other sizes', () => {
    const look: Partial<Look> = { film_grain: 3, grain_strength: 4, grain_size: 2, halation: 3, vignette: -2 }, first = draw(look);
    draw({ ...look, grain_size: 3 });
    for (const [w, h] of [[30, 20], [5, 40]]) draw(look, picture(w, h));
    expect(draw(look)).toEqual(first);
  });
});
