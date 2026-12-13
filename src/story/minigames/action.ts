import { DIFFICULTY, STORY } from '../../config';
import { isLandscape } from '../../core/app/display';
import type { CharacterKey } from '../../core/assets/manifest';
import { dreamSkin } from '../../systems/campaign/costumes';
import { boatConfig, boatReady, boatWaterShown, boatWon, newBoat, stepBoat, type BoatConfig, type BoatEvent, type BoatState } from '../../systems/story/boat';
import type { MiniTally } from '../../systems/story/miniGrade';
import {
  LADDER_LANES,
  laddersConfig,
  laddersHeight,
  laddersWon,
  newLadders,
  stepLadders,
  type LaddersConfig,
  type LaddersState,
} from '../../systems/story/ladders';
import { newTug, stepTug, tugLost, type TugState } from '../../systems/story/tug';
import { BoatView } from '../../ui/minigames/boatView';
import { LaddersView } from '../../ui/minigames/laddersView';
import { SIDEWAYS_HUD } from '../../ui/story/storyHudLayout';
import { TugView } from '../../ui/minigames/tugView';
import { LADDER_SIDE, LADDER_STEP, laddersSideways, laddersUpright, type LaddersLayout } from '../../ui/minigames/sideways';
import { C } from '../../ui/widgets/retro';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/**
 * The action games' main press, from the keys: Space / Enter, J / X, UP / W (one call, so a key
 * that queues two of them, or two keys in the same step, count once). Taps are read by each game as
 * presses (Input.consumePresses: the finger going down, like a game button).
 */
function pressed(ctx: StoryScene): boolean {
  return ctx.game.input.consumeAny(['action', 'pee', 'confirm', 'up']);
}

/** The masonry the ladders' wall takes when the stage has no palette of its own (base, ink, light). */
const PLAIN_WALL = ['#8a7660', '#4b3630', '#c8ad88'] as const;

// ---------------------------------------------------------------------------- ladders

export interface LaddersOptions {
  /** The rungs to the top of the wall. */
  rungs: number;
  /** The HUD objective (it names no input: the board's own line does, for touch or the keys). */
  objective: string;
  /** The line on the board when he is up. */
  won: string;
}

/** The ladders' notices (one line beside the meters held sideways: at most 32 letters). */
export const LADDERS_NOTICES = { stone: 'STONE!' } as const;

/** What made a climb rough, under the end's line (at most 18 letters: MiniTally.line; rough is 2 or more). */
export function laddersRoughLine(hits: number): string {
  return `${hits} STONES TAKEN`;
}

/**
 * 5.2, the siege ladders (the rules: systems/story/ladders.ts; the screen:
 * ui/minigames/laddersView.ts): three ladders against Zara's wall. A press (a tap in the middle,
 * Space / Enter, UP) climbs a rung, at most one every CLIMB_GAP (a quicker one waits its turn);
 * LEFT / RIGHT, or a tap on either side, changes ladder. Stones come down, faster near the top; a
 * hit slides him down whole rungs. It cannot be lost; a climb that took more than
 * STORY.LADDERS.CLEAN stones is rough (tally).
 */
export class LaddersGame extends MiniGame {
  /** Made in start(), dressed as the dog played (ctx.costume). */
  private view: LaddersView | null = null;
  private cfg: LaddersConfig = STORY.LADDERS;
  private s: LaddersState;
  /** What the board takes from the scene, kept for redraw(): the chapter's masonry and the HUD's lowest line (upright the band comes down to it). */
  private wall: readonly string[] = PLAIN_WALL;
  private hudBottom = 0;

  constructor(private readonly o: LaddersOptions) {
    super();
    this.hidesStage = true;
    this.objective = o.objective;
    this.ending.won = o.won;
    this.s = newLadders(o.rungs, this.cfg);
  }

  start(ctx: StoryScene): void {
    // OPTIONS > DIFFICULTY: the time to the first stone and between the next ones.
    this.cfg = laddersConfig(STORY.LADDERS, DIFFICULTY.LEVELS[ctx.game.difficulty].LADDERS_SPAWN);
    this.s = newLadders(this.o.rungs, this.cfg);
    this.view = new LaddersView(ctx.costume(dreamSkin()) as CharacterKey);
    this.root.addChild(this.view);
    this.read(ctx);
  }

  /** What it reads from the scene: it hides the world, so it carries the chapter's masonry palette into it. */
  private read(ctx: StoryScene): void {
    this.wall = ctx.world?.palette.wall ?? ctx.world?.palette.stone ?? PLAIN_WALL;
    // The HUD's lowest line, or the meters' column on the right if it reaches lower (upright at 216 wide
    // the objective ends above the third meter, and the right ladder's warning would touch it).
    this.hudBottom = Math.max(ctx.hud.bottom, SIDEWAYS_HUD.METERS_BOTTOM);
  }

  private layoutNow(): LaddersLayout {
    return isLandscape(this.w, this.h) ? laddersSideways(this.w, this.h) : laddersUpright(this.w, this.h, this.hudBottom);
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const input = ctx.game.input;
    this.read(ctx);
    // A press in the middle climbs; on either side it changes ladder.
    let climb = pressed(ctx);
    let moves = 0;
    for (const t of input.consumePresses()) {
      if (t.x < this.w * LADDER_SIDE) moves--;
      else if (t.x > this.w * (1 - LADDER_SIDE)) moves++;
      else climb = true;
    }
    if (input.consume('left')) moves--;
    if (input.consume('right')) moves++;
    for (const e of stepLadders(this.s, { climb, moves }, dt, this.rng, this.cfg)) {
      if (e === 'climb') {
        ctx.game.audio.play('click', { volume: 0.4, rate: 1 + (this.s.rung % 4) * 0.1 });
      } else {
        ctx.game.audio.play('hurt');
        ctx.notice(LADDERS_NOTICES.stone, C.red);
      }
    }
    this.redraw();
    return laddersWon(this.s) ? 'won' : 'running';
  }

  /** Its measure, the one its objective names (AVOID THE STONES): the stones taken. */
  override tally(): MiniTally {
    return { mistakes: this.s.hits, clean: STORY.LADDERS.CLEAN, line: laddersRoughLine(this.s.hits) };
  }

  override redraw(): void {
    const s = this.s;
    this.view?.draw({
      w: this.w,
      h: this.h,
      layout: this.layoutNow(),
      wall: this.wall,
      rung: s.rung,
      rungs: s.rungs,
      height: laddersHeight(s, this.cfg),
      lane: s.lane,
      hitT: s.hitT,
      stones: s.stones,
      touch: this.touch,
      time: this.time,
    });
  }

  /**
   * Autopilot: climb at a human tapping rate, dodge to a clear ladder. At skill 1 it taps faster
   * than the climb's pace (LADDER_TAPS 6 a second, CLIMB_GAP five rungs): the kept press holds it
   * to the pace.
   */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    const P = STORY.PILOT;
    const s = this.s;
    const height = laddersHeight(s, this.cfg);
    // LADDER_LOOKAHEAD is in upright px: the same reach in rungs whatever the layout.
    const look = P.LADDER_LOOKAHEAD / LADDER_STEP;
    const threat = (lane: number) => s.stones.some((f) => f.lane === lane && (f.warn > 0 || (f.r > height && f.r < height + look)));
    if (threat(s.lane)) {
      const options = [s.lane - 1, s.lane + 1].filter((l) => l >= 0 && l < LADDER_LANES && !threat(l));
      const far = [0, 1, 2].filter((l) => !threat(l));
      const goal = options[0] ?? far[0];
      if (goal !== undefined && p.tick('ladder-move', P.LADDER_MOVE + (1 - p.policy.skill) * P.LADDER_MOVE_SLOW)) p.press(ctx, goal < s.lane ? 'left' : 'right');
    }
    const rate = P.LADDER_TAPS * (P.LADDER_PACE + P.LADDER_PACE_SKILL * p.policy.skill);
    if (p.tick('ladder-climb', 1 / rate)) p.press(ctx, 'up');
  }
}

// ---------------------------------------------------------------------------- tug of war

export interface TugOptions {
  objective: string;
  /** The caption over the board, for a touch player and for the keys (the keys' no wider than 22 letters: the narrowest view upright). */
  label: { touch: string; keys: string };
  /** The line on the board when he gets away (the game is meant to be lost). */
  lost: string;
  /** Who is pulled ahead of Zampanò (Confusione into the breach, in his mail as on the stage; the prince's boat). */
  friend: 'confusioneKnight' | 'prince';
}

/**
 * Press against a pull that keeps growing; meant to be lost (the rules: systems/story/tug.ts; the
 * board: ui/minigames/tugView.ts). Every press (a tap anywhere, Space / Enter, UP) pulls back.
 * 7.7: Zampanò holds Aleaume (Confusione) by the foot and he wriggles free. 7.1: rowing the prince
 * along the walls while the shouting sends the boat back.
 */
export class TugGame extends MiniGame {
  /** Made in start(), dressed as the dog played (ctx.costume). */
  private view: TugView | null = null;
  private s: TugState = newTug();

  constructor(private readonly o: TugOptions) {
    super();
    this.hidesStage = true;
    this.objective = o.objective;
    this.ending.lost = o.lost;
  }

  start(ctx: StoryScene): void {
    this.s = newTug();
    this.view = new TugView(ctx.costume(dreamSkin()) as CharacterKey, this.o.label, this.o.friend);
    this.root.addChild(this.view);
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    let pulls = ctx.game.input.consumePresses().length;
    if (pressed(ctx)) pulls++;
    stepTug(this.s, pulls, dt, STORY.TUG);
    if (pulls) ctx.game.audio.play('click', { volume: 0.4 });
    this.redraw();
    return tugLost(this.s) ? 'lost' : 'running';
  }

  override redraw(): void {
    const s = this.s;
    this.view?.draw(this.w, this.h, s.pos, s.t, s.t - s.lastPull, this.touch);
  }

  /** Autopilot: mash as fast as a person can (it is still meant to be lost). */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    p.every(ctx, 'tug', 1 / STORY.PILOT.TUG_TAPS, 'confirm');
  }
}

// ---------------------------------------------------------------------------- the boat

export interface BoatOptions {
  objective: string;
  /** The line on the board when the skiff is alongside. */
  won: string;
  /** Who rides in the bow minding the bucket, as the script names him (dressed for the dream as on the stage). */
  mate?: CharacterKey;
}

/** The boat's notices (one line beside the meters held sideways: at most 32 letters). */
export const BOAT_NOTICES = { splash: 'TOO FAST: WATER IN THE BOAT', swamped: 'SWAMPED! HALF THE WAY LOST' } as const;

/** What made a crossing rough, under the end's line (at most 18 letters: MiniTally.line). */
export function boatRoughLine(swamps: number): string {
  return swamps === 1 ? 'SWAMPED ONCE' : swamps === 2 ? 'SWAMPED TWICE' : `SWAMPED ${swamps} TIMES`;
}

/**
 * 4.2: ease a skiff alongside a ship (the horse transport, with hay and water for the horses; the
 * rules: systems/story/boat.ts; the scene, drawn in place of the stage: ui/minigames/boatView.ts).
 * Each stroke (a tap anywhere, Space / Enter, UP) brings the skiff closer; strokes too close
 * together slosh water in, and a full boat swamps: half the way lost while the mate bails it out.
 * It cannot be lost; a crossing that swamped more than STORY.BOAT.CLEAN times is rough (tally).
 */
export class BoatGame extends MiniGame {
  /** Made in start(), dressed as the dog played (ctx.costume). */
  private view: BoatView | null = null;
  private cfg: BoatConfig = STORY.BOAT;
  private s: BoatState = newBoat();

  constructor(private readonly o: BoatOptions) {
    super();
    this.hidesStage = true;
    this.objective = o.objective;
    this.ending.won = o.won;
  }

  start(ctx: StoryScene): void {
    // OPTIONS > DIFFICULTY: the water a stroke too soon puts in.
    this.cfg = boatConfig(STORY.BOAT, DIFFICULTY.LEVELS[ctx.game.difficulty].BOAT_SPLASH);
    this.s = newBoat();
    // Dressed as the stage dresses him, so the sheet the stage loaded for his figure is the one drawn.
    const mate = this.o.mate ? (ctx.dress(this.o.mate) as CharacterKey) : null;
    this.view = new BoatView(ctx.costume(dreamSkin()) as CharacterKey, mate);
    this.root.addChild(this.view);
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    let strokes = ctx.game.input.consumePresses().length;
    if (pressed(ctx)) strokes++;
    for (const e of stepBoat(this.s, strokes, dt, this.cfg)) this.tell(e, ctx);
    this.redraw();
    return boatWon(this.s) ? 'won' : 'running';
  }

  /** Its measure, the one its objective names (WITHOUT SWAMPING IT): the times it swamped. */
  override tally(): MiniTally {
    return { mistakes: this.s.swamps, clean: STORY.BOAT.CLEAN, line: boatRoughLine(this.s.swamps) };
  }

  /** Sounds and notices for what happened this step. */
  private tell(e: BoatEvent, ctx: StoryScene): void {
    const audio = ctx.game.audio;
    switch (e) {
      case 'stroke':
        audio.play('click', { volume: 0.5 });
        break;
      case 'splash':
        audio.play('splash', { volume: 0.5 });
        ctx.notice(BOAT_NOTICES.splash, C.orange);
        break;
      case 'swamped':
        // (No ctx.shake: the boat hides the stage, whose camera it would shake.)
        ctx.notice(BOAT_NOTICES.swamped, C.red);
        audio.play('hurt');
        break;
      case 'afloat':
        // Bailed out: strokes count again.
        audio.play('click', { volume: 0.4, rate: 1.3 });
        break;
    }
  }

  override redraw(): void {
    const s = this.s;
    this.view?.draw({
      w: this.w,
      h: this.h,
      progress: s.progress,
      water: boatWaterShown(s, this.cfg),
      bailing: s.swampedT > 0,
      ready: boatReady(s, this.cfg),
      sinceStroke: s.t - s.lastStroke,
      time: s.t,
      touch: this.touch,
    });
  }

  /** Autopilot: steady strokes, a little too eager when unskilled. */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    const P = STORY.PILOT;
    const gap = STORY.BOAT.MIN_GAP * (P.BOAT_PACE + p.policy.skill * P.BOAT_PACE_SKILL);
    p.every(ctx, 'boat', p.random() < P.BOAT_EAGER * (1 - p.policy.skill) ? gap * P.BOAT_EAGER_GAP : gap, 'confirm');
  }
}
