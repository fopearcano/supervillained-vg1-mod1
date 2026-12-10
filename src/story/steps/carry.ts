/** Script vocabulary: what Zampanò carries, shown over his head (entities/carriedLabel.ts). */
import { CarriedLabel } from '../../entities/carriedLabel';
import type { Step } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';
import { call } from './control';

const carried = new WeakMap<StoryScene, { label: CarriedLabel; text: string; mouth: boolean }>();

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

/**
 * He carries it in his mouth (7.9's sacks): he cannot eat a treat on the way (story/walk/forage.ts).
 * A thing carried otherwise (a bowl, a word for the camp, the ball) leaves room for a treat.
 */
export function mouthFull(ctx: StoryScene): boolean {
  const c = carried.get(ctx);
  return !!c && c.mouth && !!ctx.world?.entities.includes(c.label);
}

/**
 * Shows `text` over his head now (null: nothing), as the steps `carry` and `dropCarried` do.
 * `mouth`: it fills his mouth (`mouthFull`).
 */
export function setCarried(ctx: StoryScene, text: string | null, mouth = false): void {
  drop(ctx);
  if (text === null || !ctx.world) return;
  const label = new CarriedLabel(ctx, `[${text}]`);
  ctx.world.addEntity(label);
  carried.set(ctx, { label, text, mouth });
}

/** He picks it up: the label shows above him until `dropCarried()` (or the stage changes). */
export function carry(text: string): Step {
  return call((ctx) => setCarried(ctx, text));
}

export function dropCarried(): Step {
  return call((ctx) => drop(ctx));
}
