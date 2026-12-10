import { Container } from 'pixi.js';
import { DIGESTION, FX, STORY, TREAT } from '../../config';
import { gridToScreen } from '../../core/math/projection';
import { hash2, Rng } from '../../core/util/rng';
import type { World } from '../../core/stage/world';
import type { Actor, Point } from '../../entities/actor';
import { DigestionBubble } from '../../entities/effects/digestionBubble';
import { poopFx, treatFx } from '../../entities/effects/forageFx';
import { HideMarker } from '../../entities/effects/hideMarker';
import { dropPile, HiddenItem, type PoopPile, Treat } from '../../entities/items';
import { findPiece, hasPiece, KIT_IDS, kitComplete, kitPiece, type KitId } from '../../systems/campaign/kit';
import { clearWay } from '../../systems/combat/cutOff';
import { nearestHideSpot } from '../../systems/greenZone/hideSpot';
import { placeTreats } from '../../systems/greenZone/placement';
import { Digestion, poopOffset } from '../../systems/player/needs';
import { forageSeed, kitHideout, raiderTarget, reachableTiles, treatCount } from '../../systems/story/forage';
import { speakerOf } from '../../ui/story/speakers';
import { C } from '../../ui/widgets/retro';
import type { StoryScene } from '../engine/storyScene';
import type { Autopilot } from '../pilot/autopilot';
import { mouthFull } from '../steps/carry';

/** A bully at the treats, as the level's data names him (content/campaign/types.ts RaiderDef). */
type RaiderDef = NonNullable<StoryScene['chapter']['raiders']>[number];

/** What a walk tells the forage when it starts (story/walk/walkStep.ts). */
export interface ForageWalk {
  /** The walk lays the treats on its stage if no walk has yet (false: 7.3's ride, 8.4's errand). */
  lay: boolean;
  /** The walk's goal: no treat is laid within TREAT.ROUTE_END_GAP of it. */
  goal: Point | null;
  /** Where the walk's things lie: no treat within STORY.FORAGE.PICKUP_CLEAR of one. */
  things: readonly Point[];
  /** The piece of the knight's kit this walk's stage hides (a dream errand's). */
  kit?: KitId;
  /** Bullies in costume may come for the treats in this walk (the level names them). */
  raiders: boolean;
}

/** A bully in costume at the treats (an actor of the scene while he is on the stage). */
interface Raider {
  def: RaiderDef;
  actor: Actor;
  /** Where he came in: he runs back there when he is barked off. */
  home: Point;
  target: Treat | null;
  /** The nearest he has been to his target, and the seconds since he got nearer. */
  best: number;
  held: number;
  /** Treats he gave up on (he could not get nearer). */
  skip: Set<Treat>;
  barks: number;
  jeer: number;
  line: number;
  /** Barked off: seconds he has been running. */
  fled: number | null;
}

/** The scene's forage layer, for the stage it is on now (made again when the stage changes). */
const layers = new WeakMap<StoryScene, Forage>();
/** What a stage the scene has left holds (by map key): a stage visited again is as he left it. */
interface LeftStage {
  laid: boolean;
  treats: Array<{ x: number; y: number; phase: number }>;
  piles: Array<{ x: number; y: number; age: number }>;
}
const left = new WeakMap<StoryScene, Map<string, LeftStage>>();
/** Scenes where the hiding tip has been shown (once a scene). */
const hideTipped = new WeakSet<StoryScene>();

const RAIDER_NAME = 'forage-raider';

/**
 * The dog's foraging in the story's walks: treats stay the collectible in the dream too (a dog
 * dreaming of food). One layer per stage of a scene, made by the first walk on it and kept for the
 * walks after, and for the stage visited again in the same scene (a treat eaten stays eaten; his
 * piles stay where they fell):
 * - the treats, laid as the Green Zone lays them (systems/greenZone/placement.ts) from where that
 *   first walk starts, as many for the ground he can reach (systems/story/forage.ts treatCount),
 *   eaten as he eats them there (TREAT: radius, eat clip, hop);
 * - the Green Zone's digestion (systems/player/needs.ts): a warning, the hiding place pulsing (a
 *   bush or tall grass, where a stage has some), the squat and the pile, with its stain. The meter
 *   goes on from scene to scene (CampaignState.belly); no hunger, no pee, no score;
 * - in the dream, the bullies in costume (ChapterDef.raiders) coming for the treats one at a
 *   time: bark them off (STORY.RAIDER);
 * - an errand's piece of the knight's kit (systems/campaign/kit.ts), hidden off the beaten track
 *   and found by the nose (STORY.KIT).
 * WalkStep drives it: `begin` when a walk starts, `update` every step, `barked`, `end`.
 */
export class Forage {
  private readonly treats: Treat[] = [];
  private readonly piles: PoopPile[] = [];
  private readonly digestion = new Digestion();
  /** The bubble and the hiding rings, in the scene's fx layer (over the props and characters). */
  private readonly fx = new Container();
  private readonly bubble = new DigestionBubble();
  private readonly hideMarker = new HideMarker();
  private hideSpot: Point | null = null;
  private laid = false;
  private walk: ForageWalk | null = null;
  private kit: { id: KitId; item: HiddenItem; scented: boolean; follow: boolean | null; chase: number } | null = null;
  private raider: Raider | null = null;
  /** Seconds before the next bully comes (Infinity: none in this walk). */
  private raidIn = Infinity;
  private raids = 0;
  private readonly seed: number;
  private readonly rng: Rng;
  private readonly mapKey: string;
  private wispT = 0;

  /** The scene's layer for its stage now, made if there is none yet (null without a stage). */
  static of(ctx: StoryScene): Forage | null {
    const world = ctx.world;
    if (!world) return null;
    let f = layers.get(ctx);
    if (f && f.world !== world) {
      f.leave(ctx);
      f = undefined;
    }
    if (!f) {
      f = new Forage(ctx, world);
      layers.set(ctx, f);
    }
    return f;
  }

  /** The scene's layer for its stage now, if a walk made one. */
  static peek(ctx: StoryScene): Forage | null {
    const f = layers.get(ctx);
    return f && f.world === ctx.world ? f : null;
  }

  private constructor(
    ctx: StoryScene,
    private readonly world: World,
  ) {
    this.mapKey = ctx.mapKey ?? '';
    this.seed = forageSeed(ctx.sub.id, this.mapKey);
    this.rng = new Rng(this.seed ^ 0x5eed);
    this.digestion.meter = ctx.state.belly.digestion;
    // A stage the scene comes back to: what was left on it, nothing laid again.
    const was = left.get(ctx)?.get(this.mapKey);
    if (was) {
      this.laid = was.laid;
      for (const q of was.treats) this.addTreat(q.x, q.y, q.phase);
      for (const q of was.piles) {
        // Its stain spreads on from where it had got to (the next tick stamps it at that size).
        const pile = dropPile(world, q.x, q.y);
        pile.age = q.age;
        this.piles.push(pile);
      }
    }
    this.bubble.ground = world.curve;
    this.hideMarker.ground = world.curve;
    this.fx.addChild(this.hideMarker, this.bubble);
    this.fx.visible = false;
    ctx.worldFx.addChild(this.fx);
  }

  /** The digestion warning: seconds left, 0 when the poop is due, -1 when there is none. */
  get warning(): number {
    return this.digestion.warning ? this.digestion.warningLeft : this.digestion.due ? 0 : -1;
  }

  /** A walk starts on this stage: the treats laid (the first walk) or cleared off its things, its kit piece hidden. */
  begin(ctx: StoryScene, walk: ForageWalk): void {
    this.walk = walk;
    if (!this.laid && walk.lay) {
      this.laid = true;
      this.lay(ctx, walk);
    } else this.clearAround(walk);
    if (walk.kit) this.hideKit(ctx, walk);
    this.raidIn = walk.raiders && this.raiderDefs(ctx).length ? STORY.RAIDER.AFTER : Infinity;
    this.fx.visible = true;
  }

  /** The walk is over: the bully goes, the bubble and the rings with him; the treats and piles stay. */
  end(ctx: StoryScene): void {
    this.walk = null;
    if (this.raider) ctx.removeActor(RAIDER_NAME);
    this.raider = null;
    this.raidIn = Infinity;
    this.fx.visible = false;
  }

  /**
   * One step of a walk. `squat`: the walk lets the warning run and him squat (not while his nerve
   * is held, a pace walk).
   */
  update(dt: number, ctx: StoryScene, squat: boolean): void {
    const p = ctx.player;
    const map = this.world.map;
    // On horseback, or with a sack in his mouth (7.9), he cannot eat, nor squat.
    const busy = p.mounted || mouthFull(ctx);
    if (!busy) {
      for (let k = this.treats.length - 1; k >= 0; k--) {
        const t = this.treats[k]!;
        if (Math.hypot(t.gx - p.gx, t.gy - p.gy) > TREAT.PICKUP_RADIUS) continue;
        this.removeTreat(t);
        ctx.game.audio.play('treat');
        treatFx(ctx.popups, ctx.particles, t.gx, t.gy);
        this.digest(ctx);
      }
    }
    // As in the Green Zone: the warning waits while he cannot move, and the poop comes when he is free.
    const can = squat && !busy;
    // A warning the last stage or scene left running (only the meter is kept) starts again, once
    // he can squat (not on horseback, nor in a walk that holds his nerve).
    if (can && p.controllable && this.digestion.resume() === 'warning') this.warned(ctx);
    this.digestion.update(can && p.controllable ? dt : 0);
    if (this.digestion.due && can && p.state === 'free') this.poop(ctx);
    for (let k = this.piles.length - 1; k >= 0; k--) {
      const pile = this.piles[k]!;
      if (pile.step(dt, map)) continue;
      this.piles.splice(k, 1);
      this.world.removeEntity(pile);
    }
    this.updateRaider(dt, ctx);
    this.updateKit(dt, ctx);
    this.hideMarker.update(dt, this.hideSpot, this.warning > 0);
    this.bubble.update(this.warning, p, ctx.time);
  }

  /**
   * A treat he ate as one of a walk's things (8.4's errand gathers them): the digestion and the
   * count, as for one lying on the stage (the walk plays its own sound and sparkle).
   */
  ateThing(ctx: StoryScene): void {
    this.digest(ctx);
  }

  /** A bark happened (BARK, or the action button barking): a bully near enough counts it. */
  barked(ctx: StoryScene): void {
    const r = this.raider;
    if (!r || r.fled !== null) return;
    const a = r.actor;
    const p = ctx.player;
    if (Math.hypot(a.gx - p.gx, a.gy - p.gy) > STORY.RAIDER.BARK_RADIUS) return;
    r.barks++;
    a.emote('hurt', 0.4);
    if (r.barks < STORY.RAIDER.BARKS) return;
    // Off he runs, back where he came from; the treats are his no more.
    r.fled = 0;
    r.target = null;
    a.setBehavior({ kind: 'goto', to: r.home, speed: STORY.RAIDER.FLEE_SPEED, run: true });
    ctx.sayOver(a, 'YELP!', speakerOf(r.def.speaker).color);
    ctx.game.audio.play('flee');
    ctx.state.belly.shooed++;
    ctx.notice(`${speakerOf(r.def.speaker).name} RUNS OFF!`, C.green);
  }

  /**
   * The autopilot, when the walk asks nothing more pressing: where to go (a bully at the treats,
   * the hiding place in a warning, a knight's scent it chose to follow, a treat within reach), and
   * whether to bark (a bully within BARK_REACH). Only places he can walk to straight.
   */
  pilotAdvice(ctx: StoryScene, pl: Autopilot): { target: Point | null; bark: boolean } {
    const F = STORY.PILOT.FORAGE;
    const p = ctx.player;
    const map = this.world.map;
    const here = { x: p.gx, y: p.gy };
    const straight = (q: Point) => clearWay(map, here, q);
    const r = this.raider;
    if (r && r.fled === null) {
      const a = r.actor;
      const at = { x: a.gx, y: a.gy };
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      if (d <= F.BARK_REACH) return { target: null, bark: true };
      if (d <= F.BARK_REACH * 3 && straight(at)) return { target: at, bark: false };
    }
    const busy = p.mounted || mouthFull(ctx);
    if (this.warning > 0 && this.hideSpot && !busy && straight(this.hideSpot)) return { target: this.hideSpot, bark: false };
    const k = this.kit;
    if (k && k.scented) {
      if (k.follow === null) {
        // Decided once a piece, by a hash (the pilot's own dice are the fights').
        const roll = hash2(KIT_IDS.indexOf(k.id), Math.round(pl.policy.skill * 100), pl.policy.seed ?? 1);
        k.follow = roll < F.KIT_FOLLOW * (0.5 + 0.5 * pl.policy.skill);
      }
      if (k.follow && k.chase < F.GIVE_UP) return { target: { x: k.item.gx, y: k.item.gy }, bark: false };
    }
    if (busy) return { target: null, bark: false };
    let best: Treat | null = null;
    let bd: number = F.TREAT_REACH;
    for (const t of this.treats) {
      const d = Math.hypot(t.gx - p.gx, t.gy - p.gy);
      if (d < bd && straight({ x: t.gx, y: t.gy })) {
        bd = d;
        best = t;
      }
    }
    return { target: best ? { x: best.gx, y: best.gy } : null, bark: false };
  }

  /** The playtest's and the smoke's view: treats lying, piles, the bully, the kit piece. */
  debugState(): Record<string, unknown> {
    return {
      treats: this.treats.length,
      piles: this.piles.length,
      digestion: +this.digestion.meter.toFixed(1),
      warning: +this.warning.toFixed(2),
      raider: this.raider ? { who: this.raider.def.who, fled: this.raider.fled !== null } : null,
      kit: this.kit ? { id: this.kit.id, at: { x: this.kit.item.gx, y: this.kit.item.gy } } : null,
    };
  }

  // ------------------------------------------------------------------ treats and digestion

  private lay(ctx: StoryScene, walk: ForageWalk): void {
    const p = ctx.player;
    const map = this.world.map;
    const from = { i: Math.floor(p.gx), j: Math.floor(p.gy) };
    const count = treatCount(reachableTiles(map, from.i, from.j));
    if (!count) return;
    const ends = walk.goal ? [{ x: p.gx, y: p.gy }, walk.goal] : [{ x: p.gx, y: p.gy }];
    const points = placeTreats(map, { count }, this.seed, { from, ends, clear: walk.things, clearRadius: STORY.FORAGE.PICKUP_CLEAR });
    const bob = new Rng(this.seed);
    for (const q of points) this.addTreat(q.x, q.y, bob.next() * 6);
  }
  private addTreat(x: number, y: number, phase: number): void {
    const t = new Treat(x, y, phase);
    this.treats.push(t);
    this.world.addEntity(t);
  }

  /** A later walk on the stage: nothing lying on its goal or on its things. */
  private clearAround(walk: ForageWalk): void {
    const end2 = TREAT.ROUTE_END_GAP ** 2;
    const clear2 = STORY.FORAGE.PICKUP_CLEAR ** 2;
    const near = (t: Treat, q: Point, r2: number) => (t.gx - q.x) ** 2 + (t.gy - q.y) ** 2 < r2;
    for (const t of [...this.treats]) {
      if ((walk.goal && near(t, walk.goal, end2)) || walk.things.some((q) => near(t, q, clear2))) this.removeTreat(t);
    }
  }

  private removeTreat(t: Treat): void {
    const k = this.treats.indexOf(t);
    if (k < 0) return;
    this.treats.splice(k, 1);
    this.world.removeEntity(t);
  }

  /** He ate one: the clip and the hop, the meter, the count (the Green Zone's Rules.checkTreats, without hunger or score). */
  private digest(ctx: StoryScene): void {
    const p = ctx.player;
    ctx.state.belly.treats++;
    if (p.state === 'free') p.startAction('eat', TREAT.EAT_TIME);
    p.bump(TREAT.EAT_BUMP);
    if (this.digestion.add(TREAT.DIGESTION) === 'warning') this.warned(ctx);
    ctx.state.belly.digestion = this.digestion.meter;
  }

  /** The warning starts: the nearest bush or tall grass pulses (the first time a scene, the tip). */
  private warned(ctx: StoryScene): void {
    const p = ctx.player;
    ctx.game.audio.play('warning');
    this.hideSpot = nearestHideSpot(this.world.map, p.gx, p.gy, DIGESTION.HIDE_SEARCH);
    if (this.hideSpot && !hideTipped.has(ctx)) {
      hideTipped.add(ctx);
      ctx.notice('POOP IN A BUSH!', C.hotPink);
    }
  }

  /** The Green Zone's Rules.doPoop: the pile just behind him, its stain, the squat. */
  private poop(ctx: StoryScene): void {
    const p = ctx.player;
    const v = poopOffset(p.vx, p.vy);
    const pile = dropPile(this.world, p.gx + v.x, p.gy + v.y);
    this.piles.push(pile);
    p.startAction('poop', DIGESTION.SQUAT_TIME);
    p.bump(DIGESTION.SQUAT_BUMP);
    ctx.state.belly.poops++;
    this.hideSpot = null;
    const next = this.digestion.done();
    ctx.state.belly.digestion = this.digestion.meter;
    ctx.game.audio.play('poop');
    poopFx(ctx.popups, ctx.particles, pile.gx, pile.gy, pile.surface);
    ctx.shake(FX.SHAKE_POOP);
    if (next === 'warning') this.warned(ctx);
  }

  // ------------------------------------------------------------------ the bullies at the treats

  /** The level's bullies, without any whose figure is already on the stage (one Jack at a time). */
  private raiderDefs(ctx: StoryScene): RaiderDef[] {
    const on = new Set<string>();
    for (const [name, a] of ctx.actors) if (name !== RAIDER_NAME && a.animator) on.add(a.animator.key);
    return (ctx.chapter.raiders ?? []).filter((d) => !on.has(String(ctx.dress(d.who))));
  }

  private updateRaider(dt: number, ctx: StoryScene): void {
    const R = STORY.RAIDER;
    const r = this.raider;
    if (!r) {
      if (!this.walk?.raiders) return;
      this.raidIn -= dt;
      if (this.raidIn > 0) return;
      this.raidIn = R.AGAIN;
      if (this.treats.length >= R.MIN_TREATS) this.raid(ctx);
      return;
    }
    const a = r.actor;
    if (r.fled !== null) {
      r.fled += dt;
      // His last moments fade him out (`fade`: the world draws an entity's alpha from it).
      a.fade = Math.max(0, Math.min(1, (R.FLEE_TIME - r.fled) / R.FADE));
      if (r.fled >= R.FLEE_TIME) this.dismiss(ctx);
      return;
    }
    if (!r.target || !this.treats.includes(r.target)) this.aim(r, ctx);
    if (!r.target || this.treats.length < R.MIN_TREATS) {
      // Nothing left he can get at: he goes, and comes back later.
      r.fled = 0;
      a.setBehavior({ kind: 'goto', to: r.home, speed: R.SPEED });
      return;
    }
    const t = r.target;
    const d = Math.hypot(t.gx - a.gx, t.gy - a.gy);
    if (d <= R.REACH) {
      this.removeTreat(t);
      a.playAction('eat', R.EAT_TIME);
      r.target = null;
    } else if (d < r.best - 0.1) {
      r.best = d;
      r.held = 0;
    } else if ((r.held += dt) > R.STUCK) {
      r.skip.add(t);
      r.target = null;
    }
    r.jeer -= dt;
    if (r.jeer <= 0 && r.def.lines.length) {
      r.jeer = R.JEER_EVERY;
      ctx.sayOver(a, r.def.lines[r.line++ % r.def.lines.length]!, speakerOf(r.def.speaker).color);
    }
  }

  /** His next treat: one of those nearest Zampano he can walk to straight, or else his own nearest. */
  private aim(r: Raider, ctx: StoryScene): void {
    const map = this.world.map;
    const a = r.actor;
    const p = ctx.player;
    const open = this.treats.filter((t) => !r.skip.has(t));
    const here = { x: a.gx, y: a.gy };
    const lying = open.map((t) => ({ x: t.gx, y: t.gy }));
    let k = raiderTarget(map, here, lying, { x: p.gx, y: p.gy });
    if (k < 0) k = raiderTarget(map, here, lying);
    r.target = k >= 0 ? open[k]! : null;
    r.best = Infinity;
    r.held = 0;
    if (r.target) a.setBehavior({ kind: 'goto', to: { x: r.target.gx, y: r.target.gy }, speed: STORY.RAIDER.SPEED });
  }

  /** A bully comes in, SPAWN tiles away, where a treat lies in a straight line from him. */
  private raid(ctx: StoryScene): void {
    const defs = this.raiderDefs(ctx);
    if (!defs.length) return;
    const def = defs[this.raids % defs.length]!;
    const map = this.world.map;
    const p = ctx.player;
    const [near, far] = STORY.RAIDER.SPAWN;
    const reach = map.bfs(Math.floor(p.gx), Math.floor(p.gy));
    const spots: Point[] = [];
    for (let j = 0; j < map.height; j++) {
      for (let i = 0; i < map.width; i++) {
        if (reach[map.index(i, j)]! < 0 || !map.isWalkable(i, j) || map.propAt(i, j)) continue;
        const x = i + 0.5;
        const y = j + 0.5;
        const d = Math.hypot(x - p.gx, y - p.gy);
        if (d < near || d > far || map.circleBlocked(x, y, STORY.SPOT_ROOM + 0.3)) continue;
        spots.push({ x, y });
      }
    }
    // He comes in where a straight line takes him to the treats under Zampano's nose (else to any).
    const lying = this.treats.map((t) => ({ x: t.gx, y: t.gy }));
    const here = { x: p.gx, y: p.gy };
    let at: Point | null = null;
    let fallback: Point | null = null;
    for (let tries = 0; tries < 12 && spots.length && !at; tries++) {
      const q = spots.splice(this.rng.int(0, spots.length - 1), 1)[0]!;
      if (raiderTarget(map, q, lying, here) >= 0) at = q;
      else if (!fallback && raiderTarget(map, q, lying) >= 0) fallback = q;
    }
    at ??= fallback;
    if (at) {
      this.raids++;
      const actor = ctx.addActor(RAIDER_NAME, def.who, at);
      const r: Raider = { def, actor, home: at, target: null, best: Infinity, held: 0, skip: new Set(), barks: 0, jeer: 0, line: 0, fled: null };
      this.raider = r;
      this.aim(r, ctx);
      const s = gridToScreen(at.x, at.y);
      ctx.particles.burst(s.x, s.y - 8, { count: 8, textures: ['pixel'], colors: [0xd8d4c8, 0xa8a49a], speed: [15, 35], life: [0.3, 0.6], drag: 2 });
      ctx.notice(`${speakerOf(def.speaker).name} IS AT YOUR TREATS: BARK!`, C.orange);
    }
  }

  private dismiss(ctx: StoryScene): void {
    if (this.raider) ctx.removeActor(RAIDER_NAME);
    this.raider = null;
    this.raidIn = STORY.RAIDER.AGAIN;
  }

  // ------------------------------------------------------------------ the knight's kit

  /** The stage's piece, hidden off the beaten track (not if he already has it: a replay). */
  private hideKit(ctx: StoryScene, walk: ForageWalk): void {
    const id = walk.kit!;
    if (this.kit || hasPiece(ctx.state, id)) return;
    const p = ctx.player;
    const map = this.world.map;
    const avoid = [{ x: p.gx, y: p.gy }, ...walk.things, ...(walk.goal ? [walk.goal] : [])];
    const at = kitHideout(map, { i: Math.floor(p.gx), j: Math.floor(p.gy) }, avoid, this.seed ^ (KIT_IDS.indexOf(id) + 1));
    if (!at) return;
    const item = new HiddenItem(kitPiece(id).sprite, at.x, at.y);
    this.world.addEntity(item);
    this.kit = { id, item, scented: false, follow: null, chase: 0 };
    // Nothing else lies on it.
    for (const t of [...this.treats]) if (Math.hypot(t.gx - at.x, t.gy - at.y) < 1) this.removeTreat(t);
  }

  private updateKit(dt: number, ctx: StoryScene): void {
    const k = this.kit;
    if (!k) return;
    const K = STORY.KIT;
    const p = ctx.player;
    const it = k.item;
    const d = Math.hypot(it.gx - p.gx, it.gy - p.gy);
    it.reveal = d <= K.SHOW;
    if (d <= K.SCENT) {
      if (!k.scented) {
        k.scented = true;
        if (p.state === 'free') p.startAction('sniff', 0.6);
        ctx.notice('A SCENT... SOMETHING OF A KNIGHT', C.yellow);
      }
      if (k.follow) k.chase += dt;
      // The scent rises from where it lies: a pale wisp now and then.
      this.wispT -= dt;
      if (this.wispT <= 0) {
        this.wispT = K.WISP_EVERY;
        const s = gridToScreen(it.gx, it.gy);
        ctx.particles.burst(s.x, s.y - 4, { count: 1, textures: ['pixel'], colors: [0xfff4b0, 0xffffff], speed: [6, 14], life: [0.8, 1.2], angle: [-Math.PI * 0.6, -Math.PI * 0.4], drag: 0.5 });
      }
    }
    if (d > K.RADIUS) return;
    // His.
    const piece = kitPiece(k.id);
    this.world.removeEntity(it);
    this.kit = null;
    if (!findPiece(ctx.state, k.id)) return;
    ctx.game.audio.play('star');
    // Close up, the count in its caption (a notice would print over it).
    const n = ctx.state.kit.found.length;
    ctx.showcase.show(piece.sprite, `THE KNIGHT'S KIT: ${piece.name} (${n}/${KIT_IDS.length})`);
    // Whole: said as the close-up ends.
    if (kitComplete(ctx.state.kit)) ctx.notice("THE KNIGHT'S KIT IS WHOLE", C.green, STORY.SHOWCASE.SECONDS);
    const s = gridToScreen(it.gx, it.gy);
    ctx.particles.burst(s.x, s.y - 10, { count: 12, textures: ['sparkle', 'pixel'], colors: [0xffffff, 0xffe23a, 0xe8c040], speed: [30, 70], life: [0.4, 0.8], drag: 3 });
  }

  /** The scene moves to another stage: what is left here is kept for a visit again, the fx go. */
  private leave(ctx: StoryScene): void {
    let stages = left.get(ctx);
    if (!stages) left.set(ctx, (stages = new Map()));
    stages.set(this.mapKey, {
      laid: this.laid,
      treats: this.treats.map((t) => ({ x: t.gx, y: t.gy, phase: t.phase })),
      piles: this.piles.map((q) => ({ x: q.gx, y: q.gy, age: q.age })),
    });
    if (!this.fx.destroyed) this.fx.destroy({ children: true });
  }
}
