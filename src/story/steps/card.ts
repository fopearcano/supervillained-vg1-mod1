/** Script vocabulary: cards (big centred texts). */
import { STORY } from '../../config';
import { C } from '../../ui/widgets/retro';
import type { Step, StepStatus } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';
import type { Autopilot } from '../pilot/autopilot';
import { tapped } from './dialogue';

class CardStep implements Step {
  private t = 0;
  constructor(
    private readonly big: string,
    private readonly small: string,
    private readonly opts: CardOptions,
  ) {}
  start(ctx: StoryScene): void {
    this.t = 0;
    ctx.cards.show(this.big, this.small, this.opts.color ?? C.yellow, this.opts.dim ?? 0.55, this.opts.above);
    ctx.cards.showTap = this.opts.seconds === undefined;
    if (this.opts.flash) ctx.flash();
    if (this.opts.sound) ctx.game.audio.play(this.opts.sound as 'glitch');
  }
  update(dt: number, ctx: StoryScene): StepStatus {
    this.t += dt;
    if (this.opts.seconds !== undefined) return this.t >= this.opts.seconds || tapped(ctx, 0.4, this.t) ? 'done' : 'running';
    return tapped(ctx, 0.4, this.t) ? 'done' : 'running';
  }
  stop(ctx: StoryScene): void {
    ctx.cards.hide();
  }
  pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (this.t > 0.45) p.every(ctx, 'card', STORY.PILOT.CONFIRM_EVERY, 'confirm');
  }
}

export interface CardOptions {
  color?: string;
  seconds?: number;
  dim?: number;
  sound?: string;
  flash?: boolean;
  /** Small line shown above the big text. */
  above?: string;
}

/** Big centered text. Without `seconds` it waits for a tap. */
export function card(big: string, small = '', opts: CardOptions = {}): Step {
  return new CardStep(big, small, opts);
}
