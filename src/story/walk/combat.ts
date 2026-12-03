import type { Effects } from '../../systems/campaign/model';
import { COMBAT } from '../../config';
import type { Actor, Behavior, Point } from '../../entities/actor';
import { dirFromGridVector, dirToGridVector, gridToScreen } from '../../core/math/projection';
import { CombatMarkers } from '../../entities/markers/combatMarkers';
import { damageFoe, inArc, isOpen, newFoe, shieldBlocks, staggerFoe, stepFoe } from '../../systems/combat';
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
   * Knocked down, only the foes still standing come back at full strength; the routed stay routed
   * (the errands' long walks, content/campaign/chapters/errand.ts). Default: everyone comes back.
   */
  keepRouted?: boolean;
}

interface Snapshot {
  actor: Actor;
  at: Point;
  behavior: Behavior;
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

  constructor(private readonly def: FightDef | null) {}

  get active(): boolean {
    return this.def !== null;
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
    this.maxHealth = d.health ?? COMBAT.HEALTH;
    this.health = this.maxHealth;
    for (const name of d.foes) {
      const a = ctx.actor(name);
      this.foes.push(a);
      this.snapshots.push({ actor: a, at: { x: a.gx, y: a.gy }, behavior: a.behavior });
    }
    this.arm(ctx);
  }

  /** Every foe at full HP, hostile, coming for him (with `keepRouted`, every foe not routed). */
  private arm(ctx: StoryScene, keepRouted = false): void {
    const d = this.def!;
    for (const s of this.snapshots) {
      const a = s.actor;
      if (keepRouted && a.foe?.routed) continue;
      a.foe = newFoe(d.hp ?? COMBAT.FOE.HP);
      a.hostile = true;
      a.setBehavior({
        kind: 'chase',
        speed: d.speed ?? COMBAT.FOE.CHASE_SPEED,
        radius: d.radius ?? COMBAT.FOE.CHASE_RADIUS,
        home: { ...s.at },
        leash: d.leash,
        stopAt: COMBAT.FOE.STOP_AT,
      });
    }
    if (!keepRouted) this.routed = 0;
    this.showHealth(ctx);
  }

  /**
   * Knocked down: everyone back where they started, hearts full (the walk puts him back too);
   * with `keepRouted`, the routed stay routed and gone.
   */
  reset(ctx: StoryScene): void {
    if (!this.def) return;
    const keep = !!this.def.keepRouted;
    for (const s of this.snapshots) if (!(keep && s.actor.foe?.routed)) s.actor.setPosition(s.at.x, s.at.y);
    this.health = this.maxHealth;
    this.invuln = 0;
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
    this.guardPulse = Math.max(0, this.guardPulse - dt);
    this.invuln = Math.max(0, this.invuln - dt);
    this.guarding = ctx.knighted && (guardHeld || this.guardPulse > 0);
    p.guarding = this.guarding;
    if (this.guarding) {
      // Behind the shield he turns to the nearest threat (the shield faces it).
      this.faceNearest(ctx, 2.6);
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
    for (const a of this.foes) {
      const f = a.foe;
      if (!f || f.routed) continue;
      const d = Math.hypot(a.gx - p.gx, a.gy - p.gy);
      const ev = stepFoe(f, dt, d);
      if (ev === 'windup') a.emote('bark', F.WINDUP);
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
      if (this.invuln > 0) continue;
      this.health = Math.max(0, this.health - 1);
      this.invuln = COMBAT.HURT.INVULN;
      p.knockback(p.gx - a.gx, p.gy - a.gy, COMBAT.HURT.KNOCK);
      p.startAction('hurt', COMBAT.HURT.TIME);
      ctx.game.audio.play('hurt');
      ctx.shake(2);
      ctx.metrics.caught++;
      this.showHealth(ctx);
      if (this.health <= 0) {
        // The walk's reset (onKnockedDown) counts the restart: counted once, not twice.
        ctx.interrupt([
          card('KNOCKED DOWN', this.def!.knockedText ?? 'UP AGAIN. RAISE THE SHIELD WHEN THE RING FILLS.', { color: C.red, seconds: 1.8 }),
          call(() => this.onKnockedDown?.()),
        ]);
        return;
      }
    }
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
      if (f.windup > 0) {
        const k = 1 - f.windup / COMBAT.FOE.WINDUP;
        r.drawWindup(s, k);
      } else if (f.stun > 0) {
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
