import { Container } from 'pixi.js';
import { STORY } from '../../config';
import { Rng } from '../../core/util/rng';
import type { Effects } from '../../systems/campaign/model';
import { miniGrade, miniReward, retryPick, type MiniTally } from '../../systems/story/miniGrade';
import { bannerRect, ResultBanner, type BannerTone } from '../../ui/minigames/resultBanner';
import type { Rect } from '../../ui/minigames/sideways';
import type { Autopilot } from '../pilot/autopilot';
import type { Step, StepStatus } from '../engine/step';
import type { StoryScene } from '../engine/storyScene';
import { RetryChoice } from './retryChoice';

export type MiniResult = 'running' | 'won' | 'lost';

/**
 * A self-contained skill game drawn in screen space over (or instead of) the stage: the beat
 * games (4.1, 4.3), the boat (4.2), the ladders (5.2), the letter (5.4), the rumour (6.2), the tug
 * (7.1, 7.7) and the flying bridge (7.7). Played by `mini()` (MiniGameStep, below), which lays it
 * out, turns the walk's controls off, words its objective for the input in use, seeds its random
 * numbers, holds its end on the board (a lost beat game: TRY AGAIN or GO ON), pays what the result
 * earned and puts the stage back.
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
  /**
   * The line its end shows on the board for each result it can reach ('': the board is held
   * without one). `rough`: a rough win (see tally) in the game's own words, alone on the yellow
   * plate; unset, the plate shows the won line with what went wrong and A SMALLER REWARD under it.
   */
  readonly ending: { won: string; lost: string; rough?: string } = { won: '', lost: '' };
  /**
   * Where its end's banner stands, a banner `bannerH` tall: the plate's top (px), or null for across
   * the board's middle (the default). A game whose board is what its end shows puts it beside that
   * (the rumour: over its heading, above the paper with the whole offer). Asked again when the
   * screen turns.
   */
  bannerTop(_bannerH: number): number | null {
    return null;
  }
  /** Seconds its end is held on the board (0: the scene goes on at once, as after the letter's answer). */
  outro: number = STORY.MINI.OUTRO;
  /**
   * Lost, it offers TRY AGAIN (a fresh game from its factory, as many times as the player likes)
   * or GO ON (the lost result) under its end's banner: the beat games. Otherwise a loss is final
   * (the tugs, lost by design).
   */
  retry = false;
  /** Hide the iso stage behind the game. */
  hidesStage = false;
  /**
   * Keep the stage's player off its drawing while the game runs (Entity.offStage): the board has
   * its own Zampanò (the beat games). Put back when the step stops, however it stops.
   */
  hidesPlayer = false;
  /**
   * Upright, the bottom of the story's notices over the board (px; 0: none, and always sideways):
   * StoryScene.noticesBottom, set by MiniGameStep before every step and during the end's hold (the
   * beat games' title steps aside under them).
   */
  noticesBottom = 0;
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

  /**
   * How a won game went, for a game that cannot be lost (the boat; the ladders, the rumour and the
   * bridge count theirs too): its mistakes against its clean count (STORY.<GAME>.CLEAN), and a line
   * of at most 18 letters saying what went wrong. More mistakes than the clean count is a rough win:
   * mini()'s `rough`, a smaller reward. null (the default) measures nothing: every win is clean.
   * Asked once, when it is won.
   */
  tally(): MiniTally | null {
    return null;
  }

  abstract start(ctx: StoryScene): void;
  abstract update(dt: number, ctx: StoryScene): MiniResult;
  /** Autopilot strategy: press the inputs a decent player would (see story/pilot/autopilot.ts). */
  pilot?(dt: number, ctx: StoryScene, p: Autopilot): void;
  /** The game is over or torn down (TRY AGAIN, the pause's RESTART, SKIP, QUIT): undo what it changed off its board. */
  end?(ctx: StoryScene): void;

  destroy(): void {
    this.root.destroy({ children: true });
  }
}

/** The objective a game shows for the input in use. */
export function objectiveFor(g: Pick<MiniGame, 'objective' | 'keyObjective'>, touch: boolean): string {
  return touch || !g.keyObjective ? g.objective : g.keyObjective;
}

/** Under a rough win's line on its banner, after what went wrong. */
export const ROUGH_NOTE = 'A SMALLER REWARD';

/**
 * What `mini()` does with the result: the meters each result moves (shown as notices, saved with
 * the scene). They are applied as the end's hold on the board is over (MINI.OUTRO; at once for a
 * game with none), so their notices never print over the board, or sooner if the step is stopped
 * (SKIP SCENE; RESTART and QUIT, whose attempt is dropped).
 */
export interface MiniOptions {
  /** A win (a clean one, for a game that keeps a tally). */
  won?: Effects;
  /**
   * A win whose tally passes the game's clean count: less than `won`, never nothing (the chapters
   * give half, rounded up); `won` when unset.
   */
  rough?: Effects;
  /** A loss; for a game with `retry`, applied only when GO ON is picked. */
  lost?: Effects;
}

type Phase = 'play' | 'outro' | 'choice';

class MiniGameStep implements Step {
  readonly play = 'mini';
  /** The game running (scripts/story-smoke.mjs reads it as `current.game`): a new one after TRY AGAIN. */
  private game: MiniGame | null = null;
  private banner: ResultBanner | null = null;
  /** A lost game's TRY AGAIN / GO ON (scripts read it as `current.choice`), or null. */
  private choice: RetryChoice | null = null;
  /** The game playing; its end held on the board; or a lost game waiting on TRY AGAIN / GO ON. */
  private phase: Phase = 'play';
  /** Games started: the first and each TRY AGAIN (the autopilot tries again once). */
  private tries = 0;
  /** Seconds left of the end held on the board (phase 'outro'). */
  private outroT = 0;
  /** What the result earned, held back until the end's hold is over (a lost game waiting: what GO ON applies). */
  private pending: Effects | null = null;
  /** The input the objective was last worded for (null: not shown yet). */
  private wordedFor: boolean | null = null;
  /** The stage's player kept off its drawing for a game with `hidesPlayer`, until the step stops. */
  private hidden: { offStage: boolean } | null = null;

  constructor(
    private readonly factory: () => MiniGame,
    /** What each result earns (tests/campaign.test.ts reads it: miniOptionsOf). */
    readonly options: MiniOptions,
  ) {}

  start(ctx: StoryScene): void {
    this.tries = 0;
    this.pending = null;
    this.begin(ctx);
  }

  /** A game from the factory, started (the step's start and each TRY AGAIN): one draw of Math.random seeds it. */
  private begin(ctx: StoryScene): void {
    const g = this.factory();
    this.game = g;
    this.phase = 'play';
    this.outroT = 0;
    this.wordedFor = null;
    this.tries++;
    g.seed(Math.floor(Math.random() * 0x100000000));
    g.touch = ctx.game.input.usingTouch;
    g.layout(ctx.w, ctx.h);
    ctx.gameLayer.addChild(g.root);
    ctx.stageLayer.visible = !g.hidesStage;
    ctx.setControls(false);
    this.word(ctx, g);
    g.noticesBottom = ctx.noticesBottom ?? 0;
    // (The same on TRY AGAIN: a fresh game from the same factory hides him again.)
    const p = ctx.world?.player;
    if (g.hidesPlayer && p) {
      p.offStage = true;
      this.hidden = p;
    }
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
    if (this.phase === 'outro') {
      // The end held on the board: nothing plays; what is pressed meanwhile is dropped with the step.
      // The board drawn again only when the notices over it change (the beat games' title).
      const nb = ctx.noticesBottom ?? 0;
      if (nb !== g.noticesBottom) {
        g.noticesBottom = nb;
        g.redraw();
      }
      this.outroT -= dt;
      if (this.outroT > 0) return 'running';
      this.settle(ctx);
      return 'done';
    }
    if (this.phase === 'choice') return this.choose(dt, ctx, g);
    g.fit(ctx.w, ctx.h);
    g.touch = ctx.game.input.usingTouch;
    this.word(ctx, g);
    if (g.hushMusic) ctx.hushMusic(STORY.MINI.HUSH_HOLD);
    g.noticesBottom = ctx.noticesBottom ?? 0;
    g.time += dt;
    const r = g.update(dt, ctx);
    if (r === 'running') return 'running';
    return r === 'lost' && g.retry ? this.lose(ctx, g) : this.finish(ctx, g, r);
  }

  /** The game ended (a loss with no retry is final): graded, reported, held on the board with its line. */
  private finish(ctx: StoryScene, g: MiniGame, r: 'won' | 'lost'): StepStatus {
    const t = r === 'won' ? g.tally() : null;
    const grade = miniGrade(t);
    const rough = grade === 'rough' ? t : null;
    ctx.metrics.minis.push(`${g.constructor.name}:${r}${rough ? '(rough)' : ''}`);
    this.pending = miniReward(this.options, r, grade) ?? null;
    if (g.outro <= 0) {
      this.settle(ctx);
      return 'done';
    }
    this.phase = 'outro';
    this.outroT = g.outro;
    ctx.game.audio.play(r === 'won' ? 'star' : 'empty');
    const own = rough && g.ending.rough ? g.ending.rough : '';
    const line = own || g.ending[r];
    const tone: BannerTone = r === 'lost' ? 'lost' : rough ? 'rough' : 'won';
    if (line) this.showBanner(ctx, g, line, tone, rough && !own ? `${rough.line}\n${ROUGH_NOTE}` : '');
    return 'running';
  }

  /** A game with a retry lost: its banner, then TRY AGAIN / GO ON under it. Nothing is applied before GO ON. */
  private lose(ctx: StoryScene, g: MiniGame): StepStatus {
    ctx.metrics.minis.push(`${g.constructor.name}:lost`);
    ctx.game.audio.play('empty');
    if (g.ending.lost) this.showBanner(ctx, g, g.ending.lost, 'lost', '');
    this.pending = this.options.lost ?? null;
    const c = new RetryChoice();
    c.layout(ctx.w, ctx.h, this.anchor(ctx.w, ctx.h));
    ctx.gameLayer.addChild(c.view);
    this.choice = c;
    this.phase = 'choice';
    return 'running';
  }

  /** TRY AGAIN: a fresh game from the factory (its count-in); GO ON: the lost result, and the scene goes on. */
  private choose(dt: number, ctx: StoryScene, g: MiniGame): StepStatus {
    // The music stays down through the choice and between tries.
    if (g.hushMusic) ctx.hushMusic(STORY.MINI.HUSH_HOLD);
    const pick = this.choice!.update(dt, ctx.game.input);
    if (!pick) return 'running';
    ctx.game.audio.play('click');
    if (pick === 'on') {
      this.settle(ctx);
      return 'done';
    }
    this.pending = null;
    this.clear(ctx);
    ctx.game.input.clearPending();
    this.begin(ctx);
    return 'running';
  }

  /**
   * What the result earned, applied now and once: as the end's hold is over, at GO ON, or when the
   * scene is committed as it stands (SKIP SCENE: StoryScene.settle) or the step is stopped. A lost
   * game waiting on TRY AGAIN / GO ON is taken as GO ON.
   */
  settle(ctx: StoryScene): void {
    const fx = this.pending;
    this.pending = null;
    if (fx) ctx.apply(fx);
  }

  /** The end's line on its plate, where the game wants it. */
  private showBanner(ctx: StoryScene, g: MiniGame, text: string, tone: BannerTone, sub: string): void {
    const b = new ResultBanner();
    b.show(text, tone, ctx.w, ctx.h, (bh) => g.bannerTop(bh), sub);
    ctx.gameLayer.addChild(b);
    this.banner = b;
  }

  /** The plate the retry buttons stand by (a lost game with no line: a sliver across the middle). */
  private anchor(w: number, h: number): Rect {
    return this.banner?.rect ?? bannerRect(w, h, 0, 0);
  }

  /** The screen turned (OPTIONS > LANDSCAPE), maybe under the pause: the board laid out and drawn again. */
  resize(w: number, h: number): void {
    const g = this.game;
    if (!g) return;
    g.fit(w, h);
    g.redraw();
    this.banner?.layout(w, h);
    this.choice?.layout(w, h, this.anchor(w, h));
  }

  pilot(dt: number, ctx: StoryScene, p: Autopilot): void {
    if (this.phase === 'choice') {
      // The first loss of the game: TRY AGAIN; the next: GO ON (so it never loops).
      this.choice?.pilot(ctx, p, retryPick(this.tries, STORY.PILOT.MINI_RETRIES));
      return;
    }
    if (this.phase === 'outro') return;
    this.game?.pilot?.(dt, ctx, p);
  }

  /**
   * The step ends (or the scene is torn down): what the result earned is applied if it was still
   * held back, the stage is back (with its player, if the game kept him off it) and the game's
   * objective goes from the HUD (the next step's own, if it has one, replaces it).
   */
  stop(ctx: StoryScene): void {
    this.settle(ctx);
    ctx.stageLayer.visible = true;
    if (this.hidden) {
      this.hidden.offStage = false;
      this.hidden = null;
    }
    ctx.hud.setObjective('');
    this.clear(ctx);
  }

  /** The board, its banner and its buttons taken down; the game told to undo what it changed. */
  private clear(ctx: StoryScene): void {
    this.choice?.destroy();
    this.choice = null;
    this.banner?.destroy({ children: true });
    this.banner = null;
    this.game?.end?.(ctx);
    this.game?.destroy();
    this.game = null;
  }
}

/** A mini-game as a step of a scene's script: `mini(() => new BoatGame(...), { won: { sentiment: 4 }, rough: { sentiment: 2 } })`. */
export function mini(factory: () => MiniGame, opts: MiniOptions = {}): Step {
  return new MiniGameStep(factory, opts);
}

/** What a `mini()` step's results earn, or null for any other step (tests/campaign.test.ts). */
export function miniOptionsOf(step: Step): MiniOptions | null {
  return step instanceof MiniGameStep ? step.options : null;
}
