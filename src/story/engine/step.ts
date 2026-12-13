import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from './storyScene';

export type StepStatus = 'running' | 'done';

/**
 * One beat of a sub-level script: a dialogue line, a choice, a card, a walk objective, a
 * mini-game... Steps run one after another inside a StoryScene.
 */
export interface Step {
  start(ctx: StoryScene): void;
  update(dt: number, ctx: StoryScene): StepStatus;
  /** Called when the step ends (or the scene is torn down while it runs). */
  stop?(ctx: StoryScene): void;
  /**
   * The scene is committed as it stands (SKIP SCENE: StoryScene.settle), before it is torn down:
   * what the step holds back for later is applied now (a mini-game's result, held through its end
   * on the board).
   */
  settle?(ctx: StoryScene): void;
  /** Called when the step resumes after an interruption (see StoryScene.interrupt). */
  resume?(ctx: StoryScene): void;
  /**
   * The screen changed size while the step runs (the phone turned: OPTIONS > LANDSCAPE), maybe
   * under the pause, where the step is not updated: a mini-game lays its board out again.
   */
  resize?(w: number, h: number, ctx: StoryScene): void;
  /** Automated playtests: play this step through the inputs (see story/pilot/autopilot.ts). */
  pilot?(dt: number, ctx: StoryScene, p: Autopilot): void;
  /**
   * Gameplay: a walk or a mini-game. Its seconds count as the scene's action time (the playtest
   * report's walk and mini-game columns); lines, cards and waits leave it unset.
   */
  readonly play?: 'walk' | 'mini';
}

/**
 * Wraps a suspended step so it continues after the interrupting steps. A step interrupted again
 * while it resumes is wrapped once, not twice: a wrapper around a wrapper would not pass `resume`
 * on, and the walk's controls (joystick, buttons) would stay off after the second card or line of
 * the same walk (2.3: the second pickup).
 */
export class ResumeStep implements Step {
  /** The suspended step itself (never another ResumeStep). */
  readonly inner: Step;
  constructor(inner: Step) {
    this.inner = inner instanceof ResumeStep ? inner.inner : inner;
  }
  start(ctx: StoryScene): void {
    this.inner.resume?.(ctx);
  }
  resume(ctx: StoryScene): void {
    this.inner.resume?.(ctx);
  }
  update(dt: number, ctx: StoryScene): StepStatus {
    return this.inner.update(dt, ctx);
  }
  stop(ctx: StoryScene): void {
    this.inner.stop?.(ctx);
  }
  settle(ctx: StoryScene): void {
    this.inner.settle?.(ctx);
  }
  resize(w: number, h: number, ctx: StoryScene): void {
    this.inner.resize?.(w, h, ctx);
  }
  pilot(dt: number, ctx: StoryScene, p: Autopilot): void {
    this.inner.pilot?.(dt, ctx, p);
  }
  get play(): 'walk' | 'mini' | undefined {
    return this.inner.play;
  }
}
