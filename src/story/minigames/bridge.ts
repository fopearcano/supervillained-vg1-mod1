import { DIFFICULTY, STORY } from '../../config';
import type { CharacterKey } from '../../core/assets/manifest';
import { dreamSkin } from '../../systems/campaign/costumes';
import {
  bridgeConfig,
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
 */
export const BRIDGE_NOTICES = {
  bite: 'THE BRIDGE BITES! HOLD HER THERE',
  air: 'SHORT: LET THE SEA BEAR HER ON',
  stone: 'ON THE STONE: IT SCRAPES OFF',
  axe: 'THE AXES PUSH IT OFF',
  over: ['ANDREW OF DUREBOISE IS IN', 'THE OTHER KNIGHT COMES IN', 'AND AFTER HIM, FOLK A PLENTY'],
  tore: 'TORN LOOSE: DROP IT AGAIN',
  lashed: 'THEY LASH THE SHIP TO THE TOWER',
} as const;
const N = BRIDGE_NOTICES;

/**
 * 7.7, Monday 12 April 1204: the flying bridge of the Bishop of Soissons' ship (the rules:
 * systems/story/flyingBridge.ts; the screen: ui/minigames/bridgeView.ts). Drop it on the tower
 * (a tap anywhere, ACTION, Space / Enter, UP) when its end is high against an opening the axe-man
 * does not hold; then hold her there (LEFT / RIGHT, or tap the sides) while the men go over. It
 * cannot be lost: a miss or a bridge torn loose only costs time.
 */
export class BridgeGame extends MiniGame {
  private readonly view: BridgeView;
  private cfg: BridgeConfig = STORY.BRIDGE;
  private s: BridgeState = newBridge(STORY.BRIDGE);
  private shout = '';
  private shoutT = 0;
  private shouts = 0;

  constructor() {
    super();
    this.hidesStage = true;
    this.objective = 'DROP THE BRIDGE ON THE TOWER, THEN HOLD HER THERE';
    this.view = new BridgeView(dreamSkin());
    this.root.addChild(this.view);
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
    this.cfg = bridgeConfig(STORY.BRIDGE, DIFFICULTY.LEVELS[ctx.game.difficulty].BRIDGE_WINDOW);
    this.s = newBridge(this.cfg);
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const input = ctx.game.input;
    const s = this.s;
    let drop = input.consumeAny(['action', 'pee', 'confirm']) || input.consume('up');
    let haul = 0;
    if (input.consume('left')) haul--;
    if (input.consume('right')) haul++;
    for (const t of input.consumeTaps()) {
      if (s.phase === 'drop') drop = true;
      else if (t.x < this.w * LADDER_SIDE) haul--;
      else if (t.x > this.w * (1 - LADDER_SIDE)) haul++;
    }
    if (s.phase === 'hold') drop = false;
    for (const e of stepBridge(s, { drop, haul }, dt, Math.random, this.cfg)) this.tell(e, ctx);
    if (haul !== 0) ctx.game.audio.play('click', { volume: 0.3, rate: haul < 0 ? 0.9 : 1.1 });
    this.shoutT = Math.max(0, this.shoutT - dt);
    const tip = tipAt(s.t, this.cfg);
    this.view.draw({
      w: this.w,
      h: this.h,
      wall: ctx.world?.palette.wall ?? ctx.world?.palette.stone ?? ['#8a7660', '#4b3630', '#c8ad88'],
      skin: dreamSkin() as CharacterKey,
      phase: s.phase,
      t: s.t,
      tipX: tip.x,
      lift: tip.lift,
      atTower: tip.atTower,
      openings: this.cfg.OPENINGS,
      axe: s.axe,
      bit: s.bit,
      lock: s.lock,
      needle: s.needle,
      band: this.cfg.BAND,
      tear: this.cfg.TEAR,
      crossed: s.crossed,
      crossers: this.cfg.CROSSERS,
      crossing: s.crossT / this.cfg.CROSS_EACH,
      shout: this.shout,
      shoutT: this.shoutT,
    });
    return bridgeWon(s, this.cfg) ? 'won' : 'running';
  }

  /** Notices and sounds for what happened this step. */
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
        ctx.notice(N.air, C.orange);
        break;
      case 'stone':
        audio.play('click', { volume: 0.5, rate: 0.6 });
        ctx.notice(N.stone, C.orange);
        break;
      case 'axe':
        audio.play('hurt');
        ctx.notice(N.axe, C.red);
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
        ctx.notice(N.tore, C.red);
        break;
      case 'lashed':
        audio.play('coin');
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
    if (s.phase === 'drop') {
      if (s.lock > 0 || !p.tick('bridge-look', 1 / 30)) return;
      const tip = tipAt(s.t, this.cfg);
      const k = nearestOpening(tip.x, this.cfg.OPENINGS);
      const aim = this.cfg.BITE_X * (STORY.PILOT.BRIDGE_AIM + 0.4 * (1 - skill));
      const good = tip.atTower && k !== s.axe && Math.abs(tip.x - this.cfg.OPENINGS[k]!) < aim;
      const rash = tip.atTower && p.random() < 0.015 * (1 - skill);
      if ((good && dropAt(s, this.cfg) === 'bite') || rash) p.press(ctx, 'action');
      return;
    }
    const thr = this.cfg.BAND * (0.35 + 0.25 * (1 - skill));
    if (Math.abs(s.needle) < thr) return;
    if (p.tick('bridge-haul', STORY.PILOT.BRIDGE_HAUL * (1 + (1 - skill)))) p.press(ctx, s.needle > 0 ? 'left' : 'right');
  }
}
