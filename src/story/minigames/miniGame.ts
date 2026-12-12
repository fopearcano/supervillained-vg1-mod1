import { Container } from 'pixi.js';
import { STORY } from '../../config';
import { Rng } from '../../core/util/rng';
import type { Effects } from '../../systems/campaign/model';
import { ResultBanner } from '../../ui/minigames/resultBanner';
import type { Autopilot } from '../pilot/autopilot';
import type { Step, StepStatus } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';

export type MiniResult = 'running' | 'won' | 'lost';

/**
 * A self-contained skill game drawn in screen space over (or instead of) the stage: the beat
 * games (4.1, 4.3), the boat (4.2), the ladders (5.2), the letter (5.4), the rumour (6.2), the tug
 * (7.1, 7.7) and the flying bridge (7.7). Played by `mini()` (MiniGameStep, below), which lays it
 * out, turns the walk's controls off, words its objective for the input in use, seeds its random
 * numbers, holds its end on the board and puts the stage back.
 */
export abstract class MiniGame {
  readonly root = new Container();
  protected w = 216;
  protected h = 400;
  time = 0;
  /** The HUD objective, as a touch player reads it. */
  objective = '';
  /** The same for a keyboard player; '' when the objective names no input (the same for both). */
  keyObjective = '';
  /** The line its end shows on the board for each result it can reach ('': the board is held without one). */
  readonly ending: { won: string; lost: string } = { won: '', lost: '' };
  /**
   * Where its end's banner stands, a banner `bannerH` tall: the plate's top (px), or null for across
   * the board's middle (the default). A game whose board is what its end shows puts it beside that
   * (the rumour: under the paper with the whole offer). Asked again when the screen turns.
   */
  bannerTop(_bannerH: number): number | null {
    return null;
  }
  /** Seconds its end is held on the board (0: the scene goes on at once, as after the letter's answer). */
  outro: number = STORY.MINI.OUTRO;
  /** Hide the iso stage behind the game. */
  hidesStage = false;
  /** The level's music held down while it runs (the beat games: the beat is their own click, not the track). */
  hushMusic = false;
  /**
   * The player plays by touch (Input.usingTouch, set by MiniGameStep before every step): the hints
   * say where to tap; otherwise they name the keys.
   */
  touch = false;
  /**
   * The game's own random numbers, seeded by MiniGameStep from one draw of Math.random when it
   * starts: what a game draws does not move the rest of the scene. Read from start() on, never in
   * a constructor (the factory runs before the seed).
   */
  protected rng: () => number = Math.random;

  /** Seeds the game's random numbers (MiniGameStep; the tests). */
  seed(seed: number): void {
    const r = new Rng(seed);
    this.rng = () => r.next();
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.onLayout();
  }

  protected onLayout(): void {}

  /** Lays the game out again if the screen changed size since (the phone turned: OPTIONS > LANDSCAPE). */
  fit(w: number, h: number): void {
    if (w !== this.w || h !== this.h) this.layout(w, h);
  }

  /**
   * Draws the game as it stands: at the end of every update, when it starts (so its first frame is
   * not empty) and after the screen turned while it was paused (StoryScene.resize).
   */
  redraw(): void {}

  abstract start(ctx: StoryScene): void;
  abstract update(dt: number, ctx: StoryScene): MiniResult;
  /** Autopilot strategy: press the inputs a decent player would (see story/pilot/autopilot.ts). */
  pilot?(dt: number, ctx: StoryScene, p: Autopilot): void;
  /** The game is over or torn down (the pause's RESTART, SKIP, QUIT): undo what it changed off its board. */
  end?(ctx: StoryScene): void;

  destroy(): void {
    this.root.destroy({ children: true });
  }
}

/** The objective a game shows for the input in use. */
export function objectiveFor(g: Pick<MiniGame, 'objective' | 'keyObjective'>, touch: boolean): string {
  return touch || !g.keyObjective ? g.objective : g.keyObjective;
}

/** What `mini()` does with the result: the meters each result moves (shown as notices, saved with the scene). */
export interface MiniOptions {
  won?: Effects;
  lost?: Effects;
}

class MiniGameStep implements Step {
  readonly play = 'mini';
  /** The game running (scripts/story-smoke.mjs reads it as `current.game`). */
  private game: MiniGame | null = null;
  private banner: ResultBanner | null = null;
  /** Seconds left of the end held on the board, or -1 while the game runs. */
  private outroT = -1;
  /** The input the objective was last worded for (null: not shown yet). */
  private wordedFor: boolean | null = null;

  constructor(
    private readonly factory: () => MiniGame,
    private readonly opts: MiniOptions,
  ) {}

  start(ctx: StoryScene): void {
    const g = this.factory();
    this.game = g;
    this.outroT = -1;
    this.wordedFor = null;
    g.seed(Math.floor(Math.random() * 0x100000000));
    g.touch = ctx.game.input.usingTouch;
    g.layout(ctx.w, ctx.h);
    ctx.gameLayer.addChild(g.root);
    ctx.stageLayer.visible = !g.hidesStage;
    ctx.setControls(false);
    this.word(ctx, g);
    g.start(ctx);
    g.redraw();
  }

  /** The objective, worded again when the input in use changes (a keyboard player touches the screen). */
  private word(ctx: StoryScene, g: MiniGame): void {
    const touch = ctx.game.input.usingTouch;
    if (touch === this.wordedFor) return;
    this.wordedFor = touch;
    const text = objectiveFor(g, touch);
    if (text) ctx.hud.setObjective(text);
  }

  update(dt: number, ctx: StoryScene): StepStatus {
    const g = this.game!;
    if (this.outroT >= 0) {
      // The end held on the board: nothing plays; what is pressed meanwhile is dropped with the step.
      this.outroT -= dt;
      return this.outroT > 0 ? 'running' : 'done';
    }
    g.fit(ctx.w, ctx.h);
    g.touch = ctx.game.input.usingTouch;
    this.word(ctx, g);
    if (g.hushMusic) ctx.hushMusic(STORY.MINI.HUSH_HOLD);
    g.time += dt;
    const r = g.update(dt, ctx);
    if (r === 'running') return 'running';
    ctx.metrics.minis.push(`${g.constructor.name}:${r}`);
    const fx = r === 'won' ? this.opts.won : this.opts.lost;
    if (fx) ctx.apply(fx);
    if (g.outro <= 0) return 'done';
    this.outroT = g.outro;
    ctx.game.audio.play(r === 'won' ? 'star' : 'empty');
    const line = g.ending[r];
    if (line) {
      this.banner = new ResultBanner();
      this.banner.show(line, r === 'won', ctx.w, ctx.h, (bh) => g.bannerTop(bh));
      ctx.gameLayer.addChild(this.banner);
    }
    return 'running';
  }

  /** The screen turned (OPTIONS > LANDSCAPE), maybe under the pause: the board laid out and drawn again. */
  resize(w: number, h: number): void {
    const g = this.game;
    if (!g) return;
    g.fit(w, h);
    g.redraw();
    this.banner?.layout(w, h);
  }

  pilot(dt: number, ctx: StoryScene, p: Autopilot): void {
    if (this.outroT >= 0) return;
    this.game?.pilot?.(dt, ctx, p);
  }

  stop(ctx: StoryScene): void {
    ctx.stageLayer.visible = true;
    this.game?.end?.(ctx);
    this.banner?.destroy({ children: true });
    this.banner = null;
    this.game?.destroy();
    this.game = null;
  }
}

/** A mini-game as a step of a scene's script: `mini(() => new BoatGame(...), { won: { sentiment: 4 } })`. */
export function mini(factory: () => MiniGame, opts: MiniOptions = {}): Step {
  return new MiniGameStep(factory, opts);
}
