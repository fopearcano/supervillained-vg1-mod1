/** Script vocabulary: lines, the Professor's asides and choices. */
import { STORY } from '../../config';
import type { CampaignState, Effects } from '../../systems/campaign/model';
import { canSpend, spend } from '../../systems/campaign/rules';
import { playDialogueGesture } from '../../systems/story/dialogueGestures';
import { speakerOf } from '../../ui/story/speakers';
import { C } from '../../ui/widgets/retro';
import type { Step, StepStatus } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';
import type { Autopilot } from '../pilot/autopilot';

/** Waits for a tap or a continue key (Input.consumeContinue), after a short guard so a held key doesn't skip. */
export function tapped(ctx: StoryScene, guard: number, t: number): boolean {
  const input = ctx.game.input;
  const taps = input.consumeTaps().length > 0;
  const key = input.consumeContinue();
  return t > guard && (taps || key);
}

class SayStep implements Step {
  private t = 0;
  constructor(
    private readonly speaker: string,
    private readonly text: string,
    private readonly opts: { remembered?: boolean; fx?: Effects } = {},
  ) {}
  start(ctx: StoryScene): void {
    this.t = 0;
    ctx.dialogue.show(this.speaker, this.text);
    playDialogueGesture(speakerOf(this.speaker).portrait, ctx.actors.values());
    if (this.opts.remembered) ctx.apply({ remembered: this.text });
    if (this.opts.fx) ctx.apply(this.opts.fx);
  }
  update(dt: number, ctx: StoryScene): StepStatus {
    this.t += dt;
    if (!tapped(ctx, 0.15, this.t)) return 'running';
    if (ctx.dialogue.typing) {
      ctx.dialogue.finish();
      return 'running';
    }
    return 'done';
  }
  stop(ctx: StoryScene): void {
    ctx.dialogue.hide();
  }
  pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    p.every(ctx, 'say', STORY.PILOT.CONFIRM_EVERY, 'confirm');
  }
}

/** A dialogue line. `remembered`: the one line per scene that makes no sense (goes in the book). */
export function say(speaker: string, text: string, opts: { remembered?: boolean; fx?: Effects } = {}): Step {
  return new SayStep(speaker, text, opts);
}

/** The Professor, "a voice in the sky that comments in lecture asides". */
export function prof(text: string): Step {
  return new SayStep('professor', text);
}

export interface Option {
  label: string;
  /** Shown greyed with the reason; picking it only plays `reply` (if any). */
  locked?: string;
  effects?: Effects;
  /** Lines (and anything else) played after picking. */
  then?: Step[];
  /** 8.4: when picked, Zampanò says this other thing instead. */
  saysInstead?: string;
  /** Commozione this action spends. Without enough, the option is locked: an unmoved Zampanò cannot act. */
  cost?: number;
}

/** Label and lock state of an option given the current Commozione. */
export function optionView(o: Option, state: CampaignState): { label: string; locked?: string } {
  if (o.locked) return { label: o.label, locked: o.locked };
  if (!o.cost) return { label: o.label };
  return canSpend(state, 'commozione', o.cost)
    ? { label: `${o.label}  (-${o.cost} COMMOZIONE)` }
    : { label: o.label, locked: `TOO UNMOVED: NEEDS ${o.cost} COMMOZIONE` };
}

class AskStep implements Step {
  private phase: 'typing' | 'choosing' = 'typing';
  private t = 0;
  /** When the choices appeared (step time). */
  private shownAt = 0;
  private views: Array<{ label: string; locked?: string }> = [];
  /** Autopilot's pick, applied on the next update. */
  private forced = -1;
  constructor(
    private readonly speaker: string,
    private readonly prompt: string,
    private readonly options: Option[],
  ) {}
  start(ctx: StoryScene): void {
    this.t = 0;
    this.phase = 'typing';
    ctx.dialogue.show(this.speaker, this.prompt);
    playDialogueGesture(speakerOf(this.speaker).portrait, ctx.actors.values());
  }
  resume(ctx: StoryScene): void {
    this.start(ctx);
  }
  update(dt: number, ctx: StoryScene): StepStatus {
    this.t += dt;
    if (this.phase === 'typing') {
      // Every press now belongs to the prompt (it finishes the typing): read even once the line is
      // shown, so none is left over to pick a choice the player has not seen yet.
      if (tapped(ctx, 0.15, this.t) && ctx.dialogue.typing) ctx.dialogue.finish();
      if (!ctx.dialogue.typing && this.t > 0.3) {
        this.phase = 'choosing';
        this.shownAt = this.t;
        this.views = this.options.map((o) => optionView(o, ctx.state));
        // Never a dead end: if every option is out of reach, the costly ones open up.
        if (this.views.every((v) => v.locked)) this.views = this.options.map((o) => ({ label: o.label, locked: o.locked }));
        ctx.dialogue.setChoices(this.views);
      }
      return 'running';
    }
    if (this.t - this.shownAt < STORY.CHOICE_GUARD) {
      // The options have only just appeared: a press now was meant for the line before.
      tapped(ctx, 0, this.t);
      return 'running';
    }
    let pick = ctx.dialogue.updateChoices(ctx.game.input);
    if (this.forced >= 0) {
      pick = this.forced;
      this.forced = -1;
    }
    if (pick < 0) return 'running';
    const o = this.options[pick]!;
    ctx.game.audio.play('click');
    const lock = this.views[pick]?.locked;
    if (lock) {
      ctx.notice(lock, C.red);
      return 'running';
    }
    if (o.cost && spend(ctx.state, 'commozione', o.cost)) ctx.notice(`-${o.cost} COMMOZIONE`, C.red);
    ctx.metrics.choices.push(o.label);
    if (o.effects) ctx.apply(o.effects);
    const follow: Step[] = [];
    follow.push(say('zampano', o.saysInstead ?? o.label));
    if (o.then) follow.push(...o.then);
    ctx.insert(follow);
    return 'done';
  }
  stop(ctx: StoryScene): void {
    ctx.dialogue.hide();
  }
  pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (this.phase === 'typing') {
      p.every(ctx, 'say', STORY.PILOT.CONFIRM_EVERY, 'confirm');
      return;
    }
    if (this.forced >= 0 || !p.tick('ask', 0.4)) return;
    const open = this.views.map((v, k) => (v.locked ? -1 : k)).filter((k) => k >= 0);
    if (open.length) this.forced = open[p.pickFor(this.prompt, open.length)]!;
  }
}

/** A choice: the speaker's prompt, then the options (Zampanò says the picked one). */
export function ask(speaker: string, prompt: string, options: Option[]): Step {
  return new AskStep(speaker, prompt, options);
}
