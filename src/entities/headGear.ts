import { Sprite } from 'pixi.js';
import { GEAR_FIT, headFit, spriteName } from '../core/assets/manifest';
import { PLAYER, STORY } from '../config';
import { textures } from '../core/assets';
import type { Point } from './actor';
import { Entity } from './entity';
import type { Zampano } from './zampano';
import { gridVecToScreen } from '../core/math/projection';
import { wornPose, type GearPose, type WornInput } from '../systems/story/headGearPose';
import type { VisorStyle } from '../systems/story/visorSlit';
import type { GameMap } from '../systems/world/map';

const SPRITE_OF = { bucket: 'sandBucket', helmet: 'bigHelm' } as const satisfies Record<VisorStyle, keyof typeof GEAR_FIT>;

type Mode = 'worn' | 'tumble' | 'roll' | 'lying' | 'lift' | 'gone';

/**
 * What the head gear reads from the stage it stands on: the player it sits on, how far the visor
 * is down (0..STORY.VISOR.MAX) and the map that stops it when it tumbles. The story scene is one.
 */
export interface HeadGearHost {
  readonly player: Zampano;
  readonly visor: number;
  readonly world: { readonly map: GameMap } | null;
}

/**
 * The bucket (1.1) or the great helm (2.1) on Zampanò's head: an entity of its own, right after
 * him in the depth order, that slides down over his eyes as the visor rises (host.visor), rattles
 * while he walks, and comes off at the end: knocked away to tumble across the lane and lie there
 * (the bucket), or lifted off to fade (the helm).
 */
export class HeadGear extends Entity {
  private readonly sprite: Sprite;
  private readonly shadow: Sprite;
  private readonly rest: number;
  private mode: Mode = 'worn';
  private t = 0;
  /** Walking clock for the rattle. */
  private clock = 0;
  /** Which way it flies (a unit vector on the grid). */
  private dirX = 0;
  private dirY = 0;
  private fromX = 0;
  private fromY = 0;
  /** The tumble turns the sprite from spinFrom to spinTo (radians; not Container.angle, in degrees). */
  private spinFrom = 0;
  private spinTo = 0;
  private readonly pose: GearPose = { x: 0, y: 0, rotation: 0 };
  private readonly input: WornInput;

  constructor(
    private readonly host: HeadGearHost,
    readonly kind: VisorStyle,
  ) {
    super();
    const key = SPRITE_OF[kind];
    this.rest = GEAR_FIT[key].rest;
    this.shadow = new Sprite(textures.get(spriteName('shadowSmall')));
    this.shadow.visible = false;
    this.sprite = new Sprite(textures.get(spriteName(key)));
    this.sprite.roundPixels = true;
    this.view.addChild(this.shadow, this.sprite);
    // Just after him in the depth order: over his head, under whatever stands in front of him.
    this.depthBias = 0.001;
    this.cullBox = { x: -20, y: -54, w: 40, h: 58 };
    const p = host.player;
    this.setPosition(p.gx, p.gy);
    this.input = { fit: headFit(p.animator.key), dir: 'S', sniffing: false, rest: this.rest, down: 0, scaleX: 1, scaleY: 1, offsetX: 0, rattle: 0 };
    this.wear(0);
  }

  get worn(): boolean {
    return this.mode === 'worn';
  }

  override update(dt: number): void {
    if (this.mode === 'worn') this.wear(dt);
    else if (this.mode === 'tumble') this.tumble(dt);
    else if (this.mode === 'roll') this.roll(dt);
    else if (this.mode === 'lift') this.lift(dt);
  }

  private wear(dt: number): void {
    const p = this.host.player;
    this.gx = p.gx;
    this.gy = p.gy;
    this.z = p.z;
    const a = p.animator;
    const walking = Math.min(1, Math.hypot(p.vx, p.vy) / PLAYER.WALK_SPEED);
    this.clock += dt * walking;
    const G = STORY.HEAD_GEAR;
    const i = this.input;
    i.fit = headFit(a.key);
    i.dir = a.dir;
    i.sniffing = a.anim === 'sniff';
    i.down = this.host.visor / STORY.VISOR.MAX;
    i.scaleX = p.squashX;
    i.scaleY = p.squashY;
    i.offsetX = p.trembleX;
    i.rattle = Math.sin(this.clock * G.JIGGLE_RATE) * G.JIGGLE * walking;
    const pose = wornPose(i, this.pose);
    this.sprite.position.set(pose.x, pose.y);
    this.sprite.rotation = pose.rotation;
  }

  /** Knocked off: flies away from `from` (or to his left on the screen), spinning. */
  knock(from: Point | null): void {
    const dx = from ? this.gx - from.x : -1;
    const dy = from ? this.gy - from.y : 1;
    const len = Math.hypot(dx, dy) || 1;
    this.dirX = dx / len;
    this.dirY = dy / len;
    this.fromX = this.sprite.x;
    this.fromY = this.sprite.y;
    // It spins the way it flies on the screen and lands on its side.
    const side = gridVecToScreen(dx, dy).x >= 0 ? 1 : -1;
    this.spinFrom = this.sprite.rotation;
    this.spinTo = side * (STORY.HEAD_GEAR.TUMBLE.TURNS * 2 * Math.PI + Math.PI / 2);
    this.shadow.visible = true;
    this.mode = 'tumble';
    this.t = 0;
  }

  /** Lifted off: rises and fades away. */
  liftOff(): void {
    this.fromY = this.sprite.y;
    this.mode = 'lift';
    this.t = 0;
  }

  /** Px above the ground of the sprite's anchor while it lies on its side. */
  private get lyingY(): number {
    return -Math.floor(this.sprite.texture.frame.width / 2) + 1;
  }

  /** Moves it along its way at `speed` tiles/s; hedges and walls stop it. */
  private slide(dt: number, speed: number): void {
    const map = this.host.world?.map;
    if (!map || speed <= 0) return;
    const r = map.moveCircle(this.gx, this.gy, this.dirX * speed * dt, this.dirY * speed * dt, STORY.HEAD_GEAR.TUMBLE.RADIUS);
    this.gx = r.x;
    this.gy = r.y;
  }

  private tumble(dt: number): void {
    const T = STORY.HEAD_GEAR.TUMBLE;
    this.t += dt;
    const f = Math.min(1, this.t / T.FLIGHT);
    this.slide(dt, T.DIST / T.FLIGHT);
    // From his head down to the ground along an arc, the shadow under it.
    this.sprite.x = Math.round(this.fromX * (1 - f));
    this.sprite.y = Math.round(this.fromY + (this.lyingY - this.fromY) * f - T.HEIGHT * 4 * f * (1 - f));
    // Spin angles snap to steps (pixel art keeps its pixels).
    const a = this.spinFrom + (this.spinTo - this.spinFrom) * f;
    this.sprite.rotation = Math.round(a / T.SPIN_STEP) * T.SPIN_STEP;
    this.shadow.alpha = 0.4 + 0.5 * f;
    if (f >= 1) {
      this.mode = 'roll';
      this.t = 0;
    }
  }

  private roll(dt: number): void {
    const T = STORY.HEAD_GEAR.TUMBLE;
    this.t += dt;
    const f = Math.min(1, this.t / T.ROLL_TIME);
    // On its side it rolls on, slowing down, rocking less and less.
    this.slide(dt, ((2 * T.ROLL) / T.ROLL_TIME) * (1 - f));
    const rock = Math.sin(this.t * T.ROCK_RATE) * T.ROCK * (1 - f);
    this.sprite.rotation = this.spinTo + Math.round(rock / STORY.HEAD_GEAR.TILT_STEP) * STORY.HEAD_GEAR.TILT_STEP;
    if (f >= 1) {
      this.sprite.rotation = this.spinTo;
      this.mode = 'lying';
    }
  }

  private lift(dt: number): void {
    const L = STORY.HEAD_GEAR.LIFT;
    this.t += dt;
    const f = Math.min(1, this.t / L.TIME);
    this.sprite.y = Math.round(this.fromY - L.HEIGHT * f * (2 - f));
    this.sprite.alpha = 1 - f;
    if (f >= 1) {
      this.sprite.visible = false;
      this.mode = 'gone';
    }
  }
}
