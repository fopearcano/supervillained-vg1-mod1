import { Rectangle, type Container } from 'pixi.js';
import { WORLD_CURVE } from '../../config';
import { CurveFilter } from '../render/filters/curveFilter';
import { FLAT_CURVE, curveDrop, curveFor, curveReach, isFlat, type Curve, type CurvedGround, type CurveShape } from '../math/curve';
import type { Rect } from '../math/depth';

/**
 * The curved world on one stage (OPTIONS > WORLD; the math is core/math/curve.ts). World.render
 * drives it at every frame:
 * - `begin`: the dome for this view, centred on the middle of the screen and raised by the
 *   followed character's own drop, so he stays exactly where the flat stage puts him; returns how
 *   far above the view the ground must be drawn (it is pulled down into view);
 * - the entities (upright, crisp) are moved down by `dropAt` their feet, the effects by `dropAt`
 *   their point (popups, particles, labels: `CurvedGround`);
 * - `bend`: the ground layer (tiles and decals) gets the `CurveFilter`.
 * While the world is flat nothing is set, drawn or moved: the stage renders as it always did.
 * Only the drawing changes; the game (positions, collisions, culling of logic) stays flat.
 */
export class WorldCurve implements CurvedGround {
  private curve: Curve = FLAT_CURVE;
  /** The dome's centre (the middle of the view), world px. */
  private cx = 0;
  private cy = 0;
  /** The followed character's own drop, taken off everything. */
  private lift = 0;
  private filter: CurveFilter | null = null;
  /** The ground layer's filter area (its local px = world px), reused every frame. */
  private readonly area = new Rectangle();

  /** `shape`: the dome to draw (read every frame: OPTIONS can change it), null when flat. */
  constructor(private readonly shape: () => CurveShape | null) {}

  /** Curved at the last frame. */
  get on(): boolean {
    return !isFlat(this.curve);
  }

  /** Curved from now on (the option; before any frame). */
  get wanted(): boolean {
    return this.shape() !== null;
  }

  /**
   * The dome for `view` (world px), holding the ground point `anchor` (world px: the followed
   * character's feet) still. Returns how far above the view the ground must be drawn (0 flat).
   */
  begin(view: Rect, anchor: { readonly x: number; readonly y: number }): number {
    const shape = this.shape();
    this.curve = shape ? curveFor(shape, WORLD_CURVE.TILT, WORLD_CURVE.HORIZON_LIMIT, view.w, view.h) : FLAT_CURVE;
    this.cx = view.x + view.w / 2;
    this.cy = view.y + view.h / 2;
    this.lift = 0;
    if (isFlat(this.curve)) return 0;
    this.lift = curveDrop(this.curve, anchor.x - this.cx, anchor.y - this.cy);
    return curveReach(this.curve, view.w, view.h, this.lift);
  }

  dropAt(x: number, y: number): number {
    if (isFlat(this.curve)) return 0;
    return curveDrop(this.curve, x - this.cx, y - this.cy) - this.lift;
  }

  /**
   * Bends `ground` (its local px are world px) for `view`, pulling the ground from `reach` px
   * above it; `centre` is the view's middle on screen (logical px). Flat: takes the filter off.
   */
  bend(ground: Container, view: Rect, reach: number, centre: { readonly x: number; readonly y: number }): void {
    if (isFlat(this.curve)) {
      if (this.filter && ground.filters?.length) ground.filters = [];
      return;
    }
    const f = (this.filter ??= new CurveFilter());
    f.set(centre.x, centre.y, this.curve.kx, this.curve.ky, this.lift);
    this.area.x = view.x;
    this.area.y = view.y - reach;
    this.area.width = view.w;
    this.area.height = view.h + reach;
    ground.filterArea = this.area;
    if (ground.filters?.[0] !== f) ground.filters = [f];
  }

  destroy(): void {
    this.filter?.destroy();
    this.filter = null;
  }
}
