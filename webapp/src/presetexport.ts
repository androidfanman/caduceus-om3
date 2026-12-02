// Films as Lightroom presets (.xmp) and Capture One styles (.costyle) (owner 2026-11-30: "I also what to be able to
// export film sims as lightroom presets and capture one presets"), for raw files in those programs.
//
// Like the RapidRAW export (src/rapidraw.ts), these are approximations: Lightroom and Capture One start from their
// own raw rendering, not the OM-3's JPEG engine, so a film keeps its character, not exact colour. The Lightroom preset
// asks for the "Camera Natural" profile (Lightroom's match of the camera's Natural mode, for Olympus / OM System raws)
// so it starts as close to the camera as Lightroom can. What each takes:
//   Lightroom: the 12 colours' Hue / Saturation / Light -> the 8 HSL bands (fitted with the same band model the
//     importer uses, src/convert.ts lrBands, on colours run through the preview's colour engine); tone + contrast ->
//     the point curve; RGB curves -> the red / green / blue point curves; Color Mix -> Calibration's primaries;
//     split toning + Tone Balance -> Split Toning; Film Grain -> Grain; Shading -> Post-Crop Vignetting; Glow /
//     Clarity -> Clarity; the film's WB mode -> a Custom white balance in kelvin (Auto: as shot). Not taken: the WB
//     shift (a raw preset can't add to the white balance it is given), Halation, Border, Sharp.
//   Capture One: tone + contrast -> the RGB curve; RGB curves -> the red / green / blue curves; split toning -> Color
//     Balance (shadows / highlights); the 12 colours' saturation -> Saturation as one value (the Color Editor's format
//     is not published, so the per-colour changes can't be written); Film Grain, Clarity / Glow, Shading.
import { CHANNELS, curveDelta } from './curves';
import { grainStrength } from './om3';
import { type Look } from './pack';
import { sectorLut, filmWbKelvin } from './preview';
import { engine, fit, hsvToRgb, lumaCurve, rgbToHsv } from './rapidraw';
import { SPLIT_COLOURS } from './split';

const clamp = (x: number, lo: number, hi: number) => (x < lo ? lo : x > hi ? hi : x);
const esc = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

// ---------------------------------------------------------------- Lightroom
export const LR_COLOURS = ['Red', 'Orange', 'Yellow', 'Green', 'Aqua', 'Blue', 'Purple', 'Magenta'] as const;
const LR_CENTRES = [0, 30, 60, 120, 180, 240, 270, 300];
/** Weights of the 8 Lightroom colour bands for an HSV hue (as the importer's model, src/convert.ts lrBands). */
function lrBands(h: number): number[] {
  const w = new Array(8).fill(0);
  for (let k = 0; k < 8; k++) {
    const a = LR_CENTRES[k], b = k < 7 ? LR_CENTRES[k + 1] : 360, d = ((h - a) % 360 + 360) % 360;
    if (d <= b - a) { const f = d / (b - a); w[k] += 1 - f; w[(k + 1) % 8] += f; break; }
  }
  return w;
}
const S0 = 0.6, V0 = 0.75;   // the fit's colours: well saturated, mid bright

/** The 8 Lightroom HSL bands that best reproduce the film's 12 colours (as the importer reads them back). */
export function lrHsl(look: Look): { hue: number[]; sat: number[]; lum: number[] } {
  const lut = sectorLut(look.hue, look.light, look.sat);
  const A: number[][] = [], th: number[] = [], ts: number[] = [], tl: number[] = [];
  for (let h = 0; h < 360; h += 2) {
    const out = engine(hsvToRgb(h, S0, V0), lut), [ho, so, vo] = rgbToHsv(...out);
    A.push(lrBands(h));
    th.push(((((ho - h + 540) % 360) - 180) / 30) * 100);          // the importer: 30° at ±100
    ts.push((so / S0 - 1) * 100);
    tl.push(((vo / V0 - 1) / (0.35 * S0)) * 100);                  // the importer: value x (1 + 0.35 l s)
  }
  const r = (t: number[]) => fit(A, t).map((v) => Math.round(clamp(v, -100, 100)) + 0);
  return { hue: r(th), sat: r(ts), lum: r(tl) };
}

/** A film's RGB curve as 0..255 points (5 points, at 0 / 25 / 50 / 75 / 100 %), or null when flat. */
function rgbPoints(look: Look, c: (typeof CHANNELS)[number]): [number, number][] | null {
  const v = look.rgb?.[c];
  if (!v || v.every((x) => !x)) return null;
  const d = curveDelta(v);
  return [0, 64, 128, 192, 255].map((x) => [x, Math.round(clamp(x + (d((x / 255) * 4095) * 255) / 4095, 0, 255))]);
}
/** The hue (degrees) of one of the wheel's 12 colours. */
const wheelHue = (i: number) => {
  const hex = SPLIT_COLOURS[((i % 12) + 12) % 12][1], n = parseInt(hex.slice(1), 16);
  return Math.round(rgbToHsv(((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255)[0]);
};
const grainAmount = (l: Look) => [0, 15, 25, 35, 50, 65][grainStrength(l)] ?? 0;
const grainSize = (l: Look) => ({ 1: 15, 2: 25, 3: 40 } as Record<number, number>)[l.grain_size ?? 2];
const stableId = (s: string) => {        // a UUID-like id from the name (the same film gives the same id)
  let a = 0x811c9dc5, b = 0x12345678;
  for (const ch of s) { a = Math.imul(a ^ ch.charCodeAt(0), 16777619) >>> 0; b = Math.imul(b ^ ch.charCodeAt(0), 2246822519) >>> 0; }
  // 32 hex digits, no dashes: as Lightroom writes a preset's UUID
  return [a, b, a ^ b, Math.imul(a, 31) ^ b].map((v) => (v >>> 0).toString(16).padStart(8, '0')).join('').toUpperCase();
};

/** A Lightroom / Camera Raw preset (.xmp) for one film. `group` is the preset folder Lightroom shows. */
export function lrPreset(look: Look, group = 'Caduceus OM-3'): string {
  const a: Record<string, string | number> = {
    PresetType: 'Normal', Cluster: '', UUID: stableId(`lr:${group}:${look.name}`), SupportsAmount: 'False', SupportsColor: 'True',
    SupportsMonochrome: 'False', SupportsHighDynamicRange: 'True', SupportsNormalDynamicRange: 'True', SupportsSceneReferred: 'True',
    SupportsOutputReferred: 'False', CameraModelRestriction: '', Copyright: '', ContactInfo: '', Version: '15.0', ProcessVersion: '11.0',
    CameraProfile: 'Camera Natural', HasSettings: 'True',
  };
  const hsl = lrHsl(look);
  LR_COLOURS.forEach((c, i) => { a[`HueAdjustment${c}`] = hsl.hue[i]; a[`SaturationAdjustment${c}`] = hsl.sat[i]; a[`LuminanceAdjustment${c}`] = hsl.lum[i]; });
  const k = filmWbKelvin(look.film_wb);
  if (k) { a.WhiteBalance = 'Custom'; a.Temperature = k; a.Tint = 0; }
  if (look.split && (look.split.sh || look.split.hl)) {
    a.SplitToningShadowHue = wheelHue(look.split.sh_color); a.SplitToningShadowSaturation = Math.round(clamp(look.split.sh * 10, 0, 100));
    a.SplitToningHighlightHue = wheelHue(look.split.hl_color); a.SplitToningHighlightSaturation = Math.round(clamp(look.split.hl * 10, 0, 100));
    a.SplitToningBalance = Math.round(clamp((look.tone_balance ?? 0) * 20, -100, 100));
  }
  if (look.mix && look.mix.some((x) => x)) {           // Color Mix -> Calibration's primaries (hue, saturation)
    const [rh, rs, gh, gs, bh, bs] = look.mix;
    Object.assign(a, { RedHue: rh * 6, RedSaturation: rs * 6, GreenHue: gh * 6, GreenSaturation: gs * 6, BlueHue: bh * 6, BlueSaturation: bs * 6 });
  }
  const g = grainAmount(look);
  if (g) { a.GrainAmount = g; a.GrainSize = grainSize(look); a.GrainFrequency = 50; }
  if (look.vignette) { a.PostCropVignetteAmount = clamp(look.vignette * 12, -100, 100); a.PostCropVignetteMidpoint = 50; a.PostCropVignetteFeather = 50; a.PostCropVignetteStyle = 1; }
  const e = look.effect;
  if (e?.type === 'clarity') a.Clarity2012 = e.strength * 12;
  else if (e && (e.type === 'bloom' || e.type === 'halation')) a.Clarity2012 = -e.strength * 12;
  const attrs = Object.entries(a).map(([k2, v]) => `   crs:${k2}="${esc(String(v))}"`).join('\n');
  const seq = (name: string, pts: [number, number][]) => `   <crs:${name}>\n    <rdf:Seq>\n${pts.map(([x, y]) => `     <rdf:li>${x}, ${y}</rdf:li>`).join('\n')}\n    </rdf:Seq>\n   </crs:${name}>`;
  const luma = lumaCurve(look).map((p) => [p.x, p.y] as [number, number]);
  const curves = [seq('ToneCurvePV2012', luma), ...(['r', 'g', 'b'] as const).map((c) => seq(`ToneCurvePV2012${{ r: 'Red', g: 'Green', b: 'Blue' }[c]}`, rgbPoints(look, c) ?? [[0, 0], [255, 255]]))];
  const alt = (name: string, text: string) => `   <crs:${name}>\n    <rdf:Alt>\n     <rdf:li xml:lang="x-default">${esc(text)}</rdf:li>\n    </rdf:Alt>\n   </crs:${name}>`;
  return `<x:xmpmeta xmlns:x="adobe:ns:meta/" x:xmptk="Caduceus LookLab">
 <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
  <rdf:Description rdf:about=""
    xmlns:crs="http://ns.adobe.com/camera-raw-settings/1.0/"
${attrs}
   crs:ToneCurveName2012="Custom">
${alt('Name', look.name)}
${alt('ShortName', look.name)}
${alt('SortName', look.name)}
${alt('Group', group)}
${alt('Description', look.notes || `${look.name}, a Caduceus film for the OM-3 (an approximation for raw files)`)}
${curves.join('\n')}
  </rdf:Description>
 </rdf:RDF>
</x:xmpmeta>
`;
}

// ---------------------------------------------------------------- Capture One
/** A Capture One style (.costyle) for one film. */
export function c1Style(look: Look): string {
  const e: [string, string][] = [];
  const curve = (pts: [number, number][]) => pts.map(([x, y]) => `${+(x / 255).toFixed(4)},${+(y / 255).toFixed(4)}`).join(';');
  e.push(['GradationCurve', curve(lumaCurve(look).map((p) => [p.x, p.y]))]);
  for (const [c, k] of [['r', 'Red'], ['g', 'Green'], ['b', 'Blue']] as const) e.push([`GradationCurve${k}`, curve(rgbPoints(look, c) ?? [[0, 0], [255, 255]])]);
  // split toning -> Color Balance in the shadows / highlights: gains toward the tint's colour (the importer's model)
  if (look.split && (look.split.sh || look.split.hl)) {
    const gains = (i: number, st: number, bal: number) => {
      const n = parseInt(SPLIT_COLOURS[((i % 12) + 12) % 12][1].slice(1), 16), c = [(n >> 16) & 255, (n >> 8) & 255, n & 255].map((v) => v / 255);
      const y = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2], amt = 0.035 * st * (1 + 0.1 * bal);
      return c.map((v) => +(1 + amt * (v - y)).toFixed(4)).join(';');
    };
    const b = look.tone_balance ?? 0;
    if (look.split.sh) e.push(['ColorBalanceShadow', gains(look.split.sh_color, look.split.sh, -b)]);
    if (look.split.hl) e.push(['ColorBalanceHighlight', gains(look.split.hl_color, look.split.hl, b)]);
  }
  const avgSat = look.sat.reduce((s, v) => s + v, 0) / 12;
  if (Math.abs(avgSat) >= 0.25) e.push(['Saturation', String(Math.round(avgSat * 8))]);
  const g = grainAmount(look);
  if (g) e.push(['FilmGrainAmount', String(g)], ['FilmGrainType', '2'], ['FilmGrainGranularity', String(grainSize(look) * 2)]);
  const ef = look.effect;
  if (ef?.type === 'clarity') e.push(['Clarity', String(ef.strength * 12)]);
  else if (ef && (ef.type === 'bloom' || ef.type === 'halation')) e.push(['Clarity', String(-ef.strength * 12)]);
  if (look.vignette) e.push(['VignettingAmount', (look.vignette * 0.3).toFixed(2)]);
  e.push(['Name', look.name], ['UUID', stableId(`c1:${look.name}`)]);
  return `<?xml version="1.0"?>\n<SL Engine="1300">\n${e.map(([k, v]) => `\t<E K="${esc(k)}" V="${esc(v)}" />`).join('\n')}\n</SL>\n`;
}
