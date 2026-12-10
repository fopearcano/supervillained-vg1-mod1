import { Sprite } from 'pixi.js';
import { textures } from '../core/assets';
import { spriteName, type SpriteKey } from '../core/assets/manifest';
import { POOP, STORY, TREAT } from '../config';
import type { PoopSurface } from '../systems/world/tiles';
import type { GameMap } from '../systems/world/map';
import { Entity } from './entity';

/**
 * A bone floating above the ground. `phase`: where its bob starts (s); the story's treats give
 * their own, drawn with their stage's seed (story/walk/forage.ts), the Green Zone's a random one.
 */
export class Treat extends Entity {
  private t: number;
  readonly sprite: Sprite;
  /** Where its bob started (a stage visited again lays it as it was). */
  readonly phase: number;

  constructor(gx: number, gy: number, phase = Math.random() * 6) {
    super();
    this.phase = phase;
    this.t = phase;
    const shadow = new Sprite(textures.get(spriteName('shadowSmall')));
    this.sprite = new Sprite(textures.get(spriteName('treat')));
    this.addChild(shadow, this.sprite);
    this.setPosition(gx, gy);
    this.cullBox = { x: -7, y: -14, w: 14, h: 16 };
  }

  override update(dt: number): void {
    this.t += dt;
    this.sprite.y = -4 - Math.round((Math.sin(this.t * 3.2) + 1) * (TREAT.BOB / 2));
  }
}

/**
 * A poop pile. Its pollution stain slowly spreads until a pee neutralizes it.
 */
export class PoopPile extends Entity {
  readonly sprite: Sprite;
  readonly baseRadius: number;
  readonly strength: number;
  age = 0;
  radius: number;
  cleaned = false;
  private tick = 0;
  private fadeOut = 0;

  constructor(
    gx: number,
    gy: number,
    readonly surface: PoopSurface,
    footprint: { radius: number; strength: number },
  ) {
    super();
    this.sprite = new Sprite(textures.get(spriteName('poop')));
    this.addChild(this.sprite);
    this.setPosition(gx, gy);
    this.depthBias = -0.3;
    this.baseRadius = footprint.radius;
    this.strength = footprint.strength;
    this.radius = footprint.radius;
    this.cullBox = { x: -5, y: -9, w: 10, h: 10 };
    // Hidden in bushes / tall grass.
    if (surface === 'low') this.sprite.alpha = 0.75;
  }

  /** Spreads pollution over time. Returns true while the entity should stay alive. */
  step(dt: number, map: GameMap): boolean {
    if (this.cleaned) {
      this.fadeOut += dt;
      this.sprite.alpha = Math.max(0, 1 - this.fadeOut * 2.5);
      this.sprite.scale.set(1 + this.fadeOut * 0.6);
      return this.fadeOut < 0.4;
    }
    this.age += dt;
    this.tick += dt;
    if (this.tick >= POOP.GROW_TICK) {
      this.tick = 0;
      const g = Math.min(1, this.age / POOP.GROW_TIME);
      this.radius = this.baseRadius * (1 + (POOP.GROW_FACTOR - 1) * g);
      map.stampDirt(this.gx, this.gy, this.radius, this.strength);
    }
    return true;
  }
}

/**
 * A pile dropped on a stage: its surface where it lands, its footprint, the stain stamped at once.
 * The Green Zone's (systems/greenZone/rules.ts dropPoop) and the story's (story/walk/forage.ts).
 */
export function dropPile(stage: { readonly map: GameMap; addEntity(e: Entity): void }, x: number, y: number): PoopPile {
  const map = stage.map;
  const surface = map.poopSurfaceAt(x, y);
  const footprint = map.poopFootprint(surface);
  const pile = new PoopPile(x, y, surface, footprint);
  stage.addEntity(pile);
  map.stampDirt(pile.gx, pile.gy, footprint.radius, footprint.strength);
  return pile;
}

/**
 * A thing lying hidden on the ground (a piece of the knight's kit: story/walk/forage.ts): unseen
 * until he is near (`reveal`), then fading in over STORY.KIT.FADE s, with a glint now and then.
 * Not solid; it lies still.
 */
export class HiddenItem extends Entity {
  readonly sprite: Sprite;
  private readonly shadow: Sprite;
  private t = 0;
  /** How much of it shows (0 to 1). */
  private shown = 0;
  /** He is near enough to see it. */
  reveal = false;

  constructor(key: SpriteKey, gx: number, gy: number) {
    super();
    this.shadow = new Sprite(textures.get(spriteName('shadowSmall')));
    this.sprite = new Sprite(textures.get(spriteName(key)));
    this.addChild(this.shadow, this.sprite);
    this.setPosition(gx, gy);
    this.depthBias = -0.2;
    this.cullBox = { x: -12, y: -14, w: 24, h: 16 };
    // Hidden by its sprites: the world's culling owns `visible`.
    this.sprite.visible = this.shadow.visible = false;
  }

  override update(dt: number): void {
    this.t += dt;
    const step = dt / STORY.KIT.FADE;
    this.shown = Math.max(0, Math.min(1, this.shown + (this.reveal ? step : -step)));
    this.sprite.visible = this.shadow.visible = this.shown > 0;
    this.sprite.alpha = this.shown;
    this.shadow.alpha = this.shown * 0.8;
    // A glint: a moment brighter every GLINT s.
    this.sprite.tint = this.t % STORY.KIT.GLINT < 0.12 ? 0xffffe0 : 0xffffff;
  }
}
