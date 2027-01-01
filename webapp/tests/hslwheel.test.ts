// LookLab's wheel for the Color wheel and Split toning: where the dots sit, and the disc.
import { describe, expect, it } from 'vitest';
import { HSL_WHEEL as W, hslDot, hslWheelPixels, tintDot, wheelAt } from '../src/hslwheel';

describe('the HSL wheel', () => {
  it('reads back every dot it places', () => {
    for (let i = 0; i < 12; i++) {
      for (let v = -5; v <= 5; v++) expect(wheelAt(...hslDot(i, v))).toMatchObject({ i, hsl: v });
      for (let n = 1; n <= 10; n++) expect(wheelAt(...tintDot(i, n))).toMatchObject({ i, tint: n });
      expect(tintDot(i, 0)).toEqual([W.size / 2, W.size / 2]);
    }
  });
  it('has Yellow at the top and goes clockwise, + outward', () => {
    expect(hslDot(0, 0)).toEqual([W.size / 2, W.size / 2 - W.zero]);
    expect(hslDot(3, 0)[0]).toBeGreaterThan(W.size / 2);
    expect(hslDot(0, 5)[1]).toBeLessThan(hslDot(0, 0)[1]);
  });
  it('is gray and faint in the middle, solid color at the rim, clear past the shadow', () => {
    const n = W.size, px = hslWheelPixels(1), at = (r: number, deg: number) => {
      const t = (deg * Math.PI) / 180, p = 4 * (Math.round((n - 1) / 2 - r * Math.cos(t)) * n + Math.round((n - 1) / 2 + r * Math.sin(t)));
      return [...px.slice(p, p + 4)];
    };
    const middle = at(0, 0), yellow = at(118, 0), red = at(118, 90), blue = at(118, 180);
    expect(Math.max(...middle.slice(0, 3)) - Math.min(...middle.slice(0, 3))).toBeLessThan(25);
    expect(middle[3]).toBeLessThan(50);
    expect([yellow[3], red[3], blue[3]]).toEqual([255, 255, 255]);
    expect(yellow[0] + yellow[1]).toBeGreaterThan(400);
    expect(red[0]).toBeGreaterThan(red[1] + red[2]);
    expect(blue[2]).toBeGreaterThan(blue[0] + blue[1]);
    expect(px[3]).toBe(0);
  });
});
