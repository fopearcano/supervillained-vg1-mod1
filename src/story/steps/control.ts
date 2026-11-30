/** Script vocabulary: plain calls, effects on the campaign, waits, branches and objectives. */
import type { CampaignState, Effects } from '../../systems/campaign/model';
import type { Step } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';

/** Runs a function once and moves on. */
export function call(fn: (ctx: StoryScene) => void): Step {
  return {
    start(ctx) {
      fn(ctx);
    },
    update: () => 'done',
  };
}

/** Applies campaign effects (meters, book, flags, unlocks). */
export function fx(effects: Effects): Step {
  return call((ctx) => ctx.apply(effects));
}

export function wait(seconds: number): Step {
  let t = 0;
  return {
    start() {
      t = 0;
    },
    update(dt) {
      t += dt;
      return t >= seconds ? 'done' : 'running';
    },
  };
}

/** Runs one of two step lists depending on the campaign state (decided when reached). */
export function branch(cond: (s: CampaignState) => boolean, yes: Step[], no: Step[] = []): Step {
  return call((ctx) => ctx.insert(cond(ctx.state) ? yes : no));
}

/** Objective text in the HUD. */
export function objective(text: string): Step {
  return call((ctx) => ctx.hud.setObjective(text));
}
