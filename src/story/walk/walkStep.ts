import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import type { ExitLandmarkOrientation, ExitLandmarkStyle } from '../../core/assets/environmentLandmarks';
export type { ExitLandmarkOrientation, ExitLandmarkStyle } from '../../core/assets/environmentLandmarks';
import { spriteName, type SpriteKey } from '../../core/assets/manifest';
import { unshakeable } from '../../systems/campaign/rules';
import { type Effects } from '../../systems/campaign/model';
import type { KitId } from '../../systems/campaign/kit';
import { COMBAT, DIFFICULTY, STORY } from '../../config';
import { Entity } from '../../entities/entity';
import { Flames } from '../../entities/markers/flames';
import { GoalMarkers } from '../../entities/markers/goalMarkers';
import { SightCones } from '../../entities/markers/sightCone';
import type { Actor, Point } from '../../entities/actor';
import { gridToScreen } from '../../core/math/projection';
import { OffscreenArrow } from '../../ui/hud/offscreenArrow';
import { C } from '../../ui/widgets/retro';
import type { GameMap } from '../../systems/world/map';
import { card } from '../steps/card';
import { call } from '../steps/control';
import type { Autopilot } from '../pilot/autopilot';
import type { Step, StepStatus } from '../engine/step';
import { Combat, type FightDef } from './combat';
import { Forage } from './forage';
import { isOpen } from '../../systems/combat';
import { clearWay, inLane, laneDir, laneSide, type Rush } from '../../systems/combat/cutOff';
import { spareFor, tollAllowed } from '../../systems/combat/toll';
import type { ActionMode } from '../../ui/touch/touchControls';
import type { StoryScene } from '../engine/storyScene';

/** The autopilot's fight: the foe to go for, the shield, a step out of a cut-off's lane. */
interface PilotFight {
  target: Point | null;
  guard: boolean;
  dodge: Point | null;
}

/**
 * The dream walk: Zampanò moves freely on the stage toward an objective. One configurable step
 * covers reach / collect / wonder hunt / stealth / chase / pace (nerve) / thirst / scramble / fire.
 */

export interface Pickup {
  at: string | Point;
  kind: 'shard' | 'marvel' | 'coin' | 'relic' | 'spot' | 'tear';
  /** Name shown when found (marvels: "MARVEL: THE DROMON"). */
  label?: string;
  /** Short line shown with the name. */
  text?: string;
  effects?: Effects;
  /** A thing lying there, drawn on the ground (a spot is otherwise only marked by a ring). */
  sprite?: SpriteKey;
  /** The sprite bobs like a token instead of lying still (the errands' things: easier to spot). */
  bob?: boolean;
  /** Seen close up when picked up (a detail drawing, with the name: ui/story/showcase.ts). */
  detail?: SpriteKey;
}

export interface PaceDef {
  /** Grid direction that counts as "forward" (default: start → goal). */
  forward?: Point;
  /** Extra nerve drain per second (shouting crowds, arrows...). */
  pressure?: number;
  /** Actors who, walking beside him, steady his nerve (each removes some pressure). */
  companions?: string[];
  /** The card when his nerve breaks (default: the line broke). */
  broken?: { title: string; text: string };
}

/** What the autopilot should do in a walk with a custom objective. */
export interface PilotHint {
  target?: Point;
  /** Press the action button now. */
  act?: boolean;
  /** Stay put at the target (listening, waiting). */
  hold?: boolean;
  /** Run there (RUN held), where the walk lets him run (7.3's charge at full speed). */
  run?: boolean;
}

export interface WalkState {
  time: number;
  collected: number;
  nerve: number;
  thirst: number;
  /** Free slots for scripts. */
  data: Record<string, unknown>;
  /** Set true from a script to finish the walk. */
  complete: boolean;
  /** Adds a pickup at runtime (e.g. shards falling from the Professor's sentences). */
  spawn: (p: Pickup) => void;
}

export interface WalkDef {
  objective: string;
  /** Action button label. */
  action?: string;
  /**
   * `hidden`: no ring and no arrow; he finds it by ear (a script makes the sounds). `top`: px a
   * tall goal stands above the ground, so its name goes over it, not across it (a `landmark` sets
   * it to EXIT_LANDMARK_TOP unless `top` is given).
   */
  goal?: {
    reach: string | Point;
    radius?: number;
    label?: string;
    hidden?: boolean;
    top?: number;
    /**
     * A visual, non-blocking threshold at this goal (core/assets/environmentLandmarks.ts: 1.1's ivy
     * gate, 3.4's gangplank...), placed when the walk starts if the script has not placed it yet
     * (`StoryScene.ensureExitLandmark`). Only for a real way through; completion is unchanged.
     */
    landmark?: { style: ExitLandmarkStyle; orientation?: ExitLandmarkOrientation };
  };
  pickups?: Pickup[];
  /** How many pickups finish the walk (default: all, when there is no reach goal). */
  need?: number;
  survive?: number;
  /** What happens when a sight cone fills or a hostile touches him. */
  caught?: 'restart' | ((ctx: StoryScene, w: WalkState) => Step[]);
  caughtText?: string;
  /** The caught card's second line with `caught: 'restart'` (default BACK TO WHERE YOU STARTED; followLeader's checkpoints). */
  caughtBack?: (ctx: StoryScene, w: WalkState) => string;
  onAction?: (ctx: StoryScene, w: WalkState) => void;
  onUpdate?: (ctx: StoryScene, w: WalkState, dt: number) => void;
  onPickup?: (ctx: StoryScene, p: Pickup, w: WalkState) => void;
  pace?: PaceDef;
  thirst?: { mirage: string; drain: number };
  scramble?: boolean;
  fire?: { from: string; spread: number; startAfter: (w: WalkState) => boolean };
  /** Movement speed multiplier (bogs, sand, armour). */
  speed?: number;
  /** Zampanò can't run (walking pace only). */
  noRun?: boolean;
  /** Passing near one of these moves the restart point there (long walks with chasers). */
  checkpoints?: Array<string | Point>;
  /**
   * Knocked down in a fight, he gets up where he fell instead of at the start (the errands' long
   * walks over a big stage: content/campaign/chapters/errand.ts). Caught or with his nerve broken,
   * he still goes back to the start: where he was caught, he would only be caught again.
   */
  restartHere?: boolean;
  /**
   * Once he is put back (caught, his nerve broken, knocked down): what else the walk sets back
   * (followLeader: the leader to where he started, so the one to follow is beside him again).
   */
  onReset?: (ctx: StoryScene, w: WalkState) => void;
  /** A count shown after the objective: `LOAVES` gives "... - LOAVES 3/12" (collected / needed). */
  counter?: string;
  /** Autopilot advice for objectives it cannot infer from goal and pickups. */
  pilot?: (ctx: StoryScene, w: WalkState, p: Autopilot) => PilotHint | null;
  /** A fight: these actors swing at him; he has hearts (story/walk/combat.ts). */
  fight?: FightDef;
  /**
   * The action button, BARK, SWORD or SHIELD, before it does what it does: true takes it over
   * (7.9: with a sack in his mouth he cannot bark).
   */
  onPerform?: (ctx: StoryScene, w: WalkState, mode: ActionMode) => boolean;
  /** After a bark or a sword swing that happened (not one still cooling down). */
  onBlow?: (ctx: StoryScene, w: WalkState, kind: 'bark' | 'sword') => void;
  /** Knocked down in the fight, once he is up again. */
  onKnockedDown?: (ctx: StoryScene, w: WalkState) => void;
  /** One more thing the walk waits for before it is done (7.9: every sack declared or got away). */
  doneWhen?: (ctx: StoryScene, w: WalkState) => boolean;
  /**
   * What the goal pointer shows instead of the walk's own (7.9: a runner, a sack, a post), with
   * its name; `ring`: the goal ring there too. Null: the walk's own.
   */
  pointer?: (ctx: StoryScene, w: WalkState) => { at: Point; label: string | null; ring?: boolean } | null;
  /**
   * Treats on the stage and, in the dream, the bullies who come for them (story/walk/forage.ts):
   * every walk lays them on its stage (the first walk there) unless this is false (7.3's ride; 8.4's
   * errand, whose treats are its things). His digestion goes on in every walk.
   */
  forage?: boolean;
  /** The piece of the knight's kit hidden on this walk's stage (a dream errand's: errand.ts). */
  kit?: KitId;
}

const PICKUP_SPRITE: Record<Pickup['kind'], SpriteKey | null> = {
  shard: 'shard',
  marvel: 'sparkle',
  coin: 'coin',
  relic: 'relic',
  spot: null,
  tear: 'tear',
};

class PickupEntity extends Entity {
  private t = Math.random() * 6;
  readonly sprite: Sprite | null;
  constructor(
    readonly def: Pickup,
    x: number,
    y: number,
  ) {
    super();
    const key = def.sprite ?? PICKUP_SPRITE[def.kind];
    this.lying = !!def.sprite && !def.bob;
    this.sprite = key ? new Sprite(textures.get(spriteName(key))) : null;
    if (this.sprite) {
      const sh = new Sprite(textures.get(spriteName('shadowSmall')));
      this.addChild(sh, this.sprite);
      if (def.kind === 'marvel') this.sprite.scale.set(2);
    }
    this.setPosition(x, y);
    this.cullBox = { x: -8, y: -24, w: 16, h: 26 };
    this.depthBias = -0.2;
  }
  /** A thing on the ground (sword, lamp...): it lies still instead of floating like a token. */
  private readonly lying: boolean;
  override update(dt: number): void {
    this.t += dt;
    if (this.sprite && this.lying) {
      this.sprite.y = 0;
      return;
    }
    if (this.sprite) {
      this.sprite.y = -6 - Math.round((Math.sin(this.t * 3) + 1) * 2);
      if (this.def.kind === 'marvel') this.sprite.alpha = 0.6 + 0.4 * Math.sin(this.t * 6);
    }
  }
}

/** Line of sight between two grid points (walls, solid tall props and bushes block it). */
export function lineOfSight(map: GameMap, ax: number, ay: number, bx: number, by: number): boolean {
  const d = Math.hypot(bx - ax, by - ay);
  const n = Math.ceil(d / 0.25);
  for (let k = 1; k < n; k++) {
    const x = ax + ((bx - ax) * k) / n;
    const y = ay + ((by - ay) * k) / n;
    const i = Math.floor(x);
    const j = Math.floor(y);
    if (map.isBlockedTile(i, j)) return false;
    const p = map.propAt(i, j);
    if (p && p.info.tall && (k < n - 2 || p.kind !== 'bush')) return false;
  }
  return true;
}

/** Can the actor see the point? (range, cone, line of sight; hiding in a bush works.) */
export function canSee(map: GameMap, a: Actor, x: number, y: number): boolean {
  if (!a.sight) return false;
  const dx = x - a.gx;
  const dy = y - a.gy;
  const d = Math.hypot(dx, dy);
  if (d > a.sight.range) return false;
  const cos = (dx * a.facing.x + dy * a.facing.y) / (d || 1);
  if (d > 0.8 && cos < Math.cos(a.sight.halfAngle)) return false;
  const here = map.propAt(Math.floor(x), Math.floor(y));
  if (here && here.kind === 'bush' && d > STORY.BUSH_HIDE) return false;
  return lineOfSight(map, a.gx, a.gy, x, y);
}

class WalkStep implements Step {
  readonly play = 'walk';
  private readonly w: WalkState = { time: 0, collected: 0, nerve: 1, thirst: 1, data: {}, complete: false, spawn: () => {} };
  private pickups: PickupEntity[] = [];
  private readonly deco = new Container();
  private readonly cones = new SightCones();
  /** OPTIONS > DIFFICULTY: how fast a sight cone that sees him fills (DifficultyLevel.ALERT_GAIN; set in start). */
  private alertGain = 1;
  private readonly ring = new GoalMarkers();
  private readonly arrow = new OffscreenArrow();
  private start0: Point = { x: 0, y: 0 };
  private goal: Point | null = null;
  /** Where the goal caption clears a tall landmark (explicit `top`, or the landmark contract). */
  private goalTop = 0;
  private forward: Point = { x: 0, y: -1 };
  private warnT = 0;
  private scrambleAngle = 0;
  private scrambleT = 0;
  private scrambleSettled = false;
  private mirage: Point | null = null;
  /** The burning tiles and their flames (in the deco, after the cones and the rings). */
  private readonly fire = new Flames();
  private fireT = 0;
  private fireOn = false;
  private passed = new Set<string>();
  private readonly combat: Combat;
  private resumed = false;
  /** Autopilot: for each foe's swing, whether it saw it coming (decided once per swing). */
  private readonly reacts = new Map<Actor, boolean>();
  /** Autopilot: for each cut-off whose lane it stands in, whether it saw it coming (once per run). */
  /**
   * Per cut-off run: did the pilot see it (skill), and which way out of the lane (null: stay put,
   * already beyond its reach; undefined: no way out, fight on as without it).
   */
  private readonly rushReacts = new Map<Actor, { seen: boolean; out: Point | null | undefined }>();
  /** Autopilot: for each dirty trick under way, whether it saw it coming (decided once per trick). */
  private readonly trickReacts = new Map<Actor, boolean>();
  /** Autopilot: whether it saw each toll under way (decided once per toll, by skill). */
  private readonly tollReacts = new Map<Actor, boolean>();
  /** The stage's treats, his digestion, the bullies at the treats, the kit (set in start). */
  private forage: Forage | null = null;

  constructor(private readonly def: WalkDef) {
    this.combat = new Combat(def.fight ?? null);
  }

  start(ctx: StoryScene): void {
    const world = ctx.world;
    if (!world) throw new Error('walk() needs a stage');
    this.start0 = { x: ctx.player.gx, y: ctx.player.gy };
    this.alertGain = DIFFICULTY.LEVELS[ctx.game.difficulty].ALERT_GAIN;
    this.goal = this.def.goal ? ctx.marker(this.def.goal.reach) : null;
    this.goalTop = this.def.goal?.top ?? 0;
    if (this.goal && this.def.goal?.landmark) {
      const top = ctx.ensureExitLandmark(this.def.goal.landmark, this.goal);
      if (this.def.goal.top === undefined) this.goalTop = top;
    }
    if (this.def.pace) {
      if (this.def.pace.forward) this.forward = this.def.pace.forward;
      else if (this.goal) {
        const dx = this.goal.x - this.start0.x;
        const dy = this.goal.y - this.start0.y;
        const l = Math.hypot(dx, dy) || 1;
        this.forward = { x: dx / l, y: dy / l };
      }
    }
    this.w.spawn = (p: Pickup) => {
      const at = ctx.marker(p.at);
      const e = new PickupEntity(p, at.x, at.y);
      this.pickups.push(e);
      world.addEntity(e);
    };
    for (const p of this.def.pickups ?? []) this.w.spawn(p);
    if (this.def.thirst) this.mirage = ctx.marker(this.def.thirst.mirage);
    world.decalLayer.addChild(this.deco);
    this.deco.addChild(this.cones, this.ring, this.fire);
    // Upright: on the curved world the flames stand on the dome instead of bending with it.
    world.addStanding(this.fire);
    // Just above the screen overlay (over the visor's bands), under the controls, the HUD, the
    // dialogue and the cards: a card or a line cutting in covers the pointer.
    ctx.uiLayer.addChildAt(this.arrow, ctx.uiLayer.getChildIndex(ctx.screenOverlay) + 1);
    ctx.hud.setObjective(this.objectiveText());
    ctx.player.speedMul = this.def.speed ?? 1;
    ctx.player.noRun = !!this.def.noRun || !!this.def.pace;
    // A dirty trick goes beside a store still wanted (none once the quota is met).
    this.combat.pickupSpots = () => (this.need > 0 && this.w.collected >= this.need ? [] : this.pickups.map((e) => ({ x: e.gx, y: e.gy })));
    // Bagnaskiz's toll takes only spare stores, never past TAKES, never a marvel, a spot or one with a text or effects.
    const tollable = (d: Pickup) => (d.kind === 'coin' || d.kind === 'relic') && !d.text && !d.effects;
    const spare = () => tollAllowed(spareFor(this.pickups.length, this.need, this.w.collected), this.combat.tollsTaken);
    const lying = (q: Point) => (e: PickupEntity) => Math.abs(e.gx - q.x) < 1e-6 && Math.abs(e.gy - q.y) < 1e-6;
    this.combat.tollStores = {
      spare: () => (spare() ? this.pickups.filter((e) => tollable(e.def)).map((e) => ({ x: e.gx, y: e.gy })) : []),
      lies: (q) => this.pickups.some(lying(q)),
      // Gone, not counted: no sound, no sparkle, no effects, no onPickup (the fight plays his).
      take: (q) => {
        if (!spare()) return false;
        const k = this.pickups.findIndex(lying(q));
        if (k < 0) return false;
        const [e] = this.pickups.splice(k, 1);
        world.removeEntity(e!);
        return true;
      },
    };
    this.combat.start(ctx);
    // The treats (laid by the stage's first walk), the kit piece; the bullies only in a free walk:
    // nobody watching him or chasing him to catch him (a fight's foes are fought, the bully barked
    // off), no nerve, no action of the scene's own on the buttons.
    const d = this.def;
    const free = !d.pace && !d.onAction && !d.onPerform && !d.caught && !d.noRun && !d.fire && !d.scramble && !d.thirst && d.survive === undefined;
    const watched = [...ctx.actors.values()].some((a) => a.sight || (a.hostile && !a.foe));
    this.forage = Forage.of(ctx);
    this.forage?.begin(ctx, {
      lay: d.forage !== false,
      goal: this.goal,
      things: this.pickups.map((e) => ({ x: e.gx, y: e.gy })),
      kit: d.kit,
      raiders: d.forage !== false && free && !watched && !ctx.player.mounted,
    });
    this.combat.onKnockedDown = () => {
      this.reset(ctx, true);
      this.combat.reset(ctx);
      this.def.onKnockedDown?.(ctx, this.w);
    };
    this.resume(ctx);
  }

  resume(ctx: StoryScene): void {
    // After a card or a line, the action button keeps the mode it had.
    ctx.setControls(true, this.def.action ?? 'BARK', !this.def.noRun && !this.def.pace, { own: !!this.def.onAction, fight: !!this.def.fight, keepMode: this.resumed });
    this.resumed = true;
    ctx.hud.setObjective(this.objectiveText());
  }

  /** How many pickups finish the walk (default: all, when there is no reach goal). */
  private get need(): number {
    return this.def.need ?? (this.goal ? 0 : (this.def.pickups?.length ?? 0));
  }

  /** The objective, and the count of what is gathered when the walk keeps one (`counter`). */
  private objectiveText(): string {
    const c = this.def.counter;
    return c ? `${this.def.objective} - ${c} ${Math.min(this.w.collected, this.need)}/${this.need}` : this.def.objective;
  }

  /**
   * The action button (in this mode), or BARK / SWORD / SHIELD directly. A scene whose own action
   * is a BARK (1.1's bucket echo, 2.1's shout in the helm) barks its own way from B and the
   * gestures too.
   */
  private perform(ctx: StoryScene, mode: ActionMode): void {
    if (this.def.onPerform?.(ctx, this.w, mode)) return;
    if (mode === 'scene') {
      if (this.def.onAction) this.def.onAction(ctx, this.w);
      else this.blow(ctx, 'bark', this.combat.bark(ctx));
    } else if (mode === 'bark') {
      if (this.def.onAction && (this.def.action ?? 'BARK') === 'BARK') this.def.onAction(ctx, this.w);
      else this.blow(ctx, 'bark', this.combat.bark(ctx));
    } else if (mode === 'sword') this.blow(ctx, 'sword', this.combat.strike(ctx));
    else this.combat.raiseShield(ctx);
  }

  /** A bark or a swing happened (`did`): the walk's `onBlow`. */
  private blow(ctx: StoryScene, kind: 'bark' | 'sword', did: boolean): void {
    if (!did) return;
    if (kind === 'bark') this.forage?.barked(ctx);
    this.def.onBlow?.(ctx, this.w, kind);
  }

  /**
   * Back to the start of the walk (caught, nerve broken), or, knocked down in a `restartHere` walk
   * (or at SQUIRE: DifficultyLevel.FORGIVE_KNOCKDOWN), up again where he fell.
   */
  private reset(ctx: StoryScene, fell = false): void {
    ctx.metrics.restarts++;
    if (!(fell && (this.def.restartHere || this.combat.forgivesKnockdown))) {
      ctx.player.setPosition(this.start0.x, this.start0.y);
      ctx.world!.snapCamera();
    }
    for (const a of ctx.actors.values()) a.alert = 0;
    this.w.nerve = 1;
    this.def.onReset?.(ctx, this.w);
  }

  update(dt: number, ctx: StoryScene): StepStatus {
    const world = ctx.world!;
    const map = world.map;
    const p = ctx.player;
    const input = ctx.game.input;
    const w = this.w;
    w.time += dt;

    // Movement intent (optionally scrambled).
    let mx = input.move.x;
    let my = input.move.y;
    if (this.def.scramble) this.updateScramble(dt, ctx);
    if (this.scrambleAngle) {
      const c = Math.cos(this.scrambleAngle);
      const s = Math.sin(this.scrambleAngle);
      [mx, my] = [mx * c - my * s, mx * s + my * c];
    }
    p.setIntent(mx, my, input.runHeld, input.moveAnalog);

    // The action button does what its mode says; Space always does the scene's own action;
    // B / U / I and the gestures go straight to BARK / SWORD / SHIELD.
    if (input.consume('switch')) ctx.cycleActionMode();
    if (input.consume('action')) this.perform(ctx, ctx.actionMode);
    if (input.consume('pee')) this.perform(ctx, 'scene');
    if (input.consume('bark')) this.perform(ctx, 'bark');
    if (input.consume('strike')) this.perform(ctx, 'sword');
    if (input.consume('guard')) this.perform(ctx, 'shield');
    this.combat.update(dt, ctx, input.guardHeld || (ctx.actionMode === 'shield' && input.actionHeld));

    // Pickups
    for (let k = this.pickups.length - 1; k >= 0; k--) {
      const e = this.pickups[k]!;
      if (Math.hypot(e.gx - p.gx, e.gy - p.gy) > STORY.PICKUP_RADIUS) continue;
      this.pickups.splice(k, 1);
      world.removeEntity(e);
      w.collected++;
      const d = e.def;
      ctx.game.audio.play(d.kind === 'marvel' ? 'star' : d.kind === 'coin' ? 'coin' : 'treat');
      if (d.effects) ctx.apply(d.effects);
      if (d.label) ctx.say(d.label, { x: e.gx, y: e.gy }, d.kind === 'marvel' ? C.yellow : C.cyan);
      if (d.detail) ctx.showcase.show(d.detail, d.label ?? '');
      const s = gridToScreen(e.gx, e.gy);
      ctx.particles.burst(s.x, s.y - 10, { count: 10, textures: ['sparkle', 'pixel'], colors: [0xffffff, 0xffe23a, 0x5ac8ff], speed: [30, 70], life: [0.4, 0.8], drag: 3 });
      // A treat gathered as a thing (8.4) is eaten all the same: his digestion.
      if (d.sprite === 'treat') this.forage?.ateThing(ctx);
      this.def.onPickup?.(ctx, d, w);
      if (this.def.counter) ctx.hud.setObjective(this.objectiveText());
      if (d.text) ctx.interrupt([card(d.label ?? '', d.text, { color: C.yellow, seconds: 3.2, dim: 0.35 })]);
    }

    // The treats lying on the stage, the digestion (no squat while his nerve is held), the bully, the kit.
    this.forage?.update(dt, ctx, !this.def.pace);

    for (const c of this.def.checkpoints ?? []) {
      const at = ctx.marker(c);
      const key = `${at.x},${at.y}`;
      if (this.passed.has(key) || Math.hypot(at.x - p.gx, at.y - p.gy) > 1.2) continue;
      this.passed.add(key);
      this.start0 = { x: at.x, y: at.y };
      ctx.notice('CHECKPOINT', C.green);
      ctx.game.audio.play('star');
    }
    this.updateDetection(dt, ctx);
    if (this.def.pace) this.updatePace(dt, ctx);
    if (this.def.thirst) this.updateThirst(dt, ctx);
    if (this.def.fire) this.updateFire(dt, ctx);
    this.def.onUpdate?.(ctx, w, dt);
    this.drawGoal(ctx);

    // Completion
    const need = this.need;
    const reached = !this.goal || Math.hypot(this.goal.x - p.gx, this.goal.y - p.gy) < (this.def.goal?.radius ?? STORY.GOAL_RADIUS);
    const survived = this.def.survive === undefined || w.time >= this.def.survive;
    const counted = need === 0 ? true : w.collected >= need;
    const fought = this.combat.won;
    const also = this.def.doneWhen?.(ctx, w) ?? true;
    // A fight with nothing else to do (a stand: `survive`) also ends when everyone has run.
    if (this.combat.active && !this.goal && need === 0 && this.combat.routed >= this.combat.foes.length && also) return 'done';
    if (w.complete || (reached && survived && counted && fought && also && (this.goal || need > 0 || this.def.survive !== undefined || this.combat.active))) return 'done';
    void map;
    return 'running';
  }

  private updateDetection(dt: number, ctx: StoryScene): void {
    const world = ctx.world!;
    const p = ctx.player;
    let caught = false;
    this.cones.clear();
    for (const a of ctx.actors.values()) {
      // Fighters (story/walk/combat.ts) swing instead of catching him.
      if (a.hostile && !a.foe && Math.hypot(a.gx - p.gx, a.gy - p.gy) < STORY.HOSTILE_TOUCH) caught = true;
      if (!a.sight) continue;
      const seen = canSee(world.map, a, p.gx, p.gy);
      a.alert = Math.max(0, Math.min(1, a.alert + (seen ? dt * STORY.ALERT_GAIN * this.alertGain : -dt * STORY.ALERT_DECAY)));
      if (a.alert >= 1) caught = true;
      this.cones.drawCone(a);
    }
    if (caught && this.def.caught) {
      const text = this.def.caughtText ?? 'SPOTTED!';
      ctx.game.audio.play('hurt');
      ctx.shake(3);
      for (const a of ctx.actors.values()) a.alert = 0;
      ctx.metrics.caught++;
      if (this.def.caught === 'restart') {
        const back = this.def.caughtBack?.(ctx, this.w) ?? 'BACK TO WHERE YOU STARTED';
        ctx.interrupt([card(text, back, { color: C.red, seconds: 1.6 }), call(() => this.reset(ctx))]);
      } else ctx.interrupt(this.def.caught(ctx, this.w));
    }
  }

  private updatePace(dt: number, ctx: StoryScene): void {
    const p = ctx.player;
    const w = this.w;
    const input = ctx.game.input;
    const mag = Math.hypot(input.move.x, input.move.y);
    const v = Math.hypot(p.vx, p.vy);
    const fwd = v > 0.2 ? (p.vx * this.forward.x + p.vy * this.forward.y) / v : 0;
    const P = STORY.PACE;
    let delta: number = P.GAIN;
    let warn: string | null = null;
    if (mag >= P.CHARGE_MAG) {
      delta = P.CHARGE;
      warn = 'DO NOT CHARGE!';
    } else if (v > 0.3 && fwd < P.BACK_DOT) {
      delta = P.TURN_BACK;
      warn = 'DO NOT TURN BACK!';
    } else if (v < P.STILL_SPEED) {
      delta = P.STILL;
      warn = 'KEEP THE PACE';
    }
    // Only companions who fell in (following him) steady his nerve, not bystanders on the path.
    const beside = (this.def.pace!.companions ?? []).filter((n) => {
      const a = ctx.actors.get(n);
      return a && a.behavior.kind === 'follow' && a.behavior.target === p && Math.hypot(a.gx - p.gx, a.gy - p.gy) < STORY.PACE.COMPANION_RANGE;
    }).length;
    delta -= Math.max(0, (this.def.pace!.pressure ?? 0) - beside * P.COMPANION_RELIEF);
    if (delta < 0 && unshakeable(ctx.state)) delta *= P.UNSHAKEABLE;
    w.nerve = Math.max(0, Math.min(1, w.nerve + delta * dt));
    this.warnT -= dt;
    if (warn && this.warnT <= 0) {
      this.warnT = P.WARN_EVERY;
      ctx.notice(warn, C.orange);
    }
    ctx.hud.setMode({ label: unshakeable(ctx.state) ? 'NERVE (UNSHAKEABLE)' : 'NERVE', value: w.nerve, color: 0xff7a1f });
    if (w.nerve <= 0) {
      ctx.metrics.nerveBroken++;
      const b = this.def.pace!.broken ?? { title: 'THE LINE BROKE', text: 'HOLD THE PACE: NO CHARGE, NO TURNING BACK' };
      ctx.interrupt([card(b.title, b.text, { color: C.red, seconds: 2.2 }), call(() => this.reset(ctx))]);
    }
  }

  private updateThirst(dt: number, ctx: StoryScene): void {
    const t = this.def.thirst!;
    const w = this.w;
    const p = ctx.player;
    w.thirst = Math.max(0, w.thirst - t.drain * dt);
    const T = STORY.THIRST;
    p.speedMul = (this.def.speed ?? 1) * (T.MIN_SPEED + (1 - T.MIN_SPEED) * w.thirst);
    ctx.hud.setMode({ label: 'THIRST', value: w.thirst, color: 0x5ac8ff });
    const m = this.mirage!;
    // The lake is always one hill away.
    if (Math.hypot(m.x - p.gx, m.y - p.gy) < T.MIRAGE_NEAR) {
      const dir = this.goal ? { x: this.goal.x - m.x, y: this.goal.y - m.y } : { x: -1, y: -1 };
      const l = Math.hypot(dir.x, dir.y) || 1;
      m.x += (dir.x / l) * T.MIRAGE_JUMP;
      m.y += (dir.y / l) * T.MIRAGE_JUMP;
      ctx.notice('THE LAKE MOVED', C.cyan);
    }
  }

  private updateScramble(dt: number, ctx: StoryScene): void {
    if (this.scrambleSettled) return;
    const p = ctx.player;
    if (this.goal) {
      const total = Math.hypot(this.goal.x - this.start0.x, this.goal.y - this.start0.y) || 1;
      const left = Math.hypot(this.goal.x - p.gx, this.goal.y - p.gy);
      if (left / total < STORY.SCRAMBLE.SETTLE_AT) {
        this.scrambleSettled = true;
        this.scrambleAngle = 0;
        ctx.notice('THE CONTROLS SETTLE', C.green);
        return;
      }
    }
    this.scrambleT -= dt;
    if (this.scrambleT <= 0) {
      this.scrambleT = STORY.SCRAMBLE.EVERY;
      const options = [Math.PI / 2, Math.PI, -Math.PI / 2, Math.PI * 0.75];
      this.scrambleAngle = options[Math.floor(Math.random() * options.length)]!;
      ctx.notice('THE CONTROLS SCRAMBLE', '#b070ff');
      ctx.game.audio.play('glitch');
    }
  }

  private updateFire(dt: number, ctx: StoryScene): void {
    const f = this.def.fire!;
    const world = ctx.world!;
    const map = world.map;
    if (!this.fireOn) {
      if (!f.startAfter(this.w)) return;
      this.fireOn = true;
      const at = ctx.marker(f.from);
      this.ignite(ctx, Math.floor(at.x), Math.floor(at.y));
      ctx.interrupt([card('FIRE!', 'A FIRE EATS A GREAT PART OF THE CITY. RUN!', { color: C.orange, seconds: 2 })]);
      ctx.game.audio.play('siren');
      return;
    }
    this.fireT -= dt;
    if (this.fireT <= 0) {
      this.fireT = f.spread;
      const burning = [...this.fire.keys()];
      for (let n = 0; n < STORY.FIRE.PER_TICK && burning.length; n++) {
        const k = burning[Math.floor(Math.random() * burning.length)]!;
        const i = k % map.width;
        const j = (k - i) / map.width;
        const [di, dj] = [
          [1, 0],
          [-1, 0],
          [0, 1],
          [0, -1],
        ][Math.floor(Math.random() * 4)]!;
        this.ignite(ctx, i + di!, j + dj!);
      }
    }
    // The frame (0-2) from the time and the flame's screen x (Flames.animate).
    this.fire.animate(ctx.time);
    const p = ctx.player;
    const here = map.index(Math.floor(p.gx), Math.floor(p.gy));
    if (this.fire.has(here) && p.state !== 'hurt') {
      p.knockback(this.start0.x - p.gx, this.start0.y - p.gy, STORY.FIRE.KNOCKBACK);
      p.startAction('hurt', STORY.FIRE.HURT_TIME);
      ctx.notice('HOT!', C.red);
      ctx.game.audio.play('hurt');
    }
  }

  private ignite(ctx: StoryScene, i: number, j: number): void {
    const map = ctx.world!.map;
    if (!map.isWalkable(i, j)) return;
    if (this.goal && Math.floor(this.goal.x) === i && Math.floor(this.goal.y) === j) return;
    const k = map.index(i, j);
    if (this.fire.has(k)) return;
    this.fire.light(k, i, j);
  }

  private drawGoal(ctx: StoryScene): void {
    const r = this.ring;
    r.clear();
    this.arrow.clear();
    const p = ctx.player;
    const targets: Point[] = [];
    if (this.goal && !this.def.goal?.hidden) targets.push(this.goal);
    if (this.mirage) r.drawMirage(this.mirage, ctx.time);
    let nearest: PickupEntity | null = null;
    let foe: Actor | null = null;
    const gathered = this.need > 0 && this.w.collected >= this.need;
    // The scene's own pointer (7.9's sacks) comes first.
    const own = this.def.pointer?.(ctx, this.w) ?? null;
    if (own) targets.splice(0, targets.length, own.at);
    else if (!targets.length && !this.goal && this.pickups.length && !gathered) {
      // Point to the nearest pickup.
      let best = this.pickups[0]!;
      for (const e of this.pickups) if (Math.hypot(e.gx - p.gx, e.gy - p.gy) < Math.hypot(best.gx - p.gx, best.gy - p.gy)) best = e;
      nearest = best;
      targets.push({ x: best.gx, y: best.gy });
    } else if (!targets.length && !this.goal && this.combat.active && !this.combat.won && gathered) {
      // Everything gathered (an errand), and a foe still standing somewhere: point to the nearest
      // one. A fight with nothing to gather (an arena) has no pointer: the foes are in view.
      foe = this.combat.nearestStanding(p.gx, p.gy);
      if (foe) targets.push({ x: foe.gx, y: foe.gy });
    }
    // Spots (a person to hear, a horse to feed, an empty berth, a thing to pick up): a ring on
    // the ground, so the place is always visible.
    for (const e of this.pickups) {
      if (e.def.kind !== 'spot') continue;
      r.drawSpot(e, ctx.time);
    }
    // The pointer's name: the goal's, or the nearest spot's or shard's (never a marvel's or a
    // coin's: finding those is the hunt).
    const kind = nearest?.def.kind;
    this.arrow.setCaption(own ? own.label : this.goal && !this.def.goal?.hidden ? (this.def.goal?.label ?? null) : kind === 'spot' || kind === 'shard' ? (nearest!.def.label ?? null) : foe ? 'STILL STANDING' : null);
    // Under the visor a target in view can still be behind a band (the slit as last drawn).
    const view = ctx.screenOverlay.slit;
    const slit = ctx.visor > 0.01 && view.bottom > view.top ? view : null;
    for (const t of targets) {
      const s = gridToScreen(t.x, t.y);
      if (t === this.goal || (own?.ring && t === own.at)) r.drawGoalRing(s, ctx.time);
      // Edge arrow when the target is off-screen or behind a band; its name.
      const near = Math.hypot(t.x - p.gx, t.y - p.gy) < STORY.GOAL_POINTER.CAPTION_NEAR;
      // Where the target is shown: lower in the curved world (no change while flat).
      const shown = { x: s.x, y: s.y + ctx.world!.curve.dropAt(s.x, s.y) };
      this.arrow.pointAt(shown, ctx.world!.camera, ctx.w, ctx.h, slit, near, t === this.goal && !own ? this.goalTop : 0, ctx.hud.bottom);
    }
  }

  /** Autopilot: reach pickups and the goal, keep out of sight, away from hostiles and fire. */
  pilot(_dt: number, ctx: StoryScene, pl: Autopilot): void {
    const world = ctx.world;
    if (!world) return;
    const hint = this.def.pilot?.(ctx, this.w, pl) ?? null;
    // Space: the scene's own action, whatever mode the action button is in.
    if (hint?.act) pl.every(ctx, 'walk-act', 0.35, 'pee');
    const fight = this.combat.active ? this.pilotFight(ctx, pl) : { target: null, guard: false, dodge: null };
    const forage = this.pilotForage(ctx, pl, hint, fight);
    if (forage.bark) pl.every(ctx, 'forage-bark', STORY.PILOT.FORAGE.BARK_EVERY, 'bark');
    this.pilotMove(ctx, pl, hint, fight, forage.target);
    // After the movement (which sets the override): the shield.
    if (fight.guard && ctx.game.input.override) ctx.game.input.override.guard = true;
  }

  /**
   * Autopilot: the treats, the bully at them, the hiding place, a knight's scent (story/walk/forage.ts),
   * only when nothing presses: no dodge, no target of the scene's or the fight's, no nerve to hold,
   * nobody watching him or chasing him to catch him (the fight's foes it routes first: `fight.target`).
   */
  private pilotForage(ctx: StoryScene, pl: Autopilot, hint: PilotHint | null, fight: PilotFight): { target: Point | null; bark: boolean } {
    const none = { target: null, bark: false };
    // Nothing more pressing: no nerve to hold, no blow to dodge, no foe or target of the scene's, no fire about him.
    if (!this.forage || this.def.pace || this.fireOn || fight.dodge || fight.target || hint?.target || hint?.hold) return none;
    for (const a of ctx.actors.values()) if (a.sight || (a.hostile && !a.foe)) return none;
    return this.forage.pilotAdvice(ctx, pl);
  }

  private pilotMove(ctx: StoryScene, pl: Autopilot, hint: PilotHint | null, fight: PilotFight, forage: Point | null): void {
    const world = ctx.world!;
    const p = ctx.player;
    // Out of a cut-off's lane first, then what the scene or the fight wants, then a treat on the way.
    let target: Point | null = fight.dodge ?? hint?.target ?? fight.target ?? forage;
    if (!target && this.pickups.length) {
      let best = this.pickups[0]!;
      for (const e of this.pickups) if (Math.hypot(e.gx - p.gx, e.gy - p.gy) < Math.hypot(best.gx - p.gx, best.gy - p.gy)) best = e;
      target = { x: best.gx, y: best.gy };
    }
    if (!target && this.goal) target = this.goal;
    if (!target) return;
    if (hint?.hold && Math.hypot(target.x - p.gx, target.y - p.gy) < 0.6) return;
    const map = world.map;
    const guards = [...ctx.actors.values()].filter((a) => a.sight);
    // Foes he is going for are not obstacles.
    const hostiles = [...ctx.actors.values()].filter((a) => a.hostile && !(fight.target && a.foe));
    const fire = this.fire;
    const D = STORY.PILOT.DANGER;
    // Round a dirty trick's piles (a finite cost: a store beside one is still worth the way).
    const piles = this.combat.pileSpots;
    const TR = COMBAT.TRICK;
    const danger = (i: number, j: number): number => {
      if (fire.has(map.index(i, j))) return Infinity;
      let d = 0;
      for (const n of [map.index(i + 1, j), map.index(i - 1, j), map.index(i, j + 1), map.index(i, j - 1)]) if (fire.has(n)) d += D.NEAR_FIRE;
      for (const h of hostiles) {
        const r = Math.hypot(h.gx - (i + 0.5), h.gy - (j + 0.5));
        if (r < D.HOSTILE_RADIUS) d += (D.HOSTILE_RADIUS - r) * D.HOSTILE_COST;
      }
      for (const g of guards) if (canSee(map, g, i + 0.5, j + 0.5)) d += D.SEEN;
      for (const q of piles) if (Math.hypot(q.x - (i + 0.5), q.y - (j + 0.5)) < TR.PILOT_CLEAR) d += TR.PILOT_COST;
      return d;
    };
    const run = !this.def.pace && !this.def.noRun && !fight.guard && (fight.dodge !== null || hostiles.length > 0 || this.fireOn || !!hint?.run);
    const arrive = fight.dodge ? 0.3 : hint?.hold ? 0.5 : fight.target ? COMBAT.PILOT.CLOSE : 0.3;
    pl.navigate(ctx, target, { run, danger, scramble: this.scrambleAngle, cautious: guards.length > 0, arrive });
  }

  /**
   * Autopilot in a fight: go for the nearest foe while some still have to be routed, swing (or
   * bark) when one is in reach, and raise the shield when a swing is coming (if it saw it: skill).
   */
  private pilotFight(ctx: StoryScene, pl: Autopilot): PilotFight {
    const p = ctx.player;
    const c = this.combat;
    const knight = ctx.knighted;
    const active = c.foes.filter((a) => a.foe && !a.foe.routed);
    let nearest: Actor | null = null;
    let nd = Infinity;
    for (const a of active) {
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      if (d < nd) {
        nd = d;
        nearest = a;
      }
    }
    let guard = false;
    for (const a of active) {
      const f = a.foe!;
      if (f.windup <= 0) {
        this.reacts.delete(a);
        continue;
      }
      if (!this.reacts.has(a)) this.reacts.set(a, pl.random() < COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill));
      if (knight && this.reacts.get(a) && Math.hypot(a.gx - p.gx, a.gy - p.gy) < COMBAT.FOE.REACH + 0.4) guard = true;
    }
    // A cut-off whose lane he stands in (if it saw it: skill): a knight raises the shield (the
    // run breaks on it, an opening); without one, a step out of the lane.
    let dodge: Point | null = null;
    const CO = COMBAT.CUT_OFF;
    for (const a of active) {
      const r = a.foe!.rush;
      if (!r || (r.phase !== 'windup' && r.phase !== 'run')) {
        this.rushReacts.delete(a);
        continue;
      }
      if (r.landed || !inLane(r, p.gx, p.gy, { x: a.gx, y: a.gy }, CO.PILOT_MARGIN)) continue;
      let react = this.rushReacts.get(a);
      if (!react) {
        const seen = pl.random() < COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill);
        react = { seen, out: seen && !knight ? this.dodgeSide(ctx, r) : null };
        this.rushReacts.set(a, react);
      }
      if (!react.seen) continue;
      if (knight) {
        guard = true;
        continue;
      }
      if (!dodge && react.out !== undefined) dodge = (react.out && this.dodgeTarget(ctx, r, react.out)) ?? { x: p.gx, y: p.gy };
    }
    // A dirty trick under way (if it saw it: skill): go for the trickster and bark or strike
    // before he has squatted. Decided once per trick: the dice are thrown only while one is on.
    for (const a of active) {
      const k = a.foe!.trick;
      if (!k || k.phase === 'ready') {
        this.trickReacts.delete(a);
        continue;
      }
      if (!this.trickReacts.has(a)) this.trickReacts.set(a, pl.random() < COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill));
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      if (this.trickReacts.get(a) && d < COMBAT.TRICK.PILOT_RANGE && nearest !== a) {
        nearest = a;
        nd = d;
        break;
      }
    }
    // Bagnaskiz's toll under way (if it saw it: skill): go for him and bark or strike before the
    // take is over. Decided once per toll: the dice are thrown only while one is on.
    for (const a of active) {
      const k = a.foe!.toll;
      if (!k || k.phase === 'ready') {
        this.tollReacts.delete(a);
        continue;
      }
      if (!this.tollReacts.has(a)) this.tollReacts.set(a, pl.random() < COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill));
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      if (this.tollReacts.get(a) && d < COMBAT.TOLL.PILOT_RANGE && nearest !== a) {
        nearest = a;
        nd = d;
        break;
      }
    }
    if (nearest && !guard) {
      const reach = knight ? COMBAT.SWORD.RANGE * 0.9 : COMBAT.BARK.RADIUS * 0.8;
      // Against a foe who parries, strike only when he is open.
      const open = !this.def.fight?.parry || isOpen(nearest.foe!);
      if (nd <= reach && (!knight || open)) pl.every(ctx, 'fight-hit', COMBAT.PILOT.STRIKE_EVERY, knight ? 'strike' : 'bark');
    }
    const chasing = c.routed < c.need && nearest !== null;
    return { target: chasing ? { x: nearest!.gx, y: nearest!.gy } : null, guard, dodge };
  }

  /**
   * Autopilot: which way out of a cut-off's lane, chosen once per run: his own side if there is
   * ground for it, else (only if he stands where the run would reach him) across the lane. Null:
   * stay put (he is already beyond its reach, in the pilot's margin); undefined: no way out, and
   * he is in reach: fight on as without the cut-off.
   */
  private dodgeSide(ctx: StoryScene, r: Rush): Point | null | undefined {
    const p = ctx.player;
    const own = laneSide(r.lane, p.gx, p.gy);
    if (this.dodgeTarget(ctx, r, own) !== null) return own;
    const off = Math.abs((p.gx - r.lane.from.x) * own.x + (p.gy - r.lane.from.y) * own.y);
    if (off > COMBAT.CUT_OFF.CONTACT) return null;
    const other = { x: -own.x, y: -own.y };
    return this.dodgeTarget(ctx, r, other) !== null ? other : undefined;
  }

  /**
   * Where to step out of a cut-off's lane on side `out` (a unit vector across it): out from the
   * lane's line, as far as PILOT_DODGE past its edge if the ground allows, else less (never a spot
   * he is already beyond), and only a spot he can walk to straight (no wall between); null: no
   * clear spot that way.
   */
  private dodgeTarget(ctx: StoryScene, r: Rush, out: Point): Point | null {
    const p = ctx.player;
    const CO = COMBAT.CUT_OFF;
    const u = laneDir(r.lane);
    const along = (p.gx - r.lane.from.x) * u.x + (p.gy - r.lane.from.y) * u.y;
    const foot = { x: r.lane.from.x + u.x * along, y: r.lane.from.y + u.y * along };
    const off = (p.gx - foot.x) * out.x + (p.gy - foot.y) * out.y;
    for (const k of [1, 0.6, 0.3]) {
      const d = CO.CONTACT + CO.BODY + CO.PILOT_DODGE * k;
      if (d <= off) break;
      const q = { x: foot.x + out.x * d, y: foot.y + out.y * d };
      if (clearWay(ctx.world!.map, { x: p.gx, y: p.gy }, q)) return q;
    }
    return null;
  }

  stop(ctx: StoryScene): void {
    this.forage?.end(ctx);
    this.combat.stop(ctx);
    ctx.setControls(false);
    ctx.hud.setMode(null);
    ctx.player.speedMul = 1;
    ctx.player.noRun = false;
    for (const e of this.pickups) ctx.world?.removeEntity(e);
    this.pickups = [];
    ctx.world?.removeStanding(this.fire);
    this.deco.destroy({ children: true });
    this.arrow.destroy();
  }
}

export function walk(def: WalkDef): Step {
  return new WalkStep(def);
}
