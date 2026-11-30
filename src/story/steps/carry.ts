/** Script vocabulary: what Zampanò carries, shown over his head (entities/carriedLabel.ts). */
import { CarriedLabel } from '../../entities/carriedLabel';
import type { Step } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';
import { call } from './control';

const carried = new WeakMap<StoryScene, CarriedLabel>();

function drop(ctx: StoryScene): void {
  const c = carried.get(ctx);
  carried.delete(ctx);
  if (c && ctx.world?.entities.includes(c)) ctx.world.removeEntity(c);
}

/** He picks it up: the label shows above him until `dropCarried()` (or the stage changes). */
export function carry(text: string): Step {
  return call((ctx) => {
    drop(ctx);
    if (!ctx.world) return;
    const c = new CarriedLabel(ctx, `[${text}]`);
    ctx.world.addEntity(c);
    carried.set(ctx, c);
  });
}

export function dropCarried(): Step {
  return call((ctx) => drop(ctx));
}
