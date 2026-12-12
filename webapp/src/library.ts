// The film sims Library in the sidebar (owner 2026-12-02: the Film sims window was "confusing, not user friendly, and
// cumbersome"; a Library tab beside the list instead): its sections, makers and order. The page itself is in main.ts.
import { CAMERA_FILMS, FILMS, FILM_GROUPS, type Film } from './om3films';

/** A to Z, ignoring case (owner 2026-12-02: the Library A to Z, except The 20 in their FILM 1–20 order). */
export const byName = <T extends { name: string }>(a: T, b: T) => a.name.localeCompare(b.name, undefined, { sensitivity: 'base', numeric: true });

/** A film's maker, for the Library's sub-sections (owner 2026-12-02: "seperate fuji and kodak"). */
export const BRANDS = ['Kodak', 'Fujifilm', 'Other makers'] as const;
export function brandOf(f: Film): (typeof BRANDS)[number] {
  if (/^Kodak\b/i.test(f.film)) return 'Kodak';
  if (/^Fuji(color|chrome|film)?\b/i.test(f.film)) return 'Fujifilm';
  return 'Other makers';
}
/** Films split by maker, each A to Z; one part without a title when they are all by one maker. */
export function byBrand(fs: Film[]): [string, Film[]][] {
  const parts = BRANDS.map((b) => [b, fs.filter((f) => brandOf(f) === b).sort(byName)] as [string, Film[]]).filter(([, x]) => x.length);
  return parts.length > 1 ? parts : [['', [...fs].sort(byName)]];
}

/** The Library's groups: its filter buttons and sections (The 20, then each kind of film). */
export const LIB_GROUPS: [string, string, (f: Film) => boolean][] = [
  ['camera', 'The 20', (f) => CAMERA_FILMS.includes(f)],
  ...FILM_GROUPS.map(([g, label]) => [g, label.replace(/ simulations?/i, ''), (f: Film) => f.group === g] as [string, string, (f: Film) => boolean]),
];
/** A section's title (the Fujifilm camera simulations say so, apart from the Fujifilm films under each kind). */
export const sectionTitle = (g: string, label: string) => (g === 'fuji' ? 'Fujifilm simulations' : label);

/** Each kind's films that are not among The 20, by maker: [section title, maker, films]. */
export function librarySections(hit: (f: Film) => boolean = () => true): [string, string, string, Film[]][] {
  return LIB_GROUPS.slice(1).flatMap(([g, label, test]) => byBrand(FILMS.filter((f) => test(f) && !CAMERA_FILMS.includes(f) && hit(f)))
    .filter(([, fs]) => fs.length).map(([brand, fs]) => [g, sectionTitle(g, label), brand, fs] as [string, string, string, Film[]]));
}
