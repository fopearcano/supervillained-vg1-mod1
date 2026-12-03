/**
 * The curved world (OPTIONS > WORLD): the ground drawn as a dome centred on the middle of the
 * screen, flat there and sinking more and more towards the edges, for a sense of depth.
 *
 * A point drawn at (x, y) on the flat stage, relative to the view's centre in logical px, is
 * shown `drop(x, y) = kx·x² + ky·y²` px lower; x is unchanged. That is the game's own camera
 * (2:1, about 30° above the ground) looking at a dome z = -(u²/2Rx + v²/2Ry) under the screen,
 * with u = x and v = 2y on the ground: kx = tilt / 2Rx, ky = 2·tilt / Ry.
 *
 * The same numbers bend the ground in the shader (`CurveFilter`, which needs the inverse:
 * `unbendY`) and place the upright things on it (`curveDrop`), so a character keeps his feet on
 * his tile. Pure: no PIXI, tested in tests/curve.test.ts.
 */

export interface Curve {
  /** Drop per px² across the screen. */
  readonly kx: number;
  /** Drop per px² up and down the screen. */
  readonly ky: number;
}

export const FLAT_CURVE: Curve = { kx: 0, ky: 0 };

export interface CurveShape {
  /** Dome radius across the screen, in ground px. */
  readonly RADIUS_X: number;
  /** Dome radius into the distance (up and down the screen), in ground px. */
  readonly RADIUS_Y: number;
}

/**
 * The curve for a dome shape on a view of `viewW` × `viewH` logical px. `tilt` is how much a
 * sinking ground point drops on screen (the cosine of the camera's elevation). `horizonLimit`
 * (0..1) keeps the view's top corners short of the dome's horizon, where the ground would fold
 * away: on a very tall screen the dome is made flatter along the screen rather than showing a
 * strip with no ground.
 */
export function curveFor(shape: CurveShape, tilt: number, horizonLimit: number, viewW: number, viewH: number): Curve {
  const kx = tilt / (2 * shape.RADIUS_X);
  let ky = (2 * tilt) / shape.RADIUS_Y;
  // The top corner (-viewW/2, -viewH/2) inverts while 1 - 4·ky·(viewH/2 + kx·(viewW/2)²) > 0.
  const reach = viewH / 2 + kx * (viewW / 2) ** 2;
  if (reach > 0) ky = Math.min(ky, horizonLimit / (4 * reach));
  return { kx, ky };
}

export function isFlat(c: Curve): boolean {
  return c.kx === 0 && c.ky === 0;
}

/**
 * How much lower the curve shows a point drawn at (x, y) from the view's centre. Past the dome's
 * horizon (y < -1/2ky, far above the view) the drop stops growing: the dome would fold those
 * points back down into view, so they stay up there, out of sight, instead.
 */
export function curveDrop(c: Curve, x: number, y: number): number {
  const v = c.ky > 0 ? Math.max(y, -1 / (2 * c.ky)) : y;
  return c.kx * x * x + c.ky * v * v;
}

/**
 * The inverse: the flat stage's y (from the view's centre) that the curve shows at (x, shownY),
 * or NaN above the horizon (nothing there). The shader in `CurveFilter` computes the same.
 */
export function unbendY(c: Curve, x: number, shownY: number): number {
  const t = shownY - c.kx * x * x;
  if (c.ky === 0) return t;
  // ky·y² + y - t = 0, the root on the near side of the horizon.
  const disc = 1 + 4 * c.ky * t;
  if (disc < 0) return NaN;
  return (2 * t) / (1 + Math.sqrt(disc));
}

/**
 * How many px above the view's top edge the ground shown in its top corners comes from: the
 * stage must be drawn (not culled) that far above the view while the curve is on. `lift` is how
 * much the whole drawing is raised (the stage's `WorldCurve` raises it by the followed
 * character's own drop, so he stays put).
 */
export function curveReach(c: Curve, viewW: number, viewH: number, lift = 0): number {
  if (isFlat(c)) return 0;
  const top = unbendY(c, viewW / 2, -viewH / 2 + lift);
  return Number.isFinite(top) ? Math.max(0, Math.ceil(-top - viewH / 2)) : viewH;
}

/**
 * What the world's effects ask of the curve (the stage's `WorldCurve`): how many px lower than on
 * the flat stage the point (x, y) (world px) is shown, so a popup, a spark or a ring drawn at a
 * point stays with what is shown there. Always 0 while the world is flat.
 */
export interface CurvedGround {
  dropAt(x: number, y: number): number;
}

/** The flat stage: nothing moves. */
export const FLAT_GROUND: CurvedGround = { dropAt: () => 0 };

/**
 * Something upright drawn in the ground's layers, not as an entity (the flames of a walk's fire):
 * while the world is curved the stage moves it out of the bent ground (`World.addStanding`) and
 * calls `stand(ground)` at every frame to move it down by the drop at its feet; `stand(null)`
 * once the world is flat again, back where it was.
 */
export interface Standing {
  stand(ground: CurvedGround | null): void;
}
