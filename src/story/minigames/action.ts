import { isLandscape } from '../../core/app/display';
import type { CharacterKey } from '../../core/assets/manifest';
import { dreamSkin } from '../../systems/campaign/costumes';
import { C } from '../../ui/widgets/retro';
import { BoatView } from '../../ui/minigames/boatView';
import { LaddersView } from '../../ui/minigames/laddersView';
import { TugView } from '../../ui/minigames/tugView';
import { LADDER_SIDE, laddersRungY, laddersScroll, laddersSideways } from '../../ui/minigames/sideways';
import { DIFFICULTY, STORY } from '../../config';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/** Reads "pressed this step" for the common actions. */
function act(ctx: StoryScene): boolean {
  const i = ctx.game.input;
  return i.consumeAny(['action', 'pee', 'confirm']);
}

// ---------------------------------------------------------------------------- ladders

interface Falling {
  lane: number;
  y: number;
  kind: 'stone' | 'pitch';
  warn: number;
}

/**
 * Siege ladders (5.2 rehearsal, 7.2 the real thing): three ladders against the wall. Tap / UP to
 * climb a rung, LEFT / RIGHT (or tap the sides) to change ladder. Stones and pitch come down;
 * axe-men hold the parapet.
 */
export class LaddersGame extends MiniGame {
  /** Wall, ladders, falling things, Zampanò and the axe-men: ui/minigames/laddersView.ts. */
  private readonly view: LaddersView;
  private lane = 1;
  private rung = 0;
  private slide = 0;
  private falling: Falling[] = [];
  private spawnT = 1;
  /** OPTIONS > DIFFICULTY: the time between falling things (DifficultyLevel.LADDERS_SPAWN). */
  private spawnScale = 1;
  private hitT = 0;
  private axeLane = 0;
  private axeT = 0;
  private climbT = 0;

  constructor(
    private readonly rungs: number,
    private readonly hard: boolean,
    skin: string,
  ) {
    super();
    this.hidesStage = true;
    this.objective = hard ? 'CLIMB! AVOID STONES, PITCH AND THE AXE-MEN' : 'REHEARSAL: CLIMB THE LADDER, AVOID THE STONES';
    this.view = new LaddersView(skin, hard);
    this.root.addChild(this.view);
  }

  private laneX(l: number): number {
    return Math.round(this.w * (0.25 + l * 0.25));
  }

  /** Screen y of a rung, scrolling so Zampanò stays in the lower part of the screen. */
  private rungY(r: number): number {
    // Sideways he climbs low on the short screen, so what falls shows early (ui/minigames/sideways.ts).
    if (isLandscape(this.w, this.h)) return laddersRungY(laddersSideways(this.w, this.h), this.rung, r);
    const step = 22;
    const base = this.h - 70;
    const scroll = Math.max(0, this.rung - 6) * step;
    return base - r * step + scroll;
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
    this.spawnScale = DIFFICULTY.LEVELS[ctx.game.difficulty].LADDERS_SPAWN;
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const input = ctx.game.input;
    const { w, h } = this;
    // Input: taps on the sides change ladder, in the middle climb.
    let climb = act(ctx) || input.consume('up');
    for (const t of input.consumeTaps()) {
      if (t.x < w * LADDER_SIDE) this.lane = Math.max(0, this.lane - 1);
      else if (t.x > w * (1 - LADDER_SIDE)) this.lane = Math.min(2, this.lane + 1);
      else climb = true;
    }
    if (input.consume('left')) this.lane = Math.max(0, this.lane - 1);
    if (input.consume('right')) this.lane = Math.min(2, this.lane + 1);
    this.climbT -= dt;
    if (climb && this.hitT <= 0 && this.slide <= 0 && this.climbT <= 0) {
      this.climbT = STORY.LADDERS.CLIMB_GAP;
      this.rung++;
      ctx.game.audio.play('click', { volume: 0.4, rate: 1 + (this.rung % 4) * 0.1 });
    }
    if (this.slide > 0) {
      this.slide -= dt;
      this.rung = Math.max(0, this.rung - dt * STORY.LADDERS.SLIDE_RATE);
    }
    this.hitT -= dt;

    // Falling things
    this.spawnT -= dt;
    if (this.spawnT <= 0) {
      const Lc = STORY.LADDERS;
      this.spawnT = (this.hard ? Lc.SPAWN_HARD : Lc.SPAWN) * this.spawnScale * (0.7 + Math.random() * 0.6);
      this.falling.push({ lane: Math.floor(Math.random() * 3), y: -20, kind: this.hard && Math.random() < Lc.PITCH_CHANCE ? 'pitch' : 'stone', warn: Lc.WARN });
    }
    const heroY = this.rungY(this.rung);
    for (let k = this.falling.length - 1; k >= 0; k--) {
      const f = this.falling[k]!;
      if (f.warn > 0) {
        f.warn -= dt;
        continue;
      }
      f.y += dt * (f.kind === 'pitch' ? STORY.LADDERS.PITCH_SPEED : STORY.LADDERS.STONE_SPEED);
      if (f.lane === this.lane && Math.abs(f.y - (heroY - 14)) < 12 && this.hitT <= 0) {
        this.hitT = STORY.LADDERS.HIT_TIME;
        this.slide = STORY.LADDERS.SLIDE_TIME;
        ctx.game.audio.play('hurt');
        ctx.notice(f.kind === 'pitch' ? 'PITCH!' : 'STONE!', C.red);
        this.falling.splice(k, 1);
        continue;
      }
      if (f.y > h + 20) this.falling.splice(k, 1);
    }
    // Axe-men hold the parapet: move between ladders near the top.
    const top = this.rungY(this.rungs);
    if (this.hard) {
      this.axeT -= dt;
      if (this.axeT <= 0) {
        this.axeT = STORY.LADDERS.AXE_EVERY;
        this.axeLane = Math.floor(Math.random() * 3);
      }
      for (let k = 0; k < this.view.axemanCount; k++) {
        const l = k === 0 ? this.axeLane : (this.axeLane + 2) % 3;
        this.view.placeAxeman(k, this.laneX(l), top - 4);
        if (l === this.lane && this.rung > this.rungs - 2 && this.hitT <= 0) {
          this.hitT = STORY.LADDERS.AXE_HIT_TIME;
          this.slide = STORY.LADDERS.AXE_SLIDE_TIME;
          ctx.game.audio.play('hit');
          ctx.notice('AXE-MEN HOLD THE PARAPET', C.red);
        }
      }
    }

    // Draw: wall, ladders, falling things.
    // This mini-game hides the world, so carry the active chapter's masonry palette into it.
    const wall = ctx.world?.palette.wall ?? ctx.world?.palette.stone ?? ['#8a7660', '#4b3630', '#c8ad88'];
    this.view.draw({
      w,
      h,
      wall,
      rung: this.rung,
      rungs: this.rungs,
      lane: this.lane,
      hitT: this.hitT,
      top,
      heroY,
      falling: this.falling,
      skin: this.heroSkin(ctx) as CharacterKey,
      laneX: (l) => this.laneX(l),
      rungY: (r) => this.rungY(r),
      ...(isLandscape(w, h) ? { scroll: laddersScroll(laddersSideways(w, h), this.rung) } : {}),
    });
    return this.rung >= this.rungs ? 'won' : 'running';
  }

  private heroSkin(_ctx: StoryScene): string {
    return dreamSkin();
  }

  /** Autopilot: climb at a human tapping rate, dodge to a clear ladder, wait out the axe-men. */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    const heroY = this.rungY(this.rung);
    const threat = (lane: number) =>
      this.falling.some((f) => f.lane === lane && (f.warn > 0 || (f.y < heroY && f.y > heroY - STORY.PILOT.LADDER_LOOKAHEAD)));
    const axeLanes = this.hard && this.rung > this.rungs - 3 ? [this.axeLane, (this.axeLane + 2) % 3] : [];
    const bad = (lane: number) => threat(lane) || axeLanes.includes(lane);
    if (bad(this.lane)) {
      const options = [this.lane - 1, this.lane + 1].filter((l) => l >= 0 && l <= 2 && !bad(l));
      const far = [0, 1, 2].filter((l) => !bad(l));
      const goal = options[0] ?? far[0];
      if (goal !== undefined && p.tick('ladder-move', 0.12 + (1 - p.policy.skill) * 0.25)) p.press(ctx, goal < this.lane ? 'left' : 'right');
      if (axeLanes.includes(this.lane)) return; // never climb into an axe
    }
    const rate = STORY.PILOT.LADDER_TAPS * (0.6 + 0.4 * p.policy.skill);
    if (p.tick('ladder-climb', 1 / rate)) p.press(ctx, 'up');
  }
}

// ---------------------------------------------------------------------------- tug of war

export interface TugOptions {
  objective: string;
  label: string;
  /** Who is pulled ahead of Zampanò (Confusione into the breach, in his mail as on the stage; the prince's boat). */
  friend: 'confusioneKnight' | 'prince';
}

/**
 * Mash against a force that keeps growing; meant to be lost. 7.7: Zampanò holds Aleaume (Confusione)
 * by the foot and he wriggles free. 7.1: rowing the prince along the walls while the shouting
 * sends the boat back.
 */
export class TugGame extends MiniGame {
  /** The board, the two of them, the rope, the bar and the caption: ui/minigames/tugView.ts. */
  private readonly view: TugView;
  private pos = 0;
  private lastPull = -1;

  constructor(o: TugOptions = { objective: 'HOLD ALEAUME BACK BY THE FOOT', label: 'MASH TO HOLD HIM BACK!', friend: 'confusioneKnight' }) {
    super();
    this.hidesStage = true;
    this.objective = o.objective;
    this.view = new TugView(o.label, o.friend);
    this.root.addChild(this.view);
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const { w, h } = this;
    let pulls = ctx.game.input.consumeTaps().length;
    if (act(ctx)) pulls++;
    // He pulls harder and harder: the player cannot win.
    const T = STORY.TUG;
    const force = T.BASE + this.time * T.GROW;
    this.pos += force * dt - pulls * T.PULL;
    this.pos = Math.max(-0.3, Math.min(1, this.pos));
    if (pulls) {
      this.lastPull = this.time;
      ctx.game.audio.play('click', { volume: 0.4 });
    }
    this.view.draw(w, h, this.pos, this.time, this.time - this.lastPull);
    return this.pos >= 1 ? 'lost' : 'running';
  }

  /** Autopilot: mash as fast as a person can (it is still meant to be lost). */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    p.every(ctx, 'tug', 1 / STORY.PILOT.TUG_TAPS, 'confirm');
  }
}

// ---------------------------------------------------------------------------- the boat

/**
 * 4.2: ease a skiff alongside a ship (the horse transport, with hay and water for the horses).
 * Each stroke brings the boat closer; strokes too close together slosh water in, and a full boat
 * swamps. `bob` names an actor that rocks on the swell while the game runs.
 */
export class BoatGame extends MiniGame {
  /** The distance and water bars and their caption: ui/minigames/boatView.ts. */
  private readonly view = new BoatView();
  private progress = 0;
  private water = 0;
  private lastStroke = -9;
  private swampedT = 0;
  /** OPTIONS > DIFFICULTY: the water a stroke too soon puts in (DifficultyLevel.BOAT_SPLASH). */
  private splashScale = 1;

  constructor(private readonly o: { objective: string; bob?: string } = { objective: 'EASE ALONGSIDE WITHOUT SWAMPING THE BOAT' }) {
    super();
    this.objective = o.objective;
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
    this.root.addChild(this.view);
    this.splashScale = DIFFICULTY.LEVELS[ctx.game.difficulty].BOAT_SPLASH;
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const B = STORY.BOAT;
    let strokes = ctx.game.input.consumeTaps().length;
    if (act(ctx)) strokes++;
    this.swampedT -= dt;
    if (strokes && this.swampedT <= 0) {
      if (this.time - this.lastStroke < B.MIN_GAP) {
        this.water += B.SPLASH * this.splashScale;
        ctx.game.audio.play('splash', { volume: 0.5 });
        ctx.notice('TOO HARD: WATER IN THE BOAT', C.orange);
      } else {
        this.progress = Math.min(1, this.progress + B.STROKE);
        ctx.game.audio.play('click', { volume: 0.5 });
      }
      this.lastStroke = this.time;
    }
    this.water = Math.max(0, this.water - B.DRAIN * dt);
    if (this.water >= 1) {
      this.water = 0;
      this.progress = Math.max(0, this.progress - 0.5);
      this.swampedT = 1.2;
      ctx.shake(4);
      ctx.notice('SWAMPED! BAIL OUT AND TRY AGAIN', C.red);
      ctx.game.audio.play('hurt');
    }
    const rocking = this.o.bob ? ctx.actors.get(this.o.bob) : undefined;
    if (rocking) rocking.z = Math.sin(this.time * 2) * 1.5;
    const { w, h } = this;
    this.view.draw(w, h, this.progress, this.water, this.swampedT);
    return this.progress >= 1 ? 'won' : 'running';
  }

  /** Autopilot: steady strokes, a little too eager when unskilled. */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    const gap = STORY.BOAT.MIN_GAP * (1.05 + p.policy.skill * 0.4);
    p.every(ctx, 'boat', p.random() < 0.08 * (1 - p.policy.skill) ? gap * 0.6 : gap, 'confirm');
  }
}
