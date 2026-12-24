// The Color Filter wheel follows the camera's page (research/notes/2026-12-24-the-color-filter-page-s-wheel.md).
import { describe, expect, it } from 'vitest';
import { BW_FILTERS } from '../src/curves';
import { FILTER_ORDER, FILTER_WHEEL as W, filterAt, filterHue, filterKnob, filterWheelPixels } from '../src/filterwheel';

describe('the Color Filter wheel', () => {
  it('has the filters clockwise in the camera\'s order', () => {
    expect(FILTER_ORDER.map((f) => BW_FILTERS[f])).toEqual(['None', 'Yellow', 'Orange', 'Red', 'Magenta', 'Blue', 'Cyan', 'Green', 'Yellow-Green']);
  });
  it('reads back every filter and level from where its knob sits', () => {
    for (const filter of FILTER_ORDER) for (const level of [1, 2, 3]) expect(filterAt(...filterKnob(filter, level))).toEqual({ filter, level });
    expect(filterAt(...filterKnob(3, 0)).level).toBe(0);
  });
  it('shows each filter\'s own color at its place on the rim', () => {
    const at = (name: string) => filterHue(FILTER_ORDER.indexOf(BW_FILTERS.indexOf(name) as 0) * W.step);
    const [yr, yg, yb] = at('Yellow'), [rr, rg, rb] = at('Red'), [gr, gg, gb] = at('Green'), [br, bg, bb] = at('Blue');
    expect(Math.min(yr, yg)).toBeGreaterThan(yb + 80);
    expect(rr).toBeGreaterThan(Math.max(rg, rb) + 80);
    expect(gg).toBeGreaterThan(Math.max(gr, gb) + 80);
    expect(bb).toBeGreaterThan(Math.max(br, bg) + 60);
    for (let d = 0; d < 360; d++) filterHue(d).forEach((v, i) => expect(Math.abs(v - filterHue(d + 1)[i])).toBeLessThan(8));   // no jump, past the top too
  });
  it('is dark inside on None and colored with a filter, with an opaque rim and nothing past the shadow', () => {
    const at = (colored: boolean, x: number, y: number) => { const p = filterWheelPixels(colored), i = 4 * (y * W.size + x); return [...p.slice(i, i + 4)]; };
    expect(at(false, 236, 156).slice(0, 3)).toEqual([0, 0, 0]);
    const [r, , b, a] = at(true, 270, 156);
    expect(r).toBeGreaterThan(b + 30);
    expect(a).toBeGreaterThan(200);
    expect(at(true, 295, 156)[3]).toBe(255);
    expect(at(true, 1, 1)[3]).toBe(0);
  });
});
