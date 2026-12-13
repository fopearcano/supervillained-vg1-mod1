import type { BuildingPlacement } from '../../systems/world/buildings';

/**
 * What a story stage is made of (the maps themselves: storyMaps.ts, and each level's errand stages
 * in errands/). Kept apart so the errand files can use it without importing storyMaps.ts.
 */

export type ThemeKey =
  | 'greenzone'
  | 'study'
  | 'jerusalem'
  | 'darkwood'
  | 'venice'
  | 'sea'
  | 'emir'
  | 'island'
  | 'zara'
  | 'winter'
  | 'road'
  | 'palace'
  | 'desert'
  | 'constantinople'
  | 'shattered';

export interface StoryMap {
  theme: ThemeKey;
  /** Ground under props and markers. */
  base: string;
  rows: readonly string[];
  /**
   * The ground drawn outside the map where its edge is open (a legend symbol of a solid ground:
   * '#', '%' or '~'); default `APRON_BY_THEME`. Drawing only (systems/world/apron.ts).
   */
  apron?: string;
  /**
   * Buildings bigger than a tile (systems/world/buildings.ts): each on a rectangle of '%' tiles of
   * the rows, (i, j) its back (top) corner. Drawing only: the rows stay the collision.
   */
  buildings?: readonly BuildingPlacement[];
}

/**
 * What lies beyond a map whose edge is open, by theme: forest outdoors, walls in rooms and cities,
 * the sea around ships and islands (systems/world/apron.ts). A solid edge continues itself.
 */
export const APRON_BY_THEME: Readonly<Record<ThemeKey, string>> = {
  greenzone: '#',
  study: '%',
  jerusalem: '#',
  darkwood: '#',
  venice: '~',
  sea: '~',
  emir: '%',
  island: '~',
  zara: '#',
  winter: '#',
  road: '#',
  palace: '%',
  desert: '#',
  constantinople: '%',
  shattered: '#',
};

/**
 * Adds a regular paving/trail motif to otherwise flat story stages without moving script markers
 * or adding collision. Both symbols must be walkable ground, so actor paths and saved scripts keep
 * exactly the same topology while the location gains readable districts and route lines.
 */
export function structureStoryRows(rows: readonly string[], base: string, accent: string, period = 7): readonly string[] {
  const mid = Math.floor(period / 2);
  return rows.map((row, y) =>
    [...row]
      .map((ch, x) => {
        if (ch !== base) return ch;
        const vertical = x % period === mid && Math.floor(y / period) % 2 === 0;
        const horizontal = y % period === mid && Math.floor(x / period) % 2 === 1;
        const corner = x % period === mid + 1 && y % period === mid + 1;
        return vertical || horizontal || corner ? accent : ch;
      })
      .join(''),
  );
}
