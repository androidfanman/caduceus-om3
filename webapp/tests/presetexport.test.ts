// Films as Lightroom presets and Capture One styles: read back with LookLab's own importers. Made-up films.
import { describe, expect, it } from 'vitest';
import { parseCaptureOne, parseLightroom } from '../src/convert';
import { blankLook, type Look } from '../src/pack';
import { c1Style, lrHsl, lrPreset } from '../src/presetexport';

const film = (): Look => {
  const l = blankLook('colour', 'Test & Film');
  l.sat[3] = 4;                                    // Red stronger (UI order: Yellow, Orange, Orange-red, Red, ...)
  l.tone = { ...l.tone, shadows: 2, highlights: -2 };
  l.rgb = { r: [1, 1, 2, 2, 3], g: [0, 0, 0, 0, 0], b: [0, -1, 0, 1, 1] };
  l.mix = [1, 2, 0, 0, -1, 0];
  l.split = { sh_color: 6, sh: 2, hl_color: 1, hl: 1.5 };
  l.tone_balance = 2;
  l.film_grain = 2;
  l.vignette = -2;
  l.film_wb = { mode: 'shade' };
  return l;
};

describe('Lightroom preset', () => {
  const x = lrPreset(film(), 'Test folder'), p = parseLightroom(x, 'x.xmp');
  it('reads back with its name, folder and Camera Natural', () => {
    expect(p.name).toBe('Test & Film');
    expect(x).toContain('<rdf:li xml:lang="x-default">Test folder</rdf:li>');
    expect(p.strings.CameraProfile).toBe('Camera Natural');
  });
  it('carries the colours: a stronger red reads as a stronger Red band', () => {
    expect(p.s.SaturationAdjustmentRed).toBeGreaterThanOrEqual(4);
    expect(Math.abs(p.s.SaturationAdjustmentBlue)).toBeLessThan(2);
    const flat = lrHsl(blankLook('colour', 'x'));
    expect([...flat.hue, ...flat.sat, ...flat.lum].every((v) => v === 0)).toBe(true);
  });
  it('carries the curves, split toning, grain, vignette and the WB mode', () => {
    expect(p.curves.ToneCurvePV2012.length).toBeGreaterThan(2);
    expect(p.curves.ToneCurvePV2012Red[2][1]).toBeGreaterThan(128);                       // red lifted in the middle
    expect(p.curves.ToneCurvePV2012Green).toEqual([[0, 0], [255, 255]]);
    expect(p.s.SplitToningShadowSaturation).toBe(20);
    expect(p.s.SplitToningHighlightSaturation).toBe(15);
    expect(p.s.SplitToningBalance).toBe(40);
    expect(p.s.SplitToningShadowHue).toBeGreaterThan(200); expect(p.s.SplitToningShadowHue).toBeLessThan(240);   // blue
    expect(p.s.GrainAmount).toBeGreaterThan(0);
    expect(p.s.PostCropVignetteAmount).toBeLessThan(0);                                   // darker corners
    expect(p.s.Temperature).toBe(7500);
    expect(p.s.RedSaturation).toBe(12);
  });
});

describe('Capture One style', () => {
  const p = parseCaptureOne(c1Style(film()), 'x.costyle');
  it('reads back with its name, curves, colour balance, saturation and grain', () => {
    expect(p.name).toBe('Test & Film');
    expect(p.e.GradationCurve.split(';').length).toBeGreaterThan(2);
    expect(p.e.GradationCurveRed.split(';')[2].split(',').map(Number)[1]).toBeGreaterThan(0.5);
    const sh = p.e.ColorBalanceShadow.split(';').map(Number);
    expect(sh[2]).toBeGreaterThan(sh[0]);                                                // shadows towards blue
    expect(Number(p.e.Saturation)).toBeGreaterThan(0);
    expect(Number(p.e.FilmGrainAmount)).toBeGreaterThan(0);
    expect(Number(p.e.VignettingAmount)).toBeLessThan(0);
  });
});
