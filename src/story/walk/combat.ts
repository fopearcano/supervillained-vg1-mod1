import type { Effects } from '../../systems/campaign/model';
import { COMBAT, DIFFICULTY, type DifficultyLevel } from '../../config';
import type { Actor, Behavior, Point } from '../../entities/actor';
import { dirFromGridVector, dirToGridVector, gridToScreen } from '../../core/math/projection';
import { CombatMarkers } from '../../entities/markers/combatMarkers';
import { damageFoe, heartsFor, inArc, isOpen, newFoe, shieldBlocks, staggerFoe, stepFoe, type Foe } from '../../systems/combat';
import { cutOffLane, inLane, laneDir, laneSide, newRush, rushContact, rushDue, stepRush, type Rush } from '../../systems/combat/cutOff';
import { newTrick, othersBusy, stepPile, stepTrick, trickSpot, type Pile, type Trick } from '../../systems/combat/dirtyTrick';
import { newToll, stepToll, storesInView, tollTarget, type Toll, type TollStore } from '../../systems/combat/toll';
import { CHARACTERS } from '../../core/assets/manifest';
import { animationDuration } from '../../core/assets/animationTiming';
import { PropEntity } from '../../entities/prop';
import { C } from '../../ui/widgets/retro';
import { call } from '../steps/control';
import { card } from '../steps/card';
import type { StoryScene } from '../engine/storyScene';

/**
 * A fight inside a walk (`walk({ fight })`): these actors chase Zampanò and swing at him.
 * Rules in systems/combat/index.ts, numbers in COMBAT (config/).
 */
export interface FightDef {
  /** Actor names already on the stage. */
  foes: string[];
  /** How many have to be routed to finish (default: all; 0 = only get through). */
  rout?: number;
  /** Zampanò's hearts (default COMBAT.HEALTH). */
  health?: number;
  /** Each foe's HP (default COMBAT.FOE.HP). */
  hp?: number;
  /** How fast they come and from how far (default COMBAT.FOE). */
  speed?: number;
  radius?: number;
  /** They give up this far from where they started. */
  leash?: number;
  /** What a routed foe shouts as he runs (one at random). */
  routLines?: string[];
  /** What each sword blow that lands costs (5.3: drawing on Christians at Zara) and the line shown once. */
  swordCost?: Effects;
  swordCostText?: string;
  /** The knocked-down card's second line. */
  knockedText?: string;
  /** Armed foes parry the sword unless staggered, mid-swing or just after a swing (block, then strike). */
  parry?: boolean;
  /**
   * These foes (names among `foes`) also cut across (systems/combat/cutOff.ts): a few tiles off,
   * a lane fills on the ground from their feet across his way and they dash down it. Out of the
   * lane they miss and stand winded; in it, the shield breaks the run. Jack, in the dream errands.
   */
  cutOff?: string[];
  /** What a cutting foe shouts as his run-up starts (in turn). */
  cutOffLines?: string[];
  /**
   * These foes (names among `foes`) also play a dirty trick (systems/combat/dirtyTrick.ts): a few
   * tiles off, one trots to a spot beside a store near him (an orange ring) and squats (it fills);
   * a pile is left there unless a bark, a blow, a shove off the spot or that store taken first
   * stops him. Stepped in, a pile pushes Zampanò back out (no heart). Watson, in the dream
   * errands 4.3 and 6.3; each needs a `poop` clip (content/campaign/chapters/errand.ts checks).
   * Never the same foe as `cutOff`.
   */
  trick?: string[];
  /** What a tricking foe says (TrickLines); without them he says nothing. */
  trickLines?: TrickLines;
  /**
   * These foes (names among `foes`) also take a toll (systems/combat/toll.ts): a few tiles off,
   * one trots to a store near him (a violet ring, a tether) and puts his paw over it (it fills);
   * the store is gone, not counted, unless a bark, a blow, a shove off his spot or that store
   * taken first stops him. Only spare stores, at most COMBAT.TOLL.TAKES a walk (Combat.tollStores,
   * set by the walk). Bagnaskiz, in the dream errands 2.2, 3.2, 5.2, 6.1 and 7.9; one foe at most,
   * never one who cuts across or plays a trick, and he needs an `eat` clip (errand.ts checks).
   */
  toll?: string[];
  /** What a toll-taking foe says (TollLines); without them he says nothing. */
  tollLines?: TollLines;
  /**
   * Knocked down, only the foes still standing come back at full strength; the routed stay routed
   * (the errands' long walks, content/campaign/chapters/errand.ts). Default: everyone comes back.
   */
  keepRouted?: boolean;
}

/** A tricking foe's lines: as he goes, as he drops, stopped, beaten to the store, and when Zampanò steps in a pile. */
export interface TrickLines {
  go: string;
  drop: string;
  stopped: string;
  foiled: string;
  yuck: string;
}

/** A toll-taking foe's lines: as he goes, the first and the second toll taken, stopped, beaten to the store, routed. */
export interface TollLines {
  go: string;
  take: string;
  again: string;
  stopped: string;
  foiled: string;
  routed: string;
}

interface Snapshot {
  actor: Actor;
  at: Point;
  behavior: Behavior;
  /** He cuts across (FightDef.cutOff). */
  cutOff: boolean;
  /** He plays a dirty trick (FightDef.trick). */
  trick: boolean;
  /** He takes a toll (FightDef.toll). */
  toll: boolean;
}

/**
 * BARK, the SWORD and the SHIELD in a story walk. They work in every walk (a bark is a bark, a
 * swing at nothing is a swing); with a FightDef, foes take the blows, swing back (a ring fills
 * under them: time to raise the shield) and Zampanò has hearts. Non-lethal: routed foes run.
 */
export class Combat {
  readonly foes: Actor[] = [];
  health = 0;
  maxHealth = 0;
  /** OPTIONS > DIFFICULTY as the fight started (config/difficulty.ts): hearts, swings, chase, knockdowns. */
  private level: Readonly<DifficultyLevel> = DIFFICULTY.LEVELS.knight;
  routed = 0;
  /** The shield is up this step. */
  guarding = false;
  /** The rings under the foes (decal layer) and the blows, shield and pips (fx layer). */
  private readonly markers = new CombatMarkers();
  private snapshots: Snapshot[] = [];
  private strikeCD = 0;
  private barkCD = 0;
  private guardPulse = 0;
  private wasGuarding = false;
  private swing = 0;
  private swingAngle = 0;
  private barkRing = 0;
  private invuln = 0;
  private told = new Set<string>();
  /** The cutting foes' feet at the last step (a run that makes no way has hit something). */
  private lastAt = new Map<Actor, Point>();
  /** The next of FightDef.cutOffLines. */
  private cutOffLine = 0;
  /** A foe of this fight plays a dirty trick (FightDef.trick): a cut-off waits for his trick to end. */
  private hasTricks = false;
  /** The piles left by dirty tricks (until a knockdown or the walk's end). */
  private piles: Array<Pile & { e: PropEntity }> = [];
  /** A tricking foe's lines, one at a time (TRICK.LINE_GAP): the wait left, and the newest line waiting. */
  private trickVoice = 0;
  private trickLine: { actor: Actor; text: string; color: string } | null = null;
  /** A foe of this fight takes a toll (FightDef.toll): a cut-off waits for his toll to end too. */
  private hasTolls = false;
  /** Stores taken by tolls this walk: never given back, kept over a knockdown (COMBAT.TOLL.TAKES). */
  tollsTaken = 0;
  /**
   * Set by the walk: the stores a toll may take now (spare ones; none past TAKES or the quota),
   * whether a store still lies at a point, and taking it (false: not allowed any more).
   */
  tollStores: { spare(): readonly Point[]; lies(at: Point): boolean; take(at: Point): boolean } | null = null;
  /**
   * Set by the walk: where the stores still wanted lie (grid points; none once its quota is met).
   * A trick goes beside one; taken first, it foils the trick.
   */
  pickupSpots: (() => readonly Point[]) | null = null;

  constructor(private readonly def: FightDef | null) {}

  get active(): boolean {
    return this.def !== null;
  }

  /**
   * Knocked down at SQUIRE (DifficultyLevel.FORGIVE_KNOCKDOWN), as the fight started: the walk
   * reads it here so one knockdown follows one level (WalkStep.reset).
   */
  get forgivesKnockdown(): boolean {
    return this.level.FORGIVE_KNOCKDOWN;
  }

  /** How many routed foes finish the fight. */
  get need(): number {
    return this.def ? Math.min(this.def.rout ?? this.foes.length, this.foes.length) : 0;
  }

  get won(): boolean {
    return !this.def || this.routed >= this.need;
  }

  start(ctx: StoryScene): void {
    const world = ctx.world!;
    this.markers.attach(world.decalLayer, world.fxLayer);
    const d = this.def;
    if (!d) return;
    this.level = DIFFICULTY.LEVELS[ctx.game.difficulty];
    this.maxHealth = heartsFor(d.health ?? COMBAT.HEALTH, this.level);
    this.health = this.maxHealth;
    for (const name of d.foes) {
      const a = ctx.actor(name);
      const cutOff = !!d.cutOff?.includes(name);
      const trick = !!d.trick?.includes(name);
      const toll = !!d.toll?.includes(name);
      if (cutOff && trick) throw new Error(`fight: ${name} cannot both cut across and play a dirty trick`);
      if (toll && (cutOff || trick)) throw new Error(`fight: ${name} cannot take a toll and make another move`);
      this.foes.push(a);
      this.snapshots.push({ actor: a, at: { x: a.gx, y: a.gy }, behavior: a.behavior, cutOff, trick, toll });
    }
    if (this.snapshots.filter((s) => s.toll).length > 1) throw new Error('fight: only one foe can take a toll');
    this.hasTricks = this.snapshots.some((s) => s.trick);
    this.hasTolls = this.snapshots.some((s) => s.toll);
    this.arm(ctx);
  }

  /** Every foe at full HP, hostile, coming for him (with `keepRouted`, every foe not routed). */
  private arm(ctx: StoryScene, keepRouted = false): void {
    const d = this.def!;
    for (const s of this.snapshots) {
      const a = s.actor;
      if (keepRouted && a.foe?.routed) continue;
      a.foe = newFoe(d.hp ?? COMBAT.FOE.HP, COMBAT.FOE.WINDUP * this.level.FOE_WINDUP);
      if (s.cutOff) a.foe.rush = newRush();
      if (s.trick) a.foe.trick = newTrick();
      if (s.toll) a.foe.toll = newToll();
      a.hostile = true;
      this.chase(s);
    }
    if (!keepRouted) this.routed = 0;
    this.showHealth(ctx);
  }

  /** Coming for him (from where he started, within the fight's radius and leash). */
  private chase(s: Snapshot): void {
    const d = this.def!;
    s.actor.setBehavior({
      kind: 'chase',
      speed: (d.speed ?? COMBAT.FOE.CHASE_SPEED) * this.level.FOE_SPEED,
      radius: d.radius ?? COMBAT.FOE.CHASE_RADIUS,
      home: { ...s.at },
      leash: d.leash,
      stopAt: COMBAT.FOE.STOP_AT,
    });
  }

  /**
   * Knocked down: everyone back where they started, hearts full (the walk puts him back too), the
   * piles gone; with `keepRouted` (or at SQUIRE, DifficultyLevel.FORGIVE_KNOCKDOWN), the routed
   * stay routed and gone.
   */
  reset(ctx: StoryScene): void {
    if (!this.def) return;
    this.clearPiles(ctx);
    this.trickVoice = 0;
    this.trickLine = null;
    // A squat cut short by the knockdown ends with it (not played on at his start).
    this.endSquats();
    this.endTolls();
    const keep = !!this.def.keepRouted || this.level.FORGIVE_KNOCKDOWN;
    for (const s of this.snapshots) if (!(keep && s.actor.foe?.routed)) s.actor.setPosition(s.at.x, s.at.y);
    this.health = this.maxHealth;
    this.invuln = 0;
    this.lastAt.clear();
    this.arm(ctx, keep);
  }

  /** The nearest foe still to be routed (the walk's pointer, once nothing else is left to do). */
  nearestStanding(x: number, y: number): Actor | null {
    let best: Actor | null = null;
    let bd = Infinity;
    for (const a of this.foes) {
      if (!a.foe || a.foe.routed) continue;
      const d = Math.hypot(a.gx - x, a.gy - y);
      if (d < bd) [best, bd] = [a, d];
    }
    return best;
  }

  private showHealth(ctx: StoryScene): void {
    if (!this.def) return;
    ctx.hud.setMode({ label: this.need > 0 ? `HEALTH  ROUTED ${this.routed}/${this.need}` : 'HEALTH', value: this.health / this.maxHealth, color: 0xff4a4a });
  }

  /**
   * He has the SWORD and the SHIELD. If not: in the dream before the armourer's road (Level 2)
   * he is told where they are, once each; elsewhere (the real lawn, the return) nothing is said.
   */
  private knighted(ctx: StoryScene, what: 'SWORD' | 'SHIELD'): boolean {
    if (ctx.knighted) return true;
    if (ctx.chapter.number === 2 && !this.told.has(what)) {
      this.told.add(what);
      ctx.notice(`NO ${what} YET: THE ARMOURER LEFT THEM ON THE ROAD (2.3)`, '#9aa4c0');
    }
    return false;
  }

  /** Turns him toward the nearest fighting foe within `range` (aim help for thumbs). */
  private faceNearest(ctx: StoryScene, range: number): Actor | null {
    const p = ctx.player;
    let best: Actor | null = null;
    let bd = range;
    for (const a of this.foes) {
      if (!a.foe || a.foe.routed) continue;
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      if (d < bd) {
        bd = d;
        best = a;
      }
    }
    if (best) p.face(dirFromGridVector(best.gx - p.gx, best.gy - p.gy, p.facing));
    return best;
  }

  /** BARK: a woof everywhere; in a fight it staggers and pushes back everyone near. False: still cooling down. */
  bark(ctx: StoryScene, text = 'WOOF!'): boolean {
    const p = ctx.player;
    if (this.def && this.barkCD > 0) return false;
    p.startAction('bark', 0.3);
    ctx.game.audio.play('bark');
    ctx.say(text, { x: p.gx, y: p.gy });
    if (!this.def) return true;
    this.barkCD = COMBAT.BARK.COOLDOWN;
    this.barkRing = 1;
    const B = COMBAT.BARK;
    for (const a of this.foes) {
      if (!a.foe || a.foe.routed) continue;
      const dx = a.gx - p.gx;
      const dy = a.gy - p.gy;
      const d = Math.hypot(dx, dy);
      if (d > B.RADIUS) continue;
      a.knock((dx / (d || 1)) * B.KNOCK, (dy / (d || 1)) * B.KNOCK);
      this.land(ctx, a, damageFoe(a.foe, B.DAMAGE, B.STUN, false));
    }
    return true;
  }

  /** SWORD: a swing in front of him (knights only). Foes in the arc are hit and pushed back. False: no swing. */
  strike(ctx: StoryScene): boolean {
    if (!this.knighted(ctx, 'SWORD') || this.strikeCD > 0) return false;
    const S = COMBAT.SWORD;
    const p = ctx.player;
    this.strikeCD = S.COOLDOWN;
    this.faceNearest(ctx, S.RANGE + 0.6);
    p.startAction('bark', S.ACTION_TIME, 'slash');
    p.bump(0.25);
    ctx.game.audio.play('swish');
    const f = dirToGridVector(p.facing);
    const sf = gridToScreen(f.x, f.y);
    this.swingAngle = Math.atan2(sf.y, sf.x);
    this.swing = 1;
    if (!this.def) return true;
    let landed = false;
    for (const a of this.foes) {
      if (!a.foe || a.foe.routed) continue;
      if (!inArc(p.gx, p.gy, f.x, f.y, a.gx, a.gy, S.RANGE, S.HALF_ARC)) continue;
      const dx = a.gx - p.gx;
      const dy = a.gy - p.gy;
      const d = Math.hypot(dx, dy) || 1;
      if (this.def.parry && !isOpen(a.foe)) {
        // Parried: wood on wood (or steel on steel), both give a step.
        a.knock((dx / d) * S.PARRY_KNOCK, (dy / d) * S.PARRY_KNOCK);
        p.knockback(-dx, -dy, S.PARRY_KNOCK);
        ctx.game.audio.play('clang');
        ctx.say('PARRIED', { x: a.gx, y: a.gy }, '#9aa4c0');
        if (!this.told.has('parry')) {
          this.told.add('parry');
          ctx.notice('HE PARRIES: BLOCK HIS BLOW, OR CATCH HIM MID-SWING, THEN STRIKE', '#9ad8ff');
        }
        continue;
      }
      a.knock((dx / d) * S.KNOCK, (dy / d) * S.KNOCK);
      this.land(ctx, a, damageFoe(a.foe, S.DAMAGE, S.STUN));
      landed = true;
    }
    if (landed && this.def.swordCost) {
      ctx.apply(this.def.swordCost);
      if (this.def.swordCostText && !this.told.has('cost')) {
        this.told.add('cost');
        ctx.notice(this.def.swordCostText, C.orange);
      }
    }
    return true;
  }

  /** SHIELD: up for a moment (held: as long as it is held); raising it shoves whoever is in front. */
  raiseShield(ctx: StoryScene): void {
    if (!this.knighted(ctx, 'SHIELD')) return;
    this.guardPulse = COMBAT.SHIELD.PULSE;
  }

  private land(ctx: StoryScene, a: Actor, result: 'hit' | 'routed' | 'none'): void {
    if (result === 'none') return;
    a.flash();
    a.emote('hurt', 0.3);
    ctx.game.audio.play('hit');
    const s = gridToScreen(a.gx, a.gy);
    // Where the blow lands: a dog's flank, a man's middle.
    const mid = Math.max(14, Math.round(-a.cullBox.y * 0.45));
    ctx.particles.burst(s.x, s.y - mid, { count: 6, textures: ['pixel'], colors: [0xffffff, 0xffe23a], speed: [30, 80], life: [0.2, 0.4], drag: 4 });
    if (result !== 'routed') return;
    this.routed++;
    a.hostile = false;
    a.setBehavior({ kind: 'flee', speed: 3.2, radius: 99 });
    const lines = this.def?.routLines ?? ['ENOUGH!'];
    // Drawn whoever is routed: the seeded stream stays as it was.
    const line = lines[Math.floor(Math.random() * lines.length)]!;
    const own = a.foe?.toll ? this.def?.tollLines?.routed : undefined;
    ctx.say(own ?? line, { x: a.gx, y: a.gy }, own ? C.violet : C.orange);
    ctx.game.audio.play('flee');
    this.showHealth(ctx);
  }

  /** One logic step: the shield, the foes' swings, the hearts, the drawing. */
  update(dt: number, ctx: StoryScene, guardHeld: boolean): void {
    const p = ctx.player;
    this.strikeCD = Math.max(0, this.strikeCD - dt);
    this.barkCD = Math.max(0, this.barkCD - dt);
    const pulsed = this.guardPulse > 0;
    this.guardPulse = Math.max(0, this.guardPulse - dt);
    this.invuln = Math.max(0, this.invuln - dt);
    // A cut-off whose run can reach him (in the lane, within CONTACT of what is left of it). A
    // shield raised (tapped) against it stays up until that run has come: a run-up and a run last
    // longer than a tap's SHIELD.PULSE.
    const shielded = ctx.knighted && (pulsed || guardHeld);
    const threat = shielded ? this.incomingRusher(ctx, 0) : null;
    if (pulsed && threat) this.guardPulse = Math.max(this.guardPulse, dt);
    this.guarding = ctx.knighted && (guardHeld || this.guardPulse > 0);
    p.guarding = this.guarding;
    if (this.guarding) {
      // Behind the shield he turns to the blow that comes first (the shield faces it): a run that
      // can reach him or a swing beside him. With no such run, as without cut-offs: the nearest
      // foe, unless a run is coming close by (GUARD_MARGIN) and no swing is.
      const swing = this.swingComing(ctx);
      const near = threat ? null : this.incomingRusher(ctx, COMBAT.CUT_OFF.GUARD_MARGIN);
      const turnTo = threat ? (swing && swing.due <= threat.due ? swing.actor : threat.actor) : near && !swing ? near.actor : null;
      if (turnTo) p.face(dirFromGridVector(turnTo.gx - p.gx, turnTo.gy - p.gy, p.facing));
      else this.faceNearest(ctx, 2.6);
      if (!this.wasGuarding) {
        ctx.game.audio.play('click');
        // The bash: whoever stands right in front is shoved back (room, not an opening:
        // the opening is a blow taken on the shield).
        const f = dirToGridVector(p.facing);
        const Sh = COMBAT.SHIELD;
        for (const a of this.foes) {
          if (!a.foe || a.foe.routed) continue;
          if (!inArc(p.gx, p.gy, f.x, f.y, a.gx, a.gy, Sh.BASH_RANGE, Sh.HALF_ARC)) continue;
          const dx = a.gx - p.gx;
          const dy = a.gy - p.gy;
          const d = Math.hypot(dx, dy) || 1;
          a.knock((dx / d) * Sh.BASH_KNOCK, (dy / d) * Sh.BASH_KNOCK);
        }
      }
    }
    this.wasGuarding = this.guarding;
    if (this.def) this.updateFoes(dt, ctx);
    if (this.piles.length && this.health > 0) this.updatePiles(ctx);
    if (this.trickVoice > 0 || this.trickLine) this.updateTrickVoice(dt, ctx);
    this.draw(dt, ctx);
  }

  private updateFoes(dt: number, ctx: StoryScene): void {
    const p = ctx.player;
    const F = COMBAT.FOE;
    for (const s of this.snapshots) {
      const a = s.actor;
      const f = a.foe;
      if (!f || f.routed) continue;
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      // A cutting foe mid run-up, mid run or winded: no swing (stepRush keeps his timers).
      if (f.rush && f.rush.phase !== 'ready') {
        if (this.updateRush(dt, ctx, s, f, f.rush, d)) return;
        continue;
      }
      // A tricking foe on his way or squatting: no swing either (stepTrick keeps his cooldown).
      if (f.trick && f.trick.phase !== 'ready') {
        this.updateTrick(dt, ctx, s, f, f.trick, d);
        continue;
      }
      // A toll-taking foe on his way or taking: no swing either (stepToll keeps his cooldown).
      if (f.toll && f.toll.phase !== 'ready') {
        this.updateToll(dt, ctx, s, f, f.toll, d);
        continue;
      }
      const ev = stepFoe(f, dt, d);
      if (ev === 'windup') a.emote('bark', f.windupTime);
      if (ev === 'none' && f.rush) {
        if (this.updateRush(dt, ctx, s, f, f.rush, d)) return;
        continue;
      }
      if (ev === 'none' && f.trick) {
        this.updateTrick(dt, ctx, s, f, f.trick, d);
        continue;
      }
      if (ev === 'none' && f.toll) {
        this.updateToll(dt, ctx, s, f, f.toll, d);
        continue;
      }
      if (ev !== 'strike' || d > F.REACH) continue;
      const face = dirToGridVector(p.facing);
      if (this.guarding && shieldBlocks(p.gx, p.gy, face.x, face.y, a.gx, a.gy)) {
        const Sh = COMBAT.SHIELD;
        ctx.game.audio.play('clang');
        staggerFoe(f, Sh.BLOCK_STUN);
        a.knock(((a.gx - p.gx) / (d || 1)) * Sh.BLOCK_KNOCK, ((a.gy - p.gy) / (d || 1)) * Sh.BLOCK_KNOCK);
        const s = gridToScreen((a.gx + p.gx) / 2, (a.gy + p.gy) / 2);
        ctx.particles.burst(s.x, s.y - 14, { count: 8, textures: ['pixel'], colors: [0xffffff, 0xffe23a, 0x9ad8ff], speed: [40, 100], life: [0.15, 0.35], drag: 5 });
        ctx.say('CLANG!', { x: p.gx, y: p.gy }, C.yellow);
        continue;
      }
      if (this.hurt(ctx, p.gx - a.gx, p.gy - a.gy, COMBAT.HURT.KNOCK)) return;
    }
  }

  /**
   * A blow reaches him (unless he has just been hit): a heart less, pushed along (dx, dy).
   * True when that was the last heart (knocked down: the fight's step stops here; `knocked` is
   * the card's second line unless the fight has its own).
   */
  private hurt(ctx: StoryScene, dx: number, dy: number, knock: number, knocked = 'UP AGAIN. RAISE THE SHIELD WHEN THE RING FILLS.'): boolean {
    if (this.invuln > 0) return false;
    const p = ctx.player;
    this.health = Math.max(0, this.health - 1);
    this.invuln = COMBAT.HURT.INVULN;
    p.knockback(dx, dy, knock);
    p.startAction('hurt', COMBAT.HURT.TIME);
    ctx.game.audio.play('hurt');
    ctx.shake(2);
    ctx.metrics.caught++;
    this.showHealth(ctx);
    if (this.health > 0) return false;
    // The walk's reset (onKnockedDown) counts the restart: counted once, not twice.
    ctx.interrupt([
      card('KNOCKED DOWN', this.def!.knockedText ?? knocked, { color: C.red, seconds: 1.8 }),
      call(() => this.onKnockedDown?.()),
    ]);
    return true;
  }

  /**
   * A cutting foe's step (systems/combat/cutOff.ts): the run-up (he stops, turned down the lane,
   * and shouts), the run (a dash to the lane's end), the blow or the shield when he reaches
   * Zampanò, winded after a miss. True when the blow knocked Zampanò down.
   */
  private updateRush(dt: number, ctx: StoryScene, s: Snapshot, f: Foe, r: Rush, d: number): boolean {
    const CO = COMBAT.CUT_OFF;
    const def = this.def!;
    const p = ctx.player;
    const a = s.actor;
    const last = this.lastAt.get(a);
    const moved = last ? Math.hypot(a.gx - last.x, a.gy - last.y) : 0;
    this.lastAt.set(a, { x: a.gx, y: a.gy });
    // In a fight with a tricking or toll-taking foe, no run-up while his move is under way (one bully move at a time).
    const engaged = this.isEngaged(ctx, s, d) && !((this.hasTricks || this.hasTolls) && othersBusy(this.foes.map((x) => x.foe), f));
    const map = ctx.world!.map;
    const ev = stepRush(r, f, {
      dt,
      dist: d,
      engaged,
      // Led by where he is heading (systems/player/stride.ts): his own way, or what he moves while
      // a wall holds him back; never a knockback (a blow's push is not where he is going).
      lane: () => cutOffLane(map, { x: a.gx, y: a.gy }, { x: p.gx, y: p.gy }, p.ahead),
      moved,
      arrived: a.arrived,
    });
    switch (ev) {
      case 'windup': {
        a.setBehavior({ kind: 'idle' });
        a.faceToward(r.lane.to.x, r.lane.to.y);
        a.emote('bark', CO.WINDUP);
        ctx.game.audio.play('warning');
        const lines = def.cutOffLines;
        if (lines?.length) ctx.say(lines[this.cutOffLine++ % lines.length]!, { x: a.gx, y: a.gy }, C.orange);
        if (!this.told.has('cutoff')) {
          this.told.add('cutoff');
          ctx.notice(ctx.knighted ? 'HE CUTS ACROSS: KEEP OUT OF THE RED LANE, OR RAISE THE SHIELD' : 'HE CUTS ACROSS: KEEP OUT OF THE RED LANE', '#9ad8ff');
        }
        break;
      }
      case 'run':
        a.setBehavior({ kind: 'goto', to: { ...r.lane.to }, speed: CO.SPEED, run: true });
        ctx.game.audio.play('swish');
        break;
      case 'missed':
        // Past him and into nothing: winded, an opening.
        a.setBehavior({ kind: 'idle', face: 'player' });
        a.playAction('tired', CO.WINDED);
        break;
      case 'done':
      case 'recovered':
      case 'cancel':
        this.chase(s);
        break;
    }
    if (r.phase !== 'run' || r.landed) return false;
    const face = dirToGridVector(p.facing);
    const blocks = this.guarding && shieldBlocks(p.gx, p.gy, face.x, face.y, a.gx, a.gy);
    // Just hit (invulnerable): the run goes through him as through air, and can still end in a miss.
    if (!blocks && this.invuln > 0) return false;
    const u = laneDir(r.lane);
    if (!rushContact(r, d, (p.gx - a.gx) * u.x + (p.gy - a.gy) * u.y)) return false;
    if (blocks) {
      // The run breaks on the shield: he reels back, open.
      ctx.game.audio.play('clang');
      staggerFoe(f, CO.BLOCK_STUN);
      a.knock(((a.gx - p.gx) / (d || 1)) * CO.BLOCK_KNOCK, ((a.gy - p.gy) / (d || 1)) * CO.BLOCK_KNOCK);
      const m = gridToScreen((a.gx + p.gx) / 2, (a.gy + p.gy) / 2);
      ctx.particles.burst(m.x, m.y - 14, { count: 10, textures: ['pixel'], colors: [0xffffff, 0xffe23a, 0x9ad8ff], speed: [40, 110], life: [0.15, 0.35], drag: 5 });
      ctx.say('CLANG!', { x: p.gx, y: p.gy }, C.yellow);
      return false;
    }
    // Run down: shoved off the lane, to the side he stood on.
    const side = laneSide(r.lane, p.gx, p.gy);
    return this.hurt(ctx, side.x, side.y, CO.SHOVE, ctx.knighted ? 'UP AGAIN. KEEP OUT OF THE RED LANE, OR RAISE THE SHIELD.' : 'UP AGAIN. KEEP OUT OF THE RED LANE.');
  }

  /** He is fighting (Zampanò within his chase radius and leash), not going home. */
  private isEngaged(ctx: StoryScene, s: Snapshot, d: number): boolean {
    const def = this.def!;
    const p = ctx.player;
    const leash = def.leash;
    return d < (def.radius ?? COMBAT.FOE.CHASE_RADIUS) && (leash === undefined || Math.hypot(p.gx - s.at.x, p.gy - s.at.y) < leash);
  }

  /** A toll reaches farther than a chase (COMBAT.TOLL.RANGE), within the fight's leash. */
  private tollEngaged(ctx: StoryScene, s: Snapshot, d: number): boolean {
    const p = ctx.player;
    const leash = this.def!.leash;
    return d < COMBAT.TOLL.RANGE && (leash === undefined || Math.hypot(p.gx - s.at.x, p.gy - s.at.y) < leash);
  }

  /**
   * A tricking foe's step (systems/combat/dirtyTrick.ts): he breaks off and trots to a spot beside
   * a store (the warning, his line, an orange ring), squats there (his poop clip, fitted to the
   * squat; the ring fills), and leaves a pile, unless a bark or a blow staggers him, a shove moves
   * him off the spot, or the store is taken first. Then he fights on.
   */
  private updateTrick(dt: number, ctx: StoryScene, s: Snapshot, f: Foe, k: Trick, d: number): void {
    const TR = COMBAT.TRICK;
    const p = ctx.player;
    const a = s.actor;
    const lines = this.def!.trickLines;
    const stores = (): readonly Point[] => this.pickupSpots?.() ?? [];
    const ready = k.phase === 'ready';
    const ev = stepTrick(k, f, {
      dt,
      dist: d,
      engaged: this.isEngaged(ctx, s, d),
      quiet: !ready || !othersBusy(this.foes.map((x) => x.foe), f),
      at: { x: a.gx, y: a.gy },
      spot: () => trickSpot(ctx.world!.map, { x: a.gx, y: a.gy }, { x: p.gx, y: p.gy }, stores(), this.pileSpots),
      targetThere: ready || stores().some((q) => Math.abs(q.x - k.target.x) < 1e-6 && Math.abs(q.y - k.target.y) < 1e-6),
      arrived: a.arrived,
    });
    const say = (line: string | undefined) => {
      if (line) this.trickSay(ctx, a, line);
    };
    switch (ev) {
      case 'go':
        a.setBehavior({ kind: 'goto', to: { ...k.spot }, speed: TR.SPEED, run: true });
        ctx.game.audio.play('warning');
        say(lines?.go);
        if (!this.told.has('trick')) {
          this.told.add('trick');
          ctx.notice(ctx.knighted ? 'A DIRTY TRICK: BARK OR STRIKE BEFORE HE SQUATS' : 'A DIRTY TRICK: BARK BEFORE HE SQUATS', '#9ad8ff');
        }
        break;
      case 'squat': {
        // Turned to him (the action's lock keeps the idle behaviour from turning him), the whole
        // clip fitted to the squat (as the Green Zone band's squat).
        a.setBehavior({ kind: 'idle', face: 'player' });
        a.faceToward(p.gx, p.gy);
        a.playAction('poop', TR.SQUAT);
        const clip = a.animator ? CHARACTERS[a.animator.key].anims.poop : undefined;
        if (clip && a.animator) a.animator.speed = animationDuration(clip) / TR.SQUAT;
        break;
      }
      case 'dropped':
        this.drop(ctx, k.spot);
        say(lines?.drop);
        this.chase(s);
        break;
      case 'stopped':
        // A flinch (it also ends the squat when a shove, not a blow, broke it).
        a.emote('hurt', 0.3);
        say(lines?.stopped);
        this.chase(s);
        break;
      case 'foiled':
        a.emote('bark', 0.4);
        say(lines?.foiled);
        this.chase(s);
        break;
      case 'abort':
        this.chase(s);
        break;
    }
  }

  /**
   * A toll-taking foe's step (systems/combat/toll.ts): he trots to a store near him (the warning,
   * his line, a violet ring and a tether), puts his paw over it (his eat clip, BITES times; the ring
   * fills) and the walk takes the store away, unless a bark or a blow staggers him, a shove moves
   * him off his spot, or Zampanò takes it first. Then he fights on. Never a heart, a meter or a flag.
   */
  private updateToll(dt: number, ctx: StoryScene, s: Snapshot, f: Foe, k: Toll, d: number): void {
    const TL = COMBAT.TOLL;
    const p = ctx.player;
    const a = s.actor;
    const lines = this.def!.tollLines;
    const hook = this.tollStores;
    const ready = k.phase === 'ready';
    const same = (q: Point) => Math.abs(q.x - k.target.x) < 1e-6 && Math.abs(q.y - k.target.y) < 1e-6;
    const store: TollStore = ready ? 'there' : !hook ? 'closed' : !hook.lies(k.target) ? 'gone' : hook.spare().some(same) ? 'there' : 'closed';
    const ev = stepToll(k, f, {
      dt,
      dist: d,
      engaged: this.tollEngaged(ctx, s, d),
      quiet: !ready || !othersBusy(this.foes.map((x) => x.foe), f),
      at: { x: a.gx, y: a.gy },
      player: { x: p.gx, y: p.gy },
      // Only a store in the view as it is: the camera leads him as he walks.
      pick: () => (hook ? tollTarget(ctx.world!.map, { x: a.gx, y: a.gy }, { x: p.gx, y: p.gy }, storesInView(hook.spare(), ctx.world!.camera.viewRect())) : null),
      store,
      arrived: a.arrived,
    });
    const say = (line: string | undefined) => {
      if (line) this.trickSay(ctx, a, line, 0, C.violet);
    };
    switch (ev) {
      case 'go':
        a.setBehavior({ kind: 'goto', to: { ...k.stand }, speed: TL.SPEED, run: true });
        ctx.game.audio.play('warning');
        say(lines?.go);
        if (!this.told.has('toll')) {
          this.told.add('toll');
          ctx.notice(ctx.knighted ? "BAGNASKIZ'S TOLL: BARK OR STRIKE, OR TAKE IT FIRST" : "BAGNASKIZ'S TOLL: BARK, OR TAKE IT FIRST", '#9ad8ff');
        }
        break;
      case 'take': {
        // Paw over the store, turned to it (the action's lock keeps the idle behaviour from turning him).
        a.setBehavior({ kind: 'idle', face: 'player' });
        a.faceToward(k.target.x, k.target.y);
        a.playAction('eat', TL.TAKE);
        const clip = a.animator ? CHARACTERS[a.animator.key].anims.eat : undefined;
        if (clip && a.animator) a.animator.speed = (TL.BITES * animationDuration(clip)) / TL.TAKE;
        break;
      }
      case 'taken':
        a.endAction();
        if (hook?.take(k.target)) {
          this.tollsTaken++;
          ctx.game.audio.play('laser');
          say(this.tollsTaken > 1 ? lines?.again : lines?.take);
          if (!this.told.has('tollTaken')) {
            this.told.add('tollTaken');
            ctx.notice('HE TOOK HIS TOLL. THERE ARE STILL ENOUGH TO FIND', '#9ad8ff');
          }
        }
        this.chase(s);
        break;
      case 'stopped':
        // A flinch (it also ends the take when a shove, not a blow, broke it).
        a.emote('hurt', 0.3);
        say(lines?.stopped);
        this.chase(s);
        break;
      case 'foiled':
        a.emote('bark', 0.4);
        say(lines?.foiled);
        this.chase(s);
        break;
      case 'abort':
        a.endAction();
        this.chase(s);
        break;
    }
  }

  /** A pile at the grid point `at`: the 'poop' prop on the ground (non-solid), its ring drawn round it. */
  private drop(ctx: StoryScene, at: Point): void {
    const p = ctx.player;
    const e = new PropEntity('poop', 0, at.x, at.y, null, false);
    e.depthBias = -0.3;
    ctx.world!.addEntity(e);
    this.piles.push({ at: { x: at.x, y: at.y }, inside: Math.hypot(p.gx - at.x, p.gy - at.y) < COMBAT.TRICK.CONTACT, e });
    ctx.game.audio.play('poop');
  }

  /** Where the piles lie (grid points, copies). */
  get pileSpots(): Point[] {
    return this.piles.map((q) => ({ x: q.at.x, y: q.at.y }));
  }

  /** Walked into a pile under his own steam (not knocked about, not just hit): yuck. */
  private updatePiles(ctx: StoryScene): void {
    const p = ctx.player;
    const free = p.controllable && this.invuln <= 0;
    for (const q of this.piles) {
      if (stepPile(q, p.gx, p.gy, free)) {
        this.yuck(ctx, q);
        break;
      }
    }
  }

  /**
   * Stepped in it: pushed back out (away from its middle, back the way he came) with a flinch as
   * short as a blow's (the shield, the bark and the sword still answer). No heart, no meter, no
   * store: a nuisance, never progress lost.
   */
  private yuck(ctx: StoryScene, q: Pile): void {
    const TR = COMBAT.TRICK;
    const p = ctx.player;
    let dx = p.gx - q.at.x;
    let dy = p.gy - q.at.y;
    if (Math.hypot(dx, dy) < 1e-3) [dx, dy] = [-p.ahead.x, -p.ahead.y];
    if (Math.hypot(dx, dy) > 1e-6) p.knockback(dx, dy, TR.YUCK_KNOCK);
    p.startAction('hurt', TR.YUCK_TIME);
    ctx.game.audio.play('splash');
    ctx.say('YUCK!', { x: p.gx, y: p.gy }, '#b8783a');
    const s = gridToScreen(p.gx, p.gy);
    ctx.particles.burst(s.x, s.y - 4, { count: 6, textures: ['pixel'], colors: [0x8a5422, 0x5a3210, 0xb8783a], speed: [20, 60], life: [0.2, 0.4], drag: 4 });
    const line = this.def?.trickLines?.yuck;
    if (line) {
      let who: Actor | null = null;
      let bd: number = TR.TAUNT;
      for (const x of this.snapshots) {
        const a = x.actor;
        if (!x.trick || !a.foe || a.foe.routed) continue;
        const dd = Math.hypot(a.gx - p.gx, a.gy - p.gy);
        if (dd < bd) [who, bd] = [a, dd];
      }
      // After the "YUCK!" has gone (a popup over his head), not on top of it.
      if (who) this.trickSay(ctx, who, line, TR.LINE_GAP);
    }
    if (!this.told.has('pile')) {
      this.told.add('pile');
      ctx.notice('YUCK! GO ROUND THE PILES', '#9ad8ff');
    }
  }

  /**
   * A tricking foe says `text` now, or (another of these lines still up, or `wait`) once it has
   * gone; only the newest waiting line is kept.
   */
  private trickSay(ctx: StoryScene, a: Actor, text: string, wait = 0, color: string = C.orange): void {
    if (this.trickVoice > 0 || wait > 0) {
      this.trickLine = { actor: a, text, color };
      this.trickVoice = Math.max(this.trickVoice, wait);
      return;
    }
    ctx.say(text, { x: a.gx, y: a.gy }, color);
    this.trickVoice = COMBAT.TRICK.LINE_GAP;
  }

  /** The wait between those lines runs down; the waiting line is said then (not by a routed foe). */
  private updateTrickVoice(dt: number, ctx: StoryScene): void {
    this.trickVoice = Math.max(0, this.trickVoice - dt);
    const w = this.trickLine;
    if (this.trickVoice > 0 || !w) return;
    this.trickLine = null;
    if (w.actor.foe && !w.actor.foe.routed) this.trickSay(ctx, w.actor, w.text, 0, w.color);
  }

  /** A tricking foe squatting stops (his poop clip, its lock and its rate). */
  private endSquats(): void {
    for (const s of this.snapshots) {
      const f = s.actor.foe;
      if (s.trick && f && !f.routed && f.trick?.phase === 'squat') s.actor.endAction();
    }
  }

  /** A toll-taking foe mid-take stops (his eat clip, its lock and its rate). */
  private endTolls(): void {
    for (const s of this.snapshots) {
      const f = s.actor.foe;
      if (s.toll && f && !f.routed && f.toll?.phase === 'take') s.actor.endAction();
    }
  }

  /** The piles off the ground. */
  private clearPiles(ctx: StoryScene): void {
    for (const q of this.piles) ctx.world?.removeEntity(q.e);
    this.piles = [];
  }

  /** The swing beside him (within FOE.REACH) that comes down first, with its seconds left; null: none. */
  private swingComing(ctx: StoryScene): { actor: Actor; due: number } | null {
    const p = ctx.player;
    let best: { actor: Actor; due: number } | null = null;
    for (const a of this.foes) {
      const f = a.foe;
      if (!f || f.routed || f.windup <= 0 || Math.hypot(a.gx - p.gx, a.gy - p.gy) > COMBAT.FOE.REACH) continue;
      if (!best || f.windup < best.due) best = { actor: a, due: f.windup };
    }
    return best;
  }

  /**
   * The cutting foe (in his run-up or his run, not yet through to him) whose lane Zampanò stands
   * in (within CONTACT + `margin` of what is left of it) and who will reach him first, with the
   * seconds before he does.
   */
  private incomingRusher(ctx: StoryScene, margin: number): { actor: Actor; due: number } | null {
    const p = ctx.player;
    let best: { actor: Actor; due: number } | null = null;
    for (const a of this.foes) {
      const r = a.foe?.rush;
      const at = { x: a.gx, y: a.gy };
      if (!r || a.foe!.routed || r.landed || !inLane(r, p.gx, p.gy, at, margin)) continue;
      const due = rushDue(r, p.gx, p.gy, at);
      if (!best || due < best.due) best = { actor: a, due };
    }
    return best;
  }

  /** Set by the walk: put him back at the start (the foes are reset by `reset`). */
  onKnockedDown: (() => void) | null = null;

  private draw(dt: number, ctx: StoryScene): void {
    const p = ctx.player;
    // The marks over the fight are in the fx layer: drawn where the curved world shows their feet.
    const ground = ctx.world?.curve;
    const shown = (v: { x: number; y: number }) => (ground ? { x: v.x, y: v.y + Math.round(ground.dropAt(v.x, v.y)) } : v);
    const feet = gridToScreen(p.gx, p.gy);
    const ps = shown(feet);
    const g = this.markers.marks;
    g.clear();
    // The sword's arc.
    if (this.swing > 0) {
      // A crescent sweeping across the front, fading.
      this.swing = Math.max(0, this.swing - dt / (COMBAT.SWORD.ACTION_TIME * 1.6));
      g.drawSwordArc(ps, this.swingAngle, this.swing);
    }
    // The bark's ring.
    if (this.barkRing > 0) {
      this.barkRing = Math.max(0, this.barkRing - dt * 2.5);
      g.drawBarkRing(ps, this.barkRing);
    }
    // The raised shield: a kite in front of him.
    if (this.guarding && p.animator?.anim !== 'guard') g.drawShield(p, ps.y - feet.y);
    // Under each foe: the swing's ring filling (red), stagger stars (yellow).
    const r = this.markers.rings;
    r.clear();
    // The piles' rings: exactly where stepping in counts.
    for (const q of this.piles) r.drawPile(gridToScreen(q.at.x, q.at.y));
    for (const a of this.foes) {
      const f = a.foe;
      if (!f || f.routed) continue;
      const s = gridToScreen(a.gx, a.gy);
      const rush = f.rush;
      if (rush && (rush.phase === 'windup' || rush.phase === 'run')) {
        // A cut-off: its lane, filling through the run-up; in the run, what is left of it ahead of him.
        if (rush.phase === 'run') r.drawLane({ from: { x: a.gx, y: a.gy }, to: rush.lane.to }, 1, true);
        else r.drawLane(rush.lane, 1 - rush.t / COMBAT.CUT_OFF.WINDUP, false);
      } else if (f.trick && f.trick.phase !== 'ready') {
        // A dirty trick: the spot where he will squat, filling as he squats.
        const k = f.trick;
        r.drawTrick(gridToScreen(k.spot.x, k.spot.y), k.phase === 'squat' ? 1 - Math.max(0, k.t) / COMBAT.TRICK.SQUAT : 0);
      } else if (f.toll && f.toll.phase !== 'ready') {
        // Bagnaskiz's toll: the store's ring (with a tether while he goes), filling as he takes it.
        const k = f.toll;
        r.drawToll(gridToScreen(k.target.x, k.target.y), k.phase === 'go' ? s : null, k.phase === 'take' ? 1 - Math.max(0, k.t) / COMBAT.TOLL.TAKE : 0);
      } else if (f.windup > 0) {
        const k = 1 - f.windup / f.windupTime;
        r.drawWindup(s, k);
      } else if (f.stun > 0 || rush?.phase === 'winded') {
        r.drawStun(s);
      }
      // HP pips over the head.
      g.drawPips(shown(s), f, -a.cullBox.y);
    }
  }

  stop(ctx: StoryScene): void {
    ctx.player.guarding = false;
    this.clearPiles(ctx);
    this.trickVoice = 0;
    this.trickLine = null;
    this.endSquats();
    this.endTolls();
    for (const a of this.foes) {
      const routed = a.foe?.routed ?? false;
      a.foe = null;
      a.hostile = false;
      a.sprite.tint = 0xffffff;
      if (!routed) a.setBehavior({ kind: 'idle', face: 'player' });
    }
    this.markers.destroy();
  }
}
