import { describe, expect, it } from 'vitest';
import { CAMERA_FILMS, FILMS } from '../src/om3films';
import { brandOf, byBrand, byName, librarySections } from '../src/library';

describe('the film sims Library', () => {
  it('sorts A to Z, ignoring case, numbers in order', () => {
    expect([{ name: 'b' }, { name: 'Portra 800' }, { name: 'a' }, { name: 'Portra 160' }].sort(byName).map((x) => x.name)).toEqual(['a', 'b', 'Portra 160', 'Portra 800']);
  });
  it('splits by maker only when there is more than one', () => {
    const kodak = FILMS.filter((f) => brandOf(f) === 'Kodak'), fuji = FILMS.filter((f) => brandOf(f) === 'Fujifilm');
    expect(kodak.length).toBeGreaterThan(0); expect(fuji.length).toBeGreaterThan(0);
    expect(byBrand([...fuji, ...kodak]).map(([b]) => b)).toEqual(['Kodak', 'Fujifilm']);
    expect(byBrand(kodak).map(([b]) => b)).toEqual(['']);
  });
  it('lists every film once: The 20 apart, the rest in their sections', () => {
    const rest = librarySections().flatMap(([, , , fs]) => fs);
    expect(rest.length + CAMERA_FILMS.length).toBe(FILMS.length);
    expect(new Set(rest).size).toBe(rest.length);
    expect(rest.some((f) => CAMERA_FILMS.includes(f))).toBe(false);
  });
});
