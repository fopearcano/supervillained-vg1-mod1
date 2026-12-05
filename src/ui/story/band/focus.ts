/** Keyboard focus on a page of buttons laid out freely (pure, tested). */

export interface FocusRect {
  x: number;
  y: number;
  w: number;
  h: number;
}

export type FocusDir = 'up' | 'down' | 'left' | 'right';

/**
 * The item an arrow key moves to from `from`: the nearest whose centre lies that way (within
 * about 60 degrees of it), a sideways step counting twice a straight one; none that way: it stays.
 */
export function nextFocus(rects: readonly FocusRect[], from: number, dir: FocusDir): number {
  const a = rects[from];
  if (!a) return 0;
  const ax = a.x + a.w / 2;
  const ay = a.y + a.h / 2;
  const [dx, dy] = dir === 'left' ? [-1, 0] : dir === 'right' ? [1, 0] : dir === 'up' ? [0, -1] : [0, 1];
  let best = from;
  let bestCost = Infinity;
  rects.forEach((r, i) => {
    if (i === from) return;
    const ex = r.x + r.w / 2 - ax;
    const ey = r.y + r.h / 2 - ay;
    const along = ex * dx + ey * dy;
    if (along <= 1) return;
    const across = Math.abs(ex * dy - ey * dx);
    // Only what lies that way (within about 60 degrees either side), not just a pixel past it.
    if (across > along * 2) return;
    const cost = along + across * 2;
    if (cost < bestCost) {
      bestCost = cost;
      best = i;
    }
  });
  return best;
}
