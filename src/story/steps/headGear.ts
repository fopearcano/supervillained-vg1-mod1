/** Script vocabulary: the bucket (1.1) and the great helm (2.1) on Zampanò's head. */
import type { Point } from '../../entities/actor';
import { HeadGear } from '../../entities/headGear';
import type { VisorStyle } from '../../systems/story/visorSlit';
import type { StoryScene } from '../engine/storyScene';

const gear = new WeakMap<StoryScene, HeadGear>();

/** The gear he wears now on this stage (null when none, or it came off). */
function current(ctx: StoryScene): HeadGear | null {
  const g = gear.get(ctx);
  return g && g.alive && ctx.world?.entities.includes(g) ? g : null;
}

/** Puts the bucket or the great helm on his head; the visor overlay takes its look. */
export function putOnHeadGear(ctx: StoryScene, kind: VisorStyle): void {
  if (!ctx.world) return;
  const old = current(ctx);
  if (old) ctx.world.removeEntity(old);
  const g = new HeadGear(ctx, kind);
  ctx.world.addEntity(g);
  gear.set(ctx, g);
  ctx.visorStyle = kind;
}

/**
 * Takes it off: 'knock' sends it tumbling away from `from` (a slap) to lie on the ground until
 * the stage changes; 'lift' raises it off his head and fades it.
 */
export function takeOffHeadGear(ctx: StoryScene, how: 'knock' | 'lift', from: Point | null = null): void {
  const g = current(ctx);
  gear.delete(ctx);
  if (!g?.worn) return;
  if (how === 'knock') g.knock(from);
  else g.liftOff();
}
