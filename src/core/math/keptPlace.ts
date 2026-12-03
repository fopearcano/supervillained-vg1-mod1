/**
 * Where a popup kept in view goes held sideways (entities/effects/popups.ts, `keep` with
 * `keepClear`), pure (tested in tests/keptPlace.test.ts). Upright the popups keep their own clamp.
 *
 * A popup's origin is its bottom-centre (x, y) and it is `w` x `h`. It stays inside `area` (its
 * sides, its top: the HUD's band above it, its bottom) and out of the `avoid` rects (the thumbs'
 * corners, a HUD box) and of the kept popups already placed this step (`placed`, oldest first):
 * two lines clamped to the same place must not print over each other. Where it would cross one, it goes to
 * the nearest free place: its own x or just beside a rect, its own y or just above or below a
 * rect, or the area's top. A move up or down costs half a move sideways: a voice stays on the side
 * it comes from. With no free place it stays where the area puts it.
 */
import type { Rect } from './depth';

/** Room kept between two boxes (px): their outline and glow, and one clear pixel. */
export const KEPT_GAP = 3;

const overlaps = (x: number, y: number, w: number, h: number, r: Rect, gap: number): boolean =>
  x - w / 2 < r.x + r.w + gap && x + w / 2 > r.x - gap && y - h < r.y + r.h + gap && y > r.y - gap;

export function keptPlace(
  x: number,
  y: number,
  w: number,
  h: number,
  area: Rect,
  avoid: readonly Rect[],
  placed: readonly Rect[],
  gap = KEPT_GAP,
): { x: number; y: number } {
  // Inside the sides (centred when wider than the area), below the top and above the bottom.
  const half = w / 2;
  const wide = w >= area.w;
  const x0 = wide ? area.x + area.w / 2 : Math.min(Math.max(x, area.x + half), area.x + area.w - half);
  const y0 = Math.min(Math.max(y, area.y + h), area.y + area.h);
  const rects = [...avoid, ...placed];
  const free = (cx: number, cy: number) => !rects.some((r) => overlaps(cx, cy, w, h, r, gap));
  if (free(x0, y0)) return { x: x0, y: y0 };
  const xs = [x0];
  const ys = [y0, area.y + h];
  for (const r of rects) {
    if (!wide) xs.push(r.x - gap - half, r.x + r.w + gap + half);
    ys.push(r.y - gap, r.y + r.h + gap + h);
  }
  let best: { x: number; y: number } | null = null;
  let cost = Infinity;
  for (const cx of xs) {
    if (!wide && (cx - half < area.x || cx + half > area.x + area.w)) continue;
    for (const cy of ys) {
      if (cy - h < area.y || cy > area.y + area.h) continue;
      const c = 2 * Math.abs(cx - x0) + Math.abs(cy - y0);
      if (c < cost && free(cx, cy)) {
        best = { x: cx, y: cy };
        cost = c;
      }
    }
  }
  return best ?? { x: x0, y: y0 };
}
