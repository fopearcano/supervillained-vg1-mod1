/**
 * What the action games' boards say, worded for the input in use (MiniGame.touch): where to tap
 * for a touch player, the keys otherwise (SPACE for the main press, the arrows as < > or UP). Pure,
 * so tests/actionGames.test.ts checks that each line fits the narrowest view it is drawn on.
 * The views: ui/minigames/laddersView.ts, boatView.ts (the tug's captions are level data, TugOptions).
 */

/**
 * The ladders upright: the count and the hint in two lines of the bar at the bottom, broken
 * between the two instructions, never inside one. The count leads the first line where its
 * widest (16/16) fits there in `maxChars` (the bar's width in glyphs), else it ends the second:
 * one arrangement for the whole climb.
 */
export function laddersInfo(touch: boolean, rung: number, rungs: number, maxChars: number): string {
  const n = `${Math.min(rungs, rung)}/${rungs}`;
  const [climb, side] = touch ? ['TAP MIDDLE: CLIMB', 'SIDES: LADDER'] : ['UP / SPACE: CLIMB', '< >: LADDER'];
  const widest = `${rungs}/${rungs} ${climb}`;
  return widest.length <= maxChars ? `${n} ${climb}\n${side}` : `${climb}\n${side} ${n}`;
}

/** The ladders sideways: the middle tap zone's name and the count (its sides read '< LADDER' and 'LADDER >' for both). */
export function laddersClimbZone(touch: boolean, rung: number, rungs: number): string {
  const n = `${Math.min(rungs, rung)}/${rungs}`;
  return touch ? `CLIMB ${n}` : `UP: CLIMB ${n}`;
}

/** The ladders sideways: the side zones' names (the arrows, for a thumb or the keys). */
export const LADDER_ZONE_NAMES = ['< LADDER', 'LADDER >'] as const;

/**
 * The boat's caption: bailing out after a swamp, almost there, or how to row (one short line
 * upright, over the sea; sideways the box at the bottom has room for the longer one).
 */
export function boatCaption(touch: boolean, sideways: boolean, bailing: boolean, progress: number): string {
  if (bailing) return 'BAILING OUT...';
  if (progress > 0.75) return 'ALMOST ALONGSIDE...';
  if (sideways) return touch ? 'TAP SLOWLY: ONE STROKE AT A TIME' : 'SPACE, SLOWLY: ONE STROKE AT A TIME';
  return touch ? 'TAP SLOWLY TO ROW' : 'SPACE, SLOWLY, TO ROW';
}

/** The boat's bars, each named over it. */
export const BOAT_BAR_NAMES = ['DISTANCE', 'WATER IN THE BOAT'] as const;
