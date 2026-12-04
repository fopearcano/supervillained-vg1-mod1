/**
 * 7.3, the charge of 17 July 1203 (content/campaign/chapters/ch7.ts): the rules, pure. Each
 * battalion had "two of the most valiant men", and whatever they commanded was done (Clari 47):
 * Pierre calls the pace, and Zampanò keeps level with him in the line, "so well ranged and close
 * pressed that there was none so rash as to dare ride before another". His nerve fills while he is
 * level and drains while he is out of step; for a moment after each call nothing is lost (he
 * hears it, then answers it). While the Count of Flanders's battalion streams back to the camp,
 * his horse wants to go with them: a pull toward the camp he has to ride against.
 */

export interface Pt {
  x: number;
  y: number;
}

/** What Pierre calls: ride at a walk, hold where you are, at full speed, halt on the hillock. */
export type ChargeCall = 'walk' | 'hold' | 'gallop' | 'halt';

export interface LineCheck {
  /** Level with him: within `band` along the way they ride and `side` across it. */
  level: boolean;
  /** How far ahead of him (along the way; negative behind). */
  ahead: number;
  /** How far beside him, across the way. */
  across: number;
}

/**
 * Where Zampanò is in the line beside Pierre. `way` is the unit vector they ride along (toward the
 * emperor).
 */
export function lineCheck(me: Pt, pierre: Pt, way: Pt, band: number, side: number): LineCheck {
  const dx = me.x - pierre.x;
  const dy = me.y - pierre.y;
  const ahead = dx * way.x + dy * way.y;
  const across = Math.abs(dx * way.y - dy * way.x);
  return { level: Math.abs(ahead) < band && across < side, ahead, across };
}

/** What the notice says when he is out of step (null: level). */
export function outOfStep(c: LineCheck, band: number): 'ahead' | 'behind' | 'aside' | null {
  if (c.level) return null;
  if (c.ahead >= band) return 'ahead';
  if (c.ahead <= -band) return 'behind';
  return 'aside';
}

/**
 * His nerve after a step: up by `gain` a second while level, down by `lose` a second out of step,
 * unless a call came less than `react` seconds ago (then it only rises). Kept in 0..1.
 */
export function nerveStep(nerve: number, level: boolean, sinceCall: number, react: number, gain: number, lose: number, dt: number): number {
  const d = level ? gain : sinceCall < react ? 0 : -lose;
  return Math.max(0, Math.min(1, nerve + d * dt));
}

/** How fast Pierre rides at a call (tiles/s). */
export function callSpeed(call: ChargeCall, walk: number, gallop: number): number {
  return call === 'walk' ? walk : call === 'gallop' ? gallop : 0;
}

/**
 * The herd's pull on his horse (tiles/s, grid): toward the camp at `strength`, swaying a little
 * from side to side as the horses stream past (`t` seconds, any clock). None at the camp itself.
 */
export function herdPull(me: Pt, camp: Pt, strength: number, t: number): Pt {
  const dx = camp.x - me.x;
  const dy = camp.y - me.y;
  const d = Math.hypot(dx, dy);
  if (d < 1e-6 || strength <= 0) return { x: 0, y: 0 };
  const ux = dx / d;
  const uy = dy / d;
  // A sway across the pull, a third of its strength, with a beat of its own.
  const sway = Math.sin(t * 2.3) * 0.33;
  return { x: (ux - uy * sway) * strength, y: (uy + ux * sway) * strength };
}

/**
 * Pierre drawing rein before the hillock: his speed as a share of the gallop, from 1 when `left`
 * tiles remain is `draw` or more, down to `floor` as he arrives.
 */
export function drawRein(left: number, draw: number, floor: number): number {
  if (left >= draw) return 1;
  return Math.max(floor, left / draw);
}
