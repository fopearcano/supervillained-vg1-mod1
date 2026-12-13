import { DIFFICULTY, STORY } from '../../config';
import type { CharacterKey } from '../../core/assets/manifest';
import { dreamSkin } from '../../systems/campaign/costumes';
import type { MiniTally } from '../../systems/story/miniGrade';
import {
  bridgeConfig,
  bridgeMistakes,
  bridgeWon,
  dropAt,
  nearestOpening,
  newBridge,
  stepBridge,
  tipAt,
  type BridgeConfig,
  type BridgeEvent,
  type BridgeState,
} from '../../systems/story/flyingBridge';
import { BridgeView } from '../../ui/minigames/bridgeView';
import { LADDER_SIDE } from '../../ui/minigames/sideways';
import { C } from '../../ui/widgets/retro';
import type { StoryScene } from '../engine/storyScene';
import type { Autopilot } from '../pilot/autopilot';
import { MiniGame, type MiniResult } from './miniGame';

/**
 * Its notices. Over the board, held sideways, a notice shows only on one line beside the meters,
 * so each keeps to 32 letters (the 341-wide tablet under a two-line objective; a test checks).
 * `over`: what the men going over do, one line each (Clari 74); the rest are "folk a plenty".
 * A missed drop and a tear make none: the bar's middle says why while its wait runs
 * (ui/minigames/bridgeView.ts BRIDGE_WAIT).
 */
export const BRIDGE_NOTICES = {
  bite: 'THE BRIDGE BITES! HOLD HER THERE',
  over: ['ANDREW OF DUREBOISE IS IN', 'THE OTHER KNIGHT COMES IN', 'AND AFTER HIM, FOLK A PLENTY'],
  lashed: 'THEY LASH THE SHIP TO THE TOWER',
} as const;
const N = BRIDGE_NOTICES;

/** What made a bridge rough, under the end's line (more than STORY.BRIDGE.CLEAN mistakes; at most 18 letters: MiniTally.line). */
export function bridgeRoughLine(n: number): string {
  return n === 2 ? 'MISSED TWICE' : `MISSED ${n} TIMES`;
}

/**
 * 7.7, Monday 12 April 1204: the flying bridge of the Bishop of Soissons' ship (the rules:
 * systems/story/flyingBridge.ts; the screen: ui/minigames/bridgeView.ts). Drop it on the tower
 * (a finger down anywhere, ACTION, Space / Enter / J / X, UP) when its end is high against an
 * opening the axe-man does not hold; then hold her there (LEFT / RIGHT, or a finger down on the
 * sides) while the men go over. Fingers count where they go down, as the keys do (presses);
 * those in its first STORY.CHOICE_GUARD s were meant for the card before it and drop nothing. A
 * miss shows on the bar (why, and its wait running out), and misses in a row wait longer: mashing
 * the drop costs time. It cannot be lost: a miss or a bridge torn loose only costs time; more than
 * STORY.BRIDGE.CLEAN of them make it rough (tally). Its end is held on the board.
 */
export class BridgeGame extends MiniGame {
  private readonly view = new BridgeView();
  /** Read by scripts/story-smoke.mjs (keys) and scripts/screenshot.mjs (minigames) as `cfg` and `s`. */
  private cfg: BridgeConfig = STORY.BRIDGE;
  private s: BridgeState = newBridge(STORY.BRIDGE);
  private shout = '';
  private shoutT = 0;
  private shouts = 0;
  /** Who is at the ropes: Zampano's dream costume, for whoever is played (start). */
  private skin: CharacterKey = dreamSkin();
  /** The masonry palette of the scene's stage (start). */
  private wall: readonly string[] = ['#8a7660', '#4b3630', '#c8ad88'];
  /** The rope he hauled last (-1 left, 1 right) and how long he still turns toward it. */
  private lean = 0;
  private leanT = 0;
  /** Upright, the story's notices end above this line (StoryScene.noticesBottom, read every step). */
  private clearTop = 0;

  constructor() {
    super();
    this.hidesStage = true;
    this.objective = 'DROP THE BRIDGE ON THE TOWER, THEN HOLD HER THERE';
    this.ending.won = 'THE BRIDGE HOLDS';
    this.root.addChild(this.view);
  }

  start(ctx: StoryScene): void {
    this.cfg = bridgeConfig(STORY.BRIDGE, DIFFICULTY.LEVELS[ctx.game.difficulty].BRIDGE_WINDOW);
    this.s = newBridge(this.cfg);
    this.skin = ctx.costume(dreamSkin());
    this.view.wear(this.skin);
    this.wall = ctx.world?.palette.wall ?? ctx.world?.palette.stone ?? this.wall;
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const input = ctx.game.input;
    const s = this.s;
    let drop = input.consumeAny(['action', 'pee', 'confirm', 'up']);
    let haul = 0;
    if (input.consume('left')) haul--;
    if (input.consume('right')) haul++;
    for (const t of input.consumePresses()) {
      if (s.phase === 'drop') drop = true;
      else if (t.x < this.w * LADDER_SIDE) haul--;
      else if (t.x > this.w * (1 - LADDER_SIDE)) haul++;
    }
    // A press in its first moment was meant for the card before it (a double tap): read, dropped.
    if (s.t < STORY.CHOICE_GUARD) drop = false;
    // Held, nothing drops; before the drop the ropes have nothing to haul (no click either).
    if (s.phase === 'hold') drop = false;
    else haul = 0;
    for (const e of stepBridge(s, { drop, haul }, dt, this.rng, this.cfg)) this.tell(e, ctx);
    if (haul !== 0) {
      ctx.game.audio.play('click', { volume: 0.3, rate: haul < 0 ? 0.9 : 1.1 });
      this.lean = Math.sign(haul);
      this.leanT = STORY.BRIDGE.HAUL_LEAN;
    } else {
      this.leanT = Math.max(0, this.leanT - dt);
      if (this.leanT === 0) this.lean = 0;
    }
    this.shoutT = Math.max(0, this.shoutT - dt);
    this.clearTop = ctx.noticesBottom;
    this.redraw();
    return bridgeWon(s, this.cfg) ? 'won' : 'running';
  }

  override redraw(): void {
    const s = this.s;
    const tip = tipAt(s.t, this.cfg);
    this.view.draw({
      w: this.w,
      h: this.h,
      wall: this.wall,
      skin: this.skin,
      touch: this.touch,
      phase: s.phase,
      t: s.t,
      tipX: tip.x,
      lift: tip.lift,
      atTower: tip.atTower,
      openings: this.cfg.OPENINGS,
      axe: s.axe,
      bit: s.bit,
      lock: s.lock,
      cause: s.cause,
      streak: s.streak,
      lockMax: this.cfg.AXE_RECOIL + this.cfg.MASH_MAX,
      needle: s.needle,
      needleMax: this.cfg.NEEDLE_MAX,
      band: this.cfg.BAND,
      tear: this.cfg.TEAR,
      crossed: s.crossed,
      crossers: this.cfg.CROSSERS,
      crossing: s.crossT / this.cfg.CROSS_EACH,
      lean: this.lean,
      shout: this.shout,
      shoutT: this.shoutT,
      clearTop: this.clearTop,
    });
  }

  /** Its measure: the drops that missed and the tears (bridgeMistakes), against STORY.BRIDGE.CLEAN. */
  override tally(): MiniTally {
    const n = bridgeMistakes(this.s);
    return { mistakes: n, clean: STORY.BRIDGE.CLEAN, line: bridgeRoughLine(n) };
  }

  /** Notices and sounds for what happened this step (a miss and a tear: sounds only, the bar says why). */
  private tell(e: BridgeEvent, ctx: StoryScene): void {
    const audio = ctx.game.audio;
    switch (e) {
      case 'axe-moved':
        // Mourtzouphlos, on his hillock, sends his men where the need is greatest (Clari 74).
        this.shout = this.shouts++ % 2 ? 'COME HITHER!' : 'GO THITHER!';
        this.shoutT = STORY.BRIDGE.SHOUT_TIME;
        break;
      case 'bite':
        audio.play('hit');
        ctx.notice(N.bite, C.cyan);
        break;
      case 'air':
      case 'stone':
      case 'axe':
        // A miss in a row (mashed): the beat games' dull sound, as STEADY! shows on the bar.
        if (this.s.streak >= 2) audio.play('empty', { volume: 0.5 });
        else if (e === 'stone') audio.play('click', { volume: 0.5, rate: 0.6 });
        else if (e === 'axe') audio.play('hurt');
        break;
      case 'gust':
        audio.play('click', { volume: 0.25, rate: 0.5 });
        break;
      case 'crossed':
        audio.play('coin', { volume: 0.5 });
        // Andrew, the other knight, then "folk a plenty" once: no notice for each of them.
        if (this.s.crossed <= N.over.length) ctx.notice(N.over[this.s.crossed - 1]!, C.yellow);
        break;
      case 'tore':
        audio.play('hurt');
        break;
      case 'lashed':
        // No coin: the end's star (MiniGameStep, the same step) is the last man's sound.
        ctx.notice(N.lashed, C.cyan);
        break;
    }
  }

  /**
   * Autopilot: drop when the end is high against a free opening (nearer its middle the better he
   * plays, now and then too soon); held, haul against the needle at a human rate.
   */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    const s = this.s;
    const skill = p.policy.skill;
    const P = STORY.PILOT;
    if (s.phase === 'drop') {
      if (s.lock > 0 || !p.tick('bridge-look', P.BRIDGE_LOOK)) return;
      const tip = tipAt(s.t, this.cfg);
      const k = nearestOpening(tip.x, this.cfg.OPENINGS);
      const aim = this.cfg.BITE_X * (P.BRIDGE_AIM + P.BRIDGE_AIM_UNSKILLED * (1 - skill));
      const good = tip.atTower && k !== s.axe && Math.abs(tip.x - this.cfg.OPENINGS[k]!) < aim;
      const rash = tip.atTower && p.random() < P.BRIDGE_RASH * (1 - skill);
      if ((good && dropAt(s, this.cfg) === 'bite') || rash) p.press(ctx, 'action');
      return;
    }
    const thr = this.cfg.BAND * (P.BRIDGE_HOLD + P.BRIDGE_HOLD_UNSKILLED * (1 - skill));
    if (Math.abs(s.needle) < thr) return;
    if (p.tick('bridge-haul', P.BRIDGE_HAUL * (1 + P.BRIDGE_HAUL_UNSKILLED * (1 - skill)))) p.press(ctx, s.needle > 0 ? 'left' : 'right');
  }
}
