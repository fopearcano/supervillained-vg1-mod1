import type { StoryHooks } from './context';
import { ResumeStep, type Step } from './step';
import type { StoryScene } from './storyScene';

/**
 * The sub-level's step queue: runs the script's steps one after another over the scene, and
 * suspends the running one under the steps that cut in (StoryScene delegates to it).
 */
export class StoryRunner {
  queue: Step[] = [];
  current: Step | null = null;
  finished = false;

  constructor(
    private readonly scene: StoryScene,
    private readonly hooks: StoryHooks,
  ) {}

  next(): void {
    this.current?.stop?.(this.scene);
    this.current = null;
    this.scene.game.input.clearPending();
    this.scene.world?.player.setIntent(0, 0);
    const step = this.queue.shift();
    if (!step) {
      if (!this.finished) {
        this.finished = true;
        this.hooks.onFinished(this.scene);
      }
      return;
    }
    this.current = step;
    step.start(this.scene);
  }

  /** Runs `steps` now, then resumes the current step. */
  interrupt(steps: Step[]): void {
    const cur = this.current;
    this.current = null;
    this.scene.setControls(false);
    this.queue.unshift(...steps, ...(cur ? [new ResumeStep(cur)] : []));
    this.next();
  }

  /** Inserts steps to run right after the current one. */
  insert(steps: Step[]): void {
    this.queue.unshift(...steps);
  }

  /** The scene is torn down: stops the running step (the queued ones are left as they are). */
  stop(): void {
    this.current?.stop?.(this.scene);
    this.current = null;
  }

  /** Automation (story smoke test): ends the current step at once and starts the next. */
  debugSkip(): void {
    if (this.current && !this.finished) this.next();
  }
}
