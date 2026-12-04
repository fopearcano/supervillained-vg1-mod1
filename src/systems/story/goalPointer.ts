/**
 * Where a walk's goal pointer goes (ui/hud/offscreenArrow.ts draws it), in view px. Pure (tested
 * in tests/goalPointer.test.ts); the numbers are STORY.GOAL_POINTER.
 *
 * A target is seen when it is inside the view's play area (below the HUD, above the bottom edge)
 * and, while the visor is down, inside its slit. Otherwise an arrow points at it from the view's
 * edge, kept under the HUD, above the thumb buttons and inside the slit. The goal's name sits
 * above a target in view, or beside the arrow on the side toward the middle of the screen; held
 * sideways, never on the thumb buttons or the resting joystick in the bottom corners.
 */
import { STORY } from '../../config';

const P = STORY.GOAL_POINTER;
const clamp = (v: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, v));

/**
 * The play area's limits for a `w` x `h` view: upright, under the HUD and above the thumb buttons
 * (TOP, BOTTOM_CLEAR); held sideways (wider than tall) the HUD's band is short and the buttons sit
 * in the bottom corners, so the LANDSCAPE_ limits, or under `hudBottom` (the HUD's lowest line,
 * px) when a long objective and a mode bar take the band lower. Upright `hudBottom` is not read.
 */
function limits(w: number, h: number, hudBottom: number): { visibleTop: number; top: number; bottomClear: number } {
  return w > h
    ? {
        visibleTop: Math.max(P.LANDSCAPE_VISIBLE_TOP, hudBottom + 4),
        top: Math.max(P.LANDSCAPE_TOP, hudBottom + P.SIZE + 2),
        bottomClear: P.LANDSCAPE_BOTTOM_CLEAR,
      }
    : { visibleTop: P.VISIBLE_TOP, top: P.TOP, bottomClear: P.BOTTOM_CLEAR };
}

/** The visor's slit: what lies above `top` or below `bottom` is under a band. */
export interface PointerSlit {
  readonly top: number;
  readonly bottom: number;
}

export interface PointerPlace {
  /** The target is in sight: no arrow. */
  seen: boolean;
  /** The arrow's centre (whole px) and the direction it points in (radians, screen space). */
  x: number;
  y: number;
  angle: number;
}

/**
 * The pointer for a target at (`vx`, `vy`) on a `w` x `h` view; `slit` while the visor is down
 * (null otherwise); `hudBottom` the HUD's lowest line (read sideways only).
 */
export function goalPointer(vx: number, vy: number, w: number, h: number, slit: PointerSlit | null, hudBottom = 0): PointerPlace {
  const L = limits(w, h, hudBottom);
  const offView = vx < 0 || vy < L.visibleTop || vx > w || vy > h - P.VISIBLE_BOTTOM;
  const underBand = !!slit && (vy < slit.top || vy > slit.bottom);
  if (!offView && !underBand) return { seen: true, x: vx, y: vy, angle: 0 };
  const cx = w / 2;
  const cy = h / 2;
  const angle = Math.atan2(vy - cy, vx - cx);
  let lo: number = L.top;
  let hi = h - L.bottomClear;
  if (slit) {
    lo = Math.max(L.top, slit.top + P.SIZE);
    hi = Math.min(h - L.bottomClear, slit.bottom - P.SIZE);
    if (hi < lo) lo = hi = slit.top + P.SIZE;
  }
  return {
    seen: false,
    x: Math.round(clamp(cx + Math.cos(angle) * w, P.EDGE, w - P.EDGE)),
    y: Math.round(clamp(cy + Math.sin(angle) * h, lo, hi)),
    angle,
  };
}

/**
 * The centre of the goal's name (`tw` x `th` px) for pointer `p`: CAPTION_LIFT px above a target
 * in sight, or one text height over the top of a tall one (`top`: px it stands above its ground
 * point, an exit landmark) if that is higher, not above TOP (LANDSCAPE_TOP sideways, or under
 * `hudBottom`); beside the arrow otherwise; whole px, kept 4 px inside the view. Held sideways, a
 * name that would sit in a bottom corner (the thumb buttons, the resting joystick) goes up over it.
 */
export function captionCentre(p: PointerPlace, tw: number, th: number, w: number, h: number, top = 0, hudBottom = 0): { x: number; y: number } {
  let x = p.x;
  let y = Math.max(limits(w, h, hudBottom).top, p.y - Math.max(P.CAPTION_LIFT, top + th));
  if (!p.seen) {
    const cos = Math.cos(p.angle);
    const sin = Math.sin(p.angle);
    const gap = P.SIZE + 3 + (Math.abs(cos) * tw) / 2 + (Math.abs(sin) * th) / 2;
    x = p.x - cos * gap;
    y = p.y - sin * gap;
  }
  x = clamp(x, 4 + tw / 2, w - 4 - tw / 2);
  y = clamp(y, 4 + th / 2, h - 4 - th / 2);
  if (w > h) {
    // The corners' tops (CORNER_H up from the bottom) and inner edges (CORNER_W in from the sides).
    const inCorner = x - tw / 2 < P.LANDSCAPE_CORNER_W || x + tw / 2 > w - P.LANDSCAPE_CORNER_W;
    const cornerTop = h - P.LANDSCAPE_CORNER_H;
    if (inCorner && y + th / 2 > cornerTop) y = Math.max(4 + th / 2, cornerTop - 2 - th / 2);
  }
  return { x: Math.round(x), y: Math.round(y) };
}
