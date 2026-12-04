/** Where OPTIONS puts its heading and its rows (ui/screens/optionsScene.ts). */
export interface OptionsPlace {
  /** The rows' top. */
  top: number;
  /** The height the rows must fit in (Menu.layout's `maxHeight`). */
  room: number;
  /** The heading's centre line, or null: hidden to make way for the rows. */
  headingY: number | null;
}

/**
 * Where OPTIONS goes in a view `w` x `h` (logical px), given its menu's width and height when it
 * must fit a height (Menu.widthWithin, Menu.heightWithin). Pure (tested).
 * - As always: the heading at 22 % of the height, the rows a third of the way down, raised on a
 *   short screen so BACK stays on it; on the shortest, the rows close up, then go in columns (a
 *   screen held sideways).
 * - An upright view too narrow for those columns (the full game's 12 rows, since DIFFICULTY, in a
 *   view 258 to 277 px tall: a short browser window): the heading makes way and the rows keep one
 *   column from the top margin down.
 */
export function optionsPlace(w: number, h: number, widthWithin: (room: number) => number, heightWithin: (room: number) => number): OptionsPlace {
  const room = h - 32 - 8;
  const tight = h - 16;
  if (widthWithin(room) > w && widthWithin(tight) <= w) return { top: 8, room: tight, headingY: null };
  const top = Math.max(32, Math.min(Math.round(h * 0.32), h - heightWithin(room) - 8));
  return { top, room, headingY: Math.min(Math.round(h * 0.22), top - 24) };
}
