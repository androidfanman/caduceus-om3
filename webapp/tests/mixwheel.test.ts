// The Color Mix wheel follows the camera's page: its numbers are firmware/rgbpics.py's.
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { MIX_WHEEL as W, mixDot, mixHue, mixWheelPixels } from '../src/mixwheel';
import { MIX_UNIT } from '../src/curves';

const PY = readFileSync(new URL('../../firmware/rgbpics.py', import.meta.url), 'utf8');
const numbers = (name: string) => PY.match(new RegExp(`^${name} = ([^#\\n]*)`, 'm'))![1].match(/-?[\d.]+/g)!.map(Number);

describe('the Color Mix wheel', () => {
  it('has the firmware wheel\'s numbers', () => {
    expect([...W.start]).toEqual(numbers('MX_ANG'));
    expect([W.degStep]).toEqual(numbers('MX_DEG'));
    expect([W.r0, W.rStep * 64]).toEqual(numbers('MX_R, MX_RS64'));
    expect([W.size]).toEqual(numbers('MX_SIZE'));
    expect([W.grey]).toEqual(numbers('MX_GREY'));
    expect([...W.sat]).toEqual(numbers('MX_SAT'));
    expect([...W.alpha]).toEqual(numbers('MX_ALPHA'));
    expect([...W.mark]).toEqual(numbers('MX_MARK'));
    expect([...W.rim]).toEqual(numbers('MX_RIM'));
    expect([...W.shadow]).toEqual(numbers('MX_SHADOW'));
    expect([...W.divider]).toEqual(numbers('MX_DIV'));
    expect([W.main, W.rest]).toEqual(numbers('    main, rest'));
    const unit = PY.match(/rest \+ h \* (\d+) \/ 256/);
    expect(MIX_UNIT).toBe(Number(unit![1]));
  });
  it('moves a dot counterclockwise with Hue and outward with Sat', () => {
    const [x, y] = mixDot(2, 0, 0);
    expect([x, y].map(Math.round)).toEqual([160, 247]);
    expect(mixDot(2, 7, 0)[0]).toBeGreaterThan(x);
    expect(mixDot(2, 0, 7)[1]).toBeCloseTo(247 + 7 * W.rStep);
  });
  it('turns red toward yellow, green toward cyan, blue toward purple', () => {
    expect(mixHue(0, 7)[1]).toBeGreaterThan(mixHue(0, 7)[2]);
    expect(mixHue(1, 7)[2]).toBeGreaterThan(mixHue(1, 7)[0]);
    expect(mixHue(2, 7)[0]).toBeGreaterThan(mixHue(2, 7)[1]);
  });
  it('is faint gray in the middle, half see-through color further out, clear past the shadow', () => {
    const px = mixWheelPixels(), at = (x: number, y: number) => [...px.slice(4 * (y * W.size + x), 4 * (y * W.size + x) + 4)];
    const [r, g, b, a] = at(160, 160);
    expect(Math.max(r, g, b) - Math.min(r, g, b)).toBeLessThan(40);
    expect(a).toBe(34);
    const [r2, g2, b2, a2] = at(...(mixDot(0, 0, 6).map(Math.round) as [number, number]));
    expect(r2).toBeGreaterThan(200);
    expect(Math.max(g2, b2)).toBeLessThan(120);
    expect(a2).toBe(128);
    expect(at(2, 2)[3]).toBe(0);
  });
  it('has 12 flat sides, an opaque rim and a shadow around it', () => {
    const px = mixWheelPixels(), at = (r: number, deg: number) => {
      const t = (deg * Math.PI) / 180, i = 4 * (Math.round(159.5 - r * Math.sin(t)) * W.size + Math.round(159.5 + r * Math.cos(t)));
      return [...px.slice(i, i + 4)];
    };
    const middle = W.rim[0] * Math.cos(Math.PI / 12) - W.rim[1] / 2;                // of the rim, at the middle of a side
    expect(at(middle, 45)).toEqual([...mixHue(0, 15 / W.degStep).map((v) => v * W.sat[1] + W.grey * (1 - W.sat[1])), 255].map((v) => expect.closeTo(v, -1)));
    expect(at(W.rim[0] - 2, 30)[3]).toBe(255);                                      // a corner reaches further out ...
    const [r, g, b, a] = at(W.rim[0] - 2, 45);                                      // ... than a side, where the shadow is
    expect([r, g, b]).toEqual([0, 0, 0]);
    expect(a).toBeGreaterThan(20);
    expect(a).toBeLessThan(100);
  });
});
