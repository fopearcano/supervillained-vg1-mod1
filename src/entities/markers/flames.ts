import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import { gridToScreen } from '../../core/math/projection';
import type { CurvedGround, Standing } from '../../core/math/curve';

/**
 * The fire of a walk (story/walk/walkStep.ts `fire`): one flame per burning tile, in the walk's ground
 * decorations after the cones and the rings. It owns the burning tiles (map index to flame);
 * the walk's fire spread and its autopilot ask `has(tile)` and `keys()`. The flames are upright:
 * on the curved world they stand (`Standing`) instead of bending with the ground.
 */
export class Flames extends Container implements Standing {
  private readonly fire = new Map<number, Sprite>();
  /** Each flame's feet on the flat stage (its y there). */
  private readonly feet = new Map<Sprite, number>();
  private ground: CurvedGround | null = null;

  /** Is this tile (map index) burning? */
  has(tile: number): boolean {
    return this.fire.has(tile);
  }

  /** The burning tiles (map indices), in the order they caught fire. */
  keys(): IterableIterator<number> {
    return this.fire.keys();
  }

  /** A flame on tile (i, j), map index `k` (the walk checks first that it can burn). */
  light(k: number, i: number, j: number): void {
    const s = new Sprite(textures.get(spriteName('flame', 0)));
    const p = gridToScreen(i + 0.5, j + 0.5);
    s.position.set(p.x, p.y + 4);
    this.addChild(s);
    this.fire.set(k, s);
    this.feet.set(s, s.y);
    if (this.ground) this.stand(this.ground);
  }

  /** Each flame moved down by the drop at its feet (null: back on the flat stage). */
  stand(ground: CurvedGround | null): void {
    this.ground = ground;
    for (const [s, y] of this.feet) s.y = ground ? y + Math.round(ground.dropAt(s.x, y)) : y;
  }

  /**
   * The frame (0-2) from the time and the flame's screen x, which is negative left of the map's
   * centre line: the remainder is taken positive (a negative one asked for 'flame_-1').
   */
  animate(time: number): void {
    for (const s of this.fire.values()) s.texture = textures.get(spriteName('flame', Math.floor((((time * 8 + s.x) % 3) + 3) % 3)));
  }
}
