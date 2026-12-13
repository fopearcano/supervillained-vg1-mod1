import { Container, Sprite } from 'pixi.js';
import { textures } from '../core/assets';
import { animationDuration, animationFrame } from '../core/assets/animationTiming';
import { CHARACTERS, textureName, type AnimDef, type AnimName, type CharacterKey } from '../core/assets/manifest';
import type { Rect, Sortable } from '../core/math/depth';
import { gridToScreen, type Dir8 } from '../core/math/projection';

let nextId = 1;

/**
 * Base for everything that lives in the depth-sorted object layer: a PIXI Container that owns its
 * sprites (shadow, then body) as children. Positions are in grid space; `z` lifts the sprite
 * (jumps, bobbing items). The fixed step moves it (`update`, or its owner's `step`); `sync` places
 * it at the interpolated position when the frame renders.
 */
export abstract class Entity extends Container implements Sortable {
  readonly id = nextId++;
  gx = 0;
  gy = 0;
  z = 0;
  prevX = 0;
  prevY = 0;
  prevZ = 0;
  depthBias = 0;
  alive = true;
  /** Tall objects fade out when they hide Zampanò. */
  fadeable = false;
  /** Current/target alpha for occlusion fading. */
  fade = 1;
  fadeTarget = 1;
  /** Approx. sprite box relative to the anchor (for culling and occlusion), in px. */
  cullBox = { x: -16, y: -32, w: 32, h: 32 };
  /**
   * Kept off the stage's drawing (a mini-game draws him on its board: MiniGame.hidesPlayer).
   * Drawing only: he still moves, collides and is followed by the camera.
   */
  offStage = false;


  setPosition(gx: number, gy: number): void {
    this.gx = this.prevX = gx;
    this.gy = this.prevY = gy;
  }

  savePrev(): void {
    this.prevX = this.gx;
    this.prevY = this.gy;
    this.prevZ = this.z;
  }

  update(_dt: number): void {}

  /** The interpolated screen point where the sprite is drawn, before rounding (feet, lifted by z). */
  screenPoint(alpha: number): { x: number; y: number } {
    const x = this.prevX + (this.gx - this.prevX) * alpha;
    const y = this.prevY + (this.gy - this.prevY) * alpha;
    const z = this.prevZ + (this.z - this.prevZ) * alpha;
    const s = gridToScreen(x, y);
    return { x: s.x, y: s.y - z };
  }

  /** Places the view at the interpolated position. */
  sync(alpha: number): void {
    const s = this.screenPoint(alpha);
    this.position.set(Math.round(s.x), Math.round(s.y));
    this.alpha = this.fade;
  }

  screenRect(): Rect {
    const s = gridToScreen(this.gx, this.gy);
    return { x: s.x + this.cullBox.x, y: s.y - this.z + this.cullBox.y, w: this.cullBox.w, h: this.cullBox.h };
  }

  override destroy(): void {
    this.alive = false;
    super.destroy({ children: true });
  }
}

/** Plays a character's directional animations from the texture registry. */
export class CharacterAnimator {
  readonly sprite: Sprite;
  anim: AnimName = 'idle';
  dir: Dir8 = 'S';
  time = 0;
  /** Playback speed multiplier. */
  speed = 1;

  constructor(public key: CharacterKey) {
    this.sprite = new Sprite(textures.get(textureName(key, 'idle', 'S', 0)));
    this.sprite.roundPixels = true;
  }

  play(anim: AnimName, dir: Dir8 = this.dir, restart = false): void {
    if (!(anim in CHARACTERS[this.key].anims)) anim = 'idle';
    if (anim !== this.anim || restart) this.time = 0;
    this.anim = anim;
    this.dir = dir;
  }

  get definition(): AnimDef {
    const anims = CHARACTERS[this.key].anims;
    return anims[this.anim] ?? anims.idle!;
  }

  get finished(): boolean {
    const def = this.definition;
    return !def.loop && this.time >= animationDuration(def);
  }

  update(dt: number): void {
    this.time += dt * this.speed;
    const frame = animationFrame(this.definition, this.time);
    this.sprite.texture = textures.get(textureName(this.key, this.anim, this.dir, frame));
  }
}
