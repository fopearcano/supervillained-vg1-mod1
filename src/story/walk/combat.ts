import type { Effects } from '../../systems/campaign/model';
import { COMBAT, DIFFICULTY, type DifficultyLevel } from '../../config';
import type { Actor, Behavior, Point } from '../../entities/actor';
import { dirFromGridVector, dirToGridVector, gridToScreen } from '../../core/math/projection';
import { CombatMarkers } from '../../entities/markers/combatMarkers';
import { damageFoe, heartsFor, inArc, isOpen, newFoe, shieldBlocks, staggerFoe, stepFoe, type Foe } from '../../systems/combat';
import { cutOffLane, inLane, laneDir, laneSide, newRush, rushContact, rushDue, stepRush, type Rush } from '../../systems/combat/cutOff';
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
   * Knocked down, only the foes still standing come back at full strength; the routed stay routed
   * (the errands' long walks, content/campaign/chapters/errand.ts). Default: everyone comes back.
   */
  keepRouted?: boolean;
}

interface Snapshot {
  actor: Actor;
  at: Point;
  behavior: Behavior;
  /** He cuts across (FightDef.cutOff). */
  cutOff: boolean;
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
      this.foes.push(a);
      this.snapshots.push({ actor: a, at: { x: a.gx, y: a.gy }, behavior: a.behavior, cutOff: !!d.cutOff?.includes(name) });
    }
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
   * Knocked down: everyone back where they started, hearts full (the walk puts him back too);
   * with `keepRouted` (or at SQUIRE, DifficultyLevel.FORGIVE_KNOCKDOWN), the routed stay routed and gone.
   */
  reset(ctx: StoryScene): void {
    if (!this.def) return;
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

  /** BARK: a woof everywhere; in a fight it staggers and pushes back everyone near. */
  bark(ctx: StoryScene, text = 'WOOF!'): void {
    const p = ctx.player;
    if (this.def && this.barkCD > 0) return;
    p.startAction('bark', 0.3);
    ctx.game.audio.play('bark');
    ctx.say(text, { x: p.gx, y: p.gy });
    if (!this.def) return;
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
  }

  /** SWORD: a swing in front of him (knights only). Foes in the arc are hit and pushed back. */
  strike(ctx: StoryScene): void {
    if (!this.knighted(ctx, 'SWORD') || this.strikeCD > 0) return;
    const S = COMBAT.SWORD;
    const p = ctx.player;
    this.strikeCD = S.COOLDOWN;
    this.faceNearest(ctx, S.RANGE + 0.6);
    p.startAction('bark', S.ACTION_TIME);
    p.bump(0.25);
    ctx.game.audio.play('swish');
    const f = dirToGridVector(p.facing);
    const sf = gridToScreen(f.x, f.y);
    this.swingAngle = Math.atan2(sf.y, sf.x);
    this.swing = 1;
    if (!this.def) return;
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
    ctx.particles.burst(s.x, s.y - 14, { count: 6, textures: ['pixel'], colors: [0xffffff, 0xffe23a], speed: [30, 80], life: [0.2, 0.4], drag: 4 });
    if (result !== 'routed') return;
    this.routed++;
    a.hostile = false;
    a.setBehavior({ kind: 'flee', speed: 3.2, radius: 99 });
    const lines = this.def?.routLines ?? ['ENOUGH!'];
    ctx.say(lines[Math.floor(Math.random() * lines.length)]!, { x: a.gx, y: a.gy }, C.orange);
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
      const ev = stepFoe(f, dt, d);
      if (ev === 'windup') a.emote('bark', f.windupTime);
      if (ev === 'none' && f.rush) {
        if (this.updateRush(dt, ctx, s, f, f.rush, d)) return;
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
    const leash = def.leash;
    const engaged = d < (def.radius ?? COMBAT.FOE.CHASE_RADIUS) && (leash === undefined || Math.hypot(p.gx - s.at.x, p.gy - s.at.y) < leash);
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
    if (this.guarding) g.drawShield(p, ps.y - feet.y);
    // Under each foe: the swing's ring filling (red), stagger stars (yellow).
    const r = this.markers.rings;
    r.clear();
    for (const a of this.foes) {
      const f = a.foe;
      if (!f || f.routed) continue;
      const s = gridToScreen(a.gx, a.gy);
      const rush = f.rush;
      if (rush && (rush.phase === 'windup' || rush.phase === 'run')) {
        // A cut-off: its lane, filling through the run-up; in the run, what is left of it ahead of him.
        if (rush.phase === 'run') r.drawLane({ from: { x: a.gx, y: a.gy }, to: rush.lane.to }, 1, true);
        else r.drawLane(rush.lane, 1 - rush.t / COMBAT.CUT_OFF.WINDUP, false);
      } else if (f.windup > 0) {
        const k = 1 - f.windup / f.windupTime;
        r.drawWindup(s, k);
      } else if (f.stun > 0 || rush?.phase === 'winded') {
        r.drawStun(s);
      }
      // HP pips over the head.
      g.drawPips(shown(s), f);
    }
  }

  stop(ctx: StoryScene): void {
    ctx.player.guarding = false;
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
