/** Script vocabulary: what Zampanò carries, shown over his head (entities/carriedLabel.ts). */
import { CarriedLabel } from '../../entities/carriedLabel';
import type { Step } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';
import { call } from './control';

const carried = new WeakMap<StoryScene, { label: CarriedLabel; text: string }>();

function drop(ctx: StoryScene): void {
  const c = carried.get(ctx);
  carried.delete(ctx);
  if (c && ctx.world?.entities.includes(c.label)) ctx.world.removeEntity(c.label);
}

/** What he carries now (the label's text, without the brackets), or null. */
export function carrying(ctx: StoryScene): string | null {
  const c = carried.get(ctx);
  return c && ctx.world?.entities.includes(c.label) ? c.text : null;
}

/** Shows `text` over his head now (null: nothing), as the steps `carry` and `dropCarried` do. */
export function setCarried(ctx: StoryScene, text: string | null): void {
  drop(ctx);
  if (text === null || !ctx.world) return;
  const label = new CarriedLabel(ctx, `[${text}]`);
  ctx.world.addEntity(label);
  carried.set(ctx, { label, text });
}

/** He picks it up: the label shows above him until `dropCarried()` (or the stage changes). */
export function carry(text: string): Step {
  return call((ctx) => setCarried(ctx, text));
}

export function dropCarried(): Step {
  return call((ctx) => drop(ctx));
}
