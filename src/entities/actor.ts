import { Graphics, Sprite } from 'pixi.js';
import { COMBAT, STORY } from '../config';
import type { Foe } from '../systems/combat';
import { textures } from '../core/assets';
import { CHARACTERS, spriteName, type AnimName, type CharacterKey } from '../core/assets/manifest';
import { animationDuration } from '../core/assets/animationTiming';
import { dirFromGridVector, dirToGridVector, type Dir8 } from '../core/math/projection';
import { fleeDirection } from '../systems/greenZone/threatLogic';
import type { GameMap } from '../systems/world/map';
import { CharacterAnimator, Entity } from './entity';
import { Steed, type SteedScheme } from './steed';

/** Figures that are not animals: drawn from single sprites. */
export type SpecialFigure = 'fortune' | 'falcon' | 'stag';
export type Who = CharacterKey | SpecialFigure;

export interface Point {
  x: number;
  y: number;
}

export type Behavior =
  | { kind: 'idle'; face?: 'player' | Dir8 }
  | { kind: 'patrol'; points: Point[]; speed: number; pause?: number }
  | { kind: 'chase'; speed: number; radius: number; home?: Point; leash?: number; stopAt?: number }
  | { kind: 'flee'; speed: number; radius: number }
  /**
   * `trail`: where the way straight to the target is not clear (a house, a corner), walk its own
   * trail instead of pressing against the wall (STORY.TRAIL).
   */
  | { kind: 'follow'; target?: Entity; distance: number; speed: number; side?: number; trail?: boolean }
  | { kind: 'wander'; speed: number; center: Point; radius: number }
  | { kind: 'flail'; speed: number; center: Point; radius: number }
  | { kind: 'goto'; to: Point; speed: number; run?: boolean }
  | { kind: 'fly'; speed: number; keepAway: number; center: Point; radius: number };

export interface Sight {
  range: number;
  /** Half-angle of the cone (radians). */
  halfAngle: number;
}

const SPECIAL_FRAMES: Record<SpecialFigure, number> = { fortune: 2, falcon: 2, stag: 1 };

/** A cast member's screen box (px from its feet) and its body's radius (tiles), the dogs' size. */
export const CAST_BOX = { x: -15, y: -32, w: 30, h: 35 } as const;
export const CAST_RADIUS = 0.25;

export class Actor extends Entity {
  readonly animator: CharacterAnimator | null = null;
  readonly sprite: Sprite;
  behavior: Behavior = { kind: 'idle' };
  /** Grid-space facing (unit vector). */
  facing: Point = { x: 0, y: 1 };
  sight: Sight | null = null;
  /** Touching Zampanò counts as being caught (stealth / evasion scenes). */
  hostile = false;
  /** Detection level 0..1 (sight cones fill it). */
  alert = 0;
  /** In a fight (story/walk/combat.ts): HP, stagger, swing. Null for everyone else. */
  foe: Foe | null = null;
  /** Pushed back by a blow or a bark (tiles/s, decaying). */
  private knockX = 0;
  private knockY = 0;
  /** Seconds left of the red flash of a blow. */
  private hitFlash = 0;
  /** Arrived at a 'goto' target. */
  arrived = false;
  speedScale = 1;
  private patrolIndex = 0;
  private pauseLeft = 0;
  private wanderTarget: Point | null = null;
  /** Seconds a wanderer has been held back on its way (STORY.WANDER.STUCK). */
  private wanderHeld = 0;
  private think = 0;
  private fleeDir: Point = { x: 0, y: 0 };
  /** A trail follower's record of its target's last positions, oldest first, and where it heads. */
  private trail: Point[] = [];
  private trailVia: Point | null = null;
  private trailLook = 0;
  private time = Math.random() * 10;
  private readonly special: SpecialFigure | null;
  private radius = CAST_RADIUS;
  private emoteLeft = 0;
  private emoteAnim: AnimName = 'bark';
  private actionLocksMovement = false;
  private idleSeconds = 0;
  /** His shadow on foot (the horse brings its own). */
  private readonly footShadow: Sprite;
  /** The horse he rides (7.3), drawn under him; null on foot. */
  private steed: Steed | null = null;
  /** A mounted man's mask: what of him shows above the saddle. */
  private riderMask: Graphics | null = null;
  /** His box on foot, kept while he rides. */
  private footBox: Entity['cullBox'] | null = null;

  constructor(
    name: string,
    readonly who: Who,
    gx: number,
    gy: number,
  ) {
    super();
    // Its name in the scene (the Container's label).
    this.label = name;
    // A figure bigger than the cast (the Professor) brings its own box and step (CharacterDef.body).
    const body = who === 'fortune' || who === 'falcon' || who === 'stag' ? undefined : CHARACTERS[who].body;
    const shadow = new Sprite(textures.get(spriteName(who === 'stag' || body ? 'shadowBig' : 'shadow')));
    this.addChild(shadow);
    this.footShadow = shadow;
    if (who === 'fortune' || who === 'falcon' || who === 'stag') {
      this.special = who;
      this.sprite = new Sprite(textures.get(spriteName(who, 0)));
      this.addChild(this.sprite);
      if (who === 'falcon') {
        this.z = 26;
        shadow.alpha = 0.5;
      }
      const h = who === 'fortune' ? 66 : who === 'stag' ? 46 : 12;
      this.cullBox = { x: -16, y: -h, w: 32, h: h + 4 };
      this.radius = 0.3;
    } else {
      this.special = null;
      const anim = new CharacterAnimator(who);
      (this as { animator: CharacterAnimator | null }).animator = anim;
      this.sprite = anim.sprite;
      this.addChild(anim.sprite);
      this.cullBox = body ? { ...body.box } : { ...CAST_BOX };
      if (body) {
        this.radius = body.radius;
        // A man three times the dog's height hides him like a tree: he fades while Zampanò is behind him.
        this.fadeable = true;
      }
    }
    this.setPosition(gx, gy);
  }

  /**
   * Puts him on a horse in these colours (7.3): it canters under him; he sits in the saddle. A man
   * three times the dog's height (CharacterDef.body) rides a horse his size, his legs hidden by
   * its flank (only his body above the saddle shows).
   */
  mount(scheme: SteedScheme): void {
    if (this.steed || !this.animator) return;
    const man = CHARACTERS[this.animator.key].body !== undefined;
    const R = STORY.RIDE;
    this.steed = new Steed(scheme, man ? R.MAN_STEED : 1);
    this.addChildAt(this.steed, this.getChildIndex(this.footShadow) + 1);
    this.footShadow.visible = false;
    this.footBox = this.cullBox;
    this.cullBox = man
      ? { x: -26 * R.MAN_STEED, y: -150, w: 52 * R.MAN_STEED, h: 154 }
      : { x: -26, y: -62, w: 52, h: 66 };
    if (man) {
      // Everything of him above the saddle line (it moves with the saddle: seat()).
      this.riderMask = new Graphics().rect(-80, -240, 160, 240).fill(0xffffff);
      this.addChild(this.riderMask);
      this.sprite.mask = this.riderMask;
    }
    // An idle rider placed by a script faces where his behaviour says (it is applied only later).
    const b = this.behavior;
    if (b.kind === 'idle' && b.face && b.face !== 'player') this.face(b.face);
    this.steed.faceSide(this.facing.x - this.facing.y >= 0);
    this.seat();
  }

  /** Off the horse: on his own feet again. */
  dismount(): void {
    if (!this.steed) return;
    this.steed.destroy({ children: true });
    this.steed = null;
    if (this.riderMask) {
      this.sprite.mask = null;
      this.riderMask.destroy();
      this.riderMask = null;
    }
    this.footShadow.visible = true;
    if (this.footBox) this.cullBox = this.footBox;
    this.sprite.position.set(0, 0);
  }

  get mounted(): boolean {
    return this.steed !== null;
  }

  /** In the saddle, facing the way the horse does. */
  private seat(): void {
    if (!this.steed || !this.animator) return;
    const s = this.steed.saddle;
    if (this.riderMask) {
      // A man: his hips on the saddle, cut a few px below it.
      this.sprite.position.set(s.x, s.y + STORY.RIDE.MAN_HIP);
      this.riderMask.position.set(0, s.y + STORY.RIDE.MAN_THIGH);
    } else this.sprite.position.set(s.x, s.y);
  }

  face(d: Dir8): void {
    this.facing = dirToGridVector(d);
    if (this.animator) this.animator.dir = d;
  }

  faceToward(x: number, y: number): void {
    const dx = x - this.gx;
    const dy = y - this.gy;
    const len = Math.hypot(dx, dy);
    if (len < 1e-3) return;
    this.facing = { x: dx / len, y: dy / len };
  }

  setBehavior(b: Behavior): void {
    this.behavior = b;
    this.arrived = false;
    this.patrolIndex = 0;
    this.pauseLeft = 0;
    this.wanderHeld = 0;
    this.trail = [];
    this.trailVia = null;
    this.trailLook = 0;
  }

  /** A blow or a bark pushes them away (tiles/s along vx, vy, decaying). */
  knock(vx: number, vy: number): void {
    this.knockX = vx;
    this.knockY = vy;
  }

  /** A short red flash (hit). */
  flash(seconds = 0.15): void {
    this.hitFlash = seconds;
  }

  /** Logic step: moves according to the behavior. */
  step(dt: number, map: GameMap, player: Entity): void {
    this.time += dt;
    if (Math.abs(this.knockX) + Math.abs(this.knockY) > 0.05) {
      const r = map.moveCircle(this.gx, this.gy, this.knockX * dt, this.knockY * dt, this.radius);
      this.gx = r.x;
      this.gy = r.y;
      const k = Math.exp(-COMBAT.FOE.KNOCK_DECAY * dt);
      this.knockX *= k;
      this.knockY *= k;
    }
    if (this.hitFlash > 0) {
      this.hitFlash = Math.max(0, this.hitFlash - dt);
      this.sprite.tint = this.hitFlash > 0 ? 0xff8080 : 0xffffff;
    }
    // A fighter staggered or swinging stands its ground, turned to him.
    if (this.foe && !this.foe.routed && (this.foe.stun > 0 || this.foe.windup > 0)) {
      if (this.foe.windup > 0) this.faceToward(player.gx, player.gy);
      this.animate(dt, false, false);
      return;
    }
    if (this.actionLocksMovement && this.emoteLeft > 0) {
      this.animate(dt, false, false);
      return;
    }
    const b = this.behavior;
    let vx = 0;
    let vy = 0;
    let running = false;
    const toward = (p: Point, speed: number, stopAt = 0.15) => {
      const dx = p.x - this.gx;
      const dy = p.y - this.gy;
      const d = Math.hypot(dx, dy);
      if (d <= stopAt) return true;
      vx = (dx / d) * speed;
      vy = (dy / d) * speed;
      return false;
    };
    const dp = Math.hypot(player.gx - this.gx, player.gy - this.gy);
    switch (b.kind) {
      case 'idle':
        if (b.face === 'player') this.faceToward(player.gx, player.gy);
        else if (b.face) this.face(b.face);
        break;
      case 'patrol': {
        if (this.pauseLeft > 0) {
          this.pauseLeft -= dt;
          // Look around while pausing.
          const a = Math.atan2(this.facing.y, this.facing.x) + Math.sin(this.time * 2) * dt * 1.5;
          this.facing = { x: Math.cos(a), y: Math.sin(a) };
          break;
        }
        const p = b.points[this.patrolIndex % b.points.length]!;
        if (toward(p, b.speed)) {
          this.patrolIndex++;
          this.pauseLeft = b.pause ?? 0.8;
        }
        break;
      }
      case 'chase': {
        const home = b.home ?? { x: this.gx, y: this.gy };
        const fromHome = Math.hypot(player.gx - home.x, player.gy - home.y);
        if (dp < b.radius && (b.leash === undefined || fromHome < b.leash)) {
          toward({ x: player.gx, y: player.gy }, b.speed, b.stopAt ?? 0.3);
          running = true;
        } else toward(home, b.speed * 0.6);
        break;
      }
      case 'flee': {
        if (dp < b.radius) {
          this.think -= dt;
          if (this.think <= 0) {
            this.think = 0.2;
            this.fleeDir = fleeDirection(map, this.gx, this.gy, player.gx, player.gy, this.fleeDir, this.radius, Math.random);
          }
          vx = this.fleeDir.x * b.speed;
          vy = this.fleeDir.y * b.speed;
          running = true;
        }
        break;
      }
      case 'follow': {
        const t = b.target ?? player;
        const dx = t.gx - this.gx;
        const dy = t.gy - this.gy;
        const d = Math.hypot(dx, dy);
        const via = b.trail ? this.followTrail(map, t, dt) : null;
        if (via && d > b.distance) {
          toward(via, b.speed * STORY.TRAIL.CATCH_UP, 0.1);
          running = true;
        } else if (d > b.distance) {
          // Fall in beside the target (side offset perpendicular to the way to it).
          const side = b.side ?? 0;
          const px = d > 0 ? -dy / d : 0;
          const py = d > 0 ? dx / d : 0;
          toward({ x: t.gx + px * side - (dx / (d || 1)) * b.distance * 0.5, y: t.gy + py * side - (dy / (d || 1)) * b.distance * 0.5 }, b.speed * Math.min(1.6, d / b.distance), 0.2);
          running = d > b.distance * 2;
        }
        break;
      }
      case 'wander':
      case 'flail': {
        const fast = b.kind === 'flail';
        if (
          !this.wanderTarget ||
          Math.hypot(this.wanderTarget.x - this.gx, this.wanderTarget.y - this.gy) < 0.3 ||
          (fast && Math.random() < dt * 1.5) ||
          this.wanderHeld > STORY.WANDER.STUCK
        ) {
          this.wanderTarget = this.wanderSpot(map, b.center, b.radius);
          this.wanderHeld = 0;
        }
        if (fast || Math.random() > 0.002) toward(this.wanderTarget, b.speed);
        running = fast;
        break;
      }
      case 'goto':
        this.arrived = toward(b.to, b.speed);
        running = !!b.run;
        break;
      case 'fly': {
        // Always just out of reach, circling its area.
        const away = { x: this.gx - player.gx, y: this.gy - player.gy };
        const d = Math.hypot(away.x, away.y) || 1;
        let tx = this.gx;
        let ty = this.gy;
        if (d < b.keepAway) {
          tx += (away.x / d) * 2;
          ty += (away.y / d) * 2;
        } else {
          tx += Math.cos(this.time * 0.9) * 0.8;
          ty += Math.sin(this.time * 0.9) * 0.8;
        }
        const fromC = Math.hypot(tx - b.center.x, ty - b.center.y);
        if (fromC > b.radius) {
          tx = b.center.x + ((tx - b.center.x) / fromC) * b.radius;
          ty = b.center.y + ((ty - b.center.y) / fromC) * b.radius;
        }
        const dx = tx - this.gx;
        const dy = ty - this.gy;
        const l = Math.hypot(dx, dy);
        if (l > 0.05) {
          this.gx += (dx / l) * Math.min(l, b.speed * dt);
          this.gy += (dy / l) * Math.min(l, b.speed * dt);
          this.facing = { x: dx / l, y: dy / l };
        }
        this.z = 24 + Math.sin(this.time * 5) * 3;
        break;
      }
    }
    vx *= this.speedScale;
    vy *= this.speedScale;
    if (b.kind !== 'fly' && (vx || vy)) {
      const r = map.moveCircle(this.gx, this.gy, vx * dt, vy * dt, this.radius);
      const l = Math.hypot(vx, vy);
      // A wanderer pressed against something on its way (a house, a wall): another spot soon.
      if (b.kind === 'wander' || b.kind === 'flail') {
        const held = Math.hypot(r.x - this.gx, r.y - this.gy) < l * dt * STORY.WANDER.SLOW;
        this.wanderHeld = held ? this.wanderHeld + dt : 0;
      }
      this.gx = r.x;
      this.gy = r.y;
      this.facing = { x: vx / l, y: vy / l };
    }
    this.animate(dt, Math.hypot(vx, vy) > 0.1, running, vx, vy);
  }

  private animate(dt: number, moving: boolean, running: boolean, vx = 0, vy = 0): void {
    let dir = dirFromGridVector(this.facing.x, this.facing.y, this.animator?.dir ?? 'S');
    if (this.steed) {
      // The horse canters as fast as he goes, turned the way he goes across the screen; he sits
      // in the saddle facing the same side.
      this.steed.step(dt, Math.hypot(vx, vy), (vx - vy) * 16);
      dir = this.steed.facingRight ? 'E' : 'W';
      this.seat();
      if (this.animator && this.emoteLeft <= 0) {
        const hasSit = CHARACTERS[this.animator.key].anims.sit !== undefined;
        this.animator.speed = 1;
        this.animator.play(hasSit ? 'sit' : 'idle', dir);
        this.animator.update(dt);
        return;
      }
    }
    if (this.animator) {
      if (this.emoteLeft > 0) {
        this.emoteLeft = Math.max(0, this.emoteLeft - dt);
        this.idleSeconds = 0;
        this.animator.play(this.emoteAnim, dir);
      } else {
        this.actionLocksMovement = false;
        // An action's own playback rate (the band's sped-up squat) ends with the action.
        this.animator.speed = 1;
        this.idleSeconds = moving ? 0 : this.idleSeconds + dt;
        const hasSit = CHARACTERS[this.animator.key].anims.sit !== undefined;
        this.animator.play(moving ? (running ? 'run' : 'walk') : hasSit && this.idleSeconds >= 3 ? 'sit' : 'idle', dir);
      }
      this.animator.update(dt);
      return;
    }
    const s = this.special!;
    const frames = SPECIAL_FRAMES[s];
    const f = Math.floor(this.time * (s === 'falcon' ? 8 : 2)) % frames;
    this.sprite.texture = textures.get(spriteName(s, f));
    // Mirror figures that face left on screen.
    const sx = this.facing.x - this.facing.y;
    if (Math.abs(sx) > 0.2) this.sprite.scale.x = sx < 0 ? -1 : 1;
  }

  /**
   * A trail follower: lays the target's trail (a point every STORY.TRAIL.STEP tiles) and, where the
   * way straight to the target is not clear, returns the newest point of it reachable straight,
   * chosen again every STORY.TRAIL.LOOK seconds or once reached; null where the way is clear or no
   * point is reachable (it follows as any follower).
   */
  private followTrail(map: GameMap, t: Entity, dt: number): Point | null {
    const T = STORY.TRAIL;
    const last = this.trail[this.trail.length - 1];
    if (!last || Math.hypot(t.gx - last.x, t.gy - last.y) >= T.STEP) {
      this.trail.push({ x: t.gx, y: t.gy });
      if (this.trail.length > T.KEEP) this.trail.shift();
    }
    this.trailLook -= dt;
    const reached = this.trailVia && Math.hypot(this.trailVia.x - this.gx, this.trailVia.y - this.gy) < 0.2;
    if (reached) {
      // Behind it now: the point it reached and the older ones (never sent back to them, as it
      // would be where no newer point is reachable straight for its body).
      const at = this.trail.indexOf(this.trailVia!);
      if (at >= 0) this.trail.splice(0, at + 1);
    }
    if (this.trailLook > 0 && !reached) return this.trailVia;
    this.trailLook = T.LOOK;
    this.trailVia = null;
    if (map.lineClear(this.gx, this.gy, t.gx, t.gy, this.radius)) return null;
    for (let k = this.trail.length - 1; k >= 0; k--) {
      const p = this.trail[k]!;
      if (Math.hypot(p.x - this.gx, p.y - this.gy) < 0.2) continue;
      if (map.lineClear(this.gx, this.gy, p.x, p.y, this.radius)) {
        // What is behind the point it heads for is behind it too.
        this.trail.splice(0, k);
        this.trailVia = p;
        return p;
      }
    }
    // None reachable straight (it was knocked aside, or a point lies in a column he brushed past):
    // it follows as any follower, sliding round what is in the way.
    return null;
  }

  /**
   * The next spot a wanderer heads for, in its disk round `center`: drawn again (STORY.WANDER.TRIES
   * at most) while its body would not fit there, inside a house or a wall it could never reach;
   * the last one drawn if none fits (it is given up once held back, STORY.WANDER.STUCK). The first
   * draw is the one it has always made.
   */
  private wanderSpot(map: GameMap, center: Point, radius: number): Point {
    let p = center;
    for (let k = 0; k < STORY.WANDER.TRIES; k++) {
      const a = Math.random() * Math.PI * 2;
      const r = Math.sqrt(Math.random()) * radius;
      p = { x: center.x + Math.cos(a) * r, y: center.y + Math.sin(a) * r };
      if (!map.circleBlocked(p.x, p.y, this.radius)) break;
    }
    return p;
  }

  /** Ends the action or gesture under way at once: its lock on movement and its playback rate too. */
  endAction(): void {
    this.emoteLeft = 0;
    this.actionLocksMovement = false;
    if (this.animator) this.animator.speed = 1;
  }

  /** Plays a bark/hurt gesture while allowing the actor's existing movement. */
  emote(anim: 'bark' | 'hurt', seconds = 0.6): void {
    this.beginAction(anim, seconds, false);
  }

  /** Plays an authored action in place, then resumes the actor's behavior.
   * One-shots use their complete clip duration by default; loops play one cycle.
   */
  playAction(anim: AnimName, seconds?: number): void {
    if (!this.animator) return;
    const clip = CHARACTERS[this.animator.key].anims[anim];
    if (!clip) return;
    this.beginAction(anim, seconds ?? animationDuration(clip), true);
  }

  private beginAction(anim: AnimName, seconds: number, lockMovement: boolean): void {
    if (!this.animator || !CHARACTERS[this.animator.key].anims[anim]) return;
    if (!Number.isFinite(seconds) || seconds <= 0) return;
    this.emoteAnim = anim;
    this.emoteLeft = seconds;
    this.actionLocksMovement = lockMovement;
    this.idleSeconds = 0;
    this.animator.speed = 1;
    this.animator.play(anim, this.animator.dir, true);
  }
}
