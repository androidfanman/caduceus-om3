// A made-up film list for tests/filmiso.test.ts (no real film's values): 17 films, three empty numbers, eight ISOs.
import { blankLook, type Look } from '../src/pack';
import type { Bank } from '../src/om3';

export const ISOS: Record<number, number> = { 0: 80, 1: 100, 3: 200, 6: 800, 9: 3200, 12: 12800, 16: 102400, 19: 1250 };
const EMPTY = new Set([4, 10, 15]);

export function madeUpBank(): Bank {
  return Array.from({ length: 4 }, (_, k) => Array.from({ length: 5 }, (_, v): Look | null => {
    const j = 5 * k + v;
    if (EMPTY.has(j)) return null;
    const l = blankLook(j % 7 === 3 ? 'mono' : 'colour', `Test film ${j + 1}`);
    l.hue = l.hue.map((_, i) => ((i * 3 + j) % 15) - 7);
    l.light = l.light.map((_, i) => ((i + 2 * j) % 11) - 5);
    l.tone = { ...l.tone, shadows: (j % 5) - 2, highlights: 2 - (j % 4) };
    l.advice = { ...l.advice, contrast: (j % 3) - 1 };
    if (ISOS[j]) l.film_iso = ISOS[j];
    return l;
  }));
}
