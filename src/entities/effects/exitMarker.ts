import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import { EXIT_LANDMARK_DEPTH_BIAS, exitLandmarkVariant } from '../../core/assets/environmentLandmarks';
import { gridToScreen } from '../../core/math/projection';
import type { CurvedGround } from '../../core/math/curve';
import { PixelText } from '../../core/render/text/pixelText';
import type { GameMap } from '../../systems/world/map';
import type { Entity } from '../entity';
import { PropEntity } from '../prop';

/** The exit's glowing ring on the ground (the world's decal layer, index 0). */
export class ExitRing extends Container {
  private readonly ring: Sprite;

  /** On the exit tile (i, j). */
  constructor(i: number, j: number) {
    super();
    this.ring = new Sprite(textures.get('exitRing_0'));
    const ep = gridToScreen(i, j);
    this.ring.position.set(ep.x, ep.y);
    this.addChild(this.ring);
  }

  /** The glow at `time` (the scene's clock): the ring sprite's alpha, as before. */
  pulse(time: number): void {
    this.ring.alpha = 0.5 + 0.5 * Math.sin(time * 5);
  }
}

/** The floating EXIT over the park gate (the world's fx layer, index 0). */
export class ExitLabel extends Container {
  private readonly text: PixelText;

  constructor() {
    super();
    this.text = new PixelText('EXIT', { color: '#fff36a', outline: '#000000', glow: 'self' }).setOrigin(0.5, 1);
    this.addChild(this.text);
  }

  /** Bobs over the exit point (x, y) at `time` (the scene's clock). */
  bob(x: number, y: number, time: number, top = 38): void {
    this.text.position.set(Math.round(x), Math.round(y - Math.max(44, top + 6) + Math.sin(time * 3) * 2));
  }
}

/** What the exit marker needs from its scene (GameScene satisfies it). */
export interface ExitMarkerHost {
  readonly world: { readonly decalLayer: Container; readonly fxLayer: Container; readonly curve: CurvedGround };
  readonly map: GameMap;
  addEntity(e: Entity): void;
}

/**
 * The Green Zone's exit: a walk-through park gate + glowing ring + label. A plain controller: the
 * ring lives in the decal layer, the two gate pieces are entities in the object layer, the label
 * in the fx layer. The visual gate never enters GameMap collision.
 */
export class ExitMarker {
  readonly ring: ExitRing;
  readonly landmark: readonly [PropEntity, PropEntity];
  readonly label: ExitLabel;
  private readonly map: GameMap;
  private readonly ground: CurvedGround;

  constructor(host: ExitMarkerHost) {
    this.map = host.map;
    this.ground = host.world.curve;
    // Exit: non-solid two-piece park gate + glowing ring + label.
    const ex = this.map.exit;
    this.ring = new ExitRing(this.map.exitTile.i, this.map.exitTile.j);
    host.world.decalLayer.addChild(this.ring);
    const back = new PropEntity('exitLandmark', exitLandmarkVariant('park', 'NW', 'back'), ex.x, ex.y, null, false);
    const front = new PropEntity('exitLandmark', exitLandmarkVariant('park', 'NW', 'front'), ex.x, ex.y, null, true);
    back.depthBias = -EXIT_LANDMARK_DEPTH_BIAS;
    front.depthBias = EXIT_LANDMARK_DEPTH_BIAS;
    host.addEntity(back);
    host.addEntity(front);
    this.landmark = [back, front];
    this.label = new ExitLabel();
    host.world.fxLayer.addChild(this.label);
  }

  /** The ring's pulse and the label's bob, from GameScene.render. */
  render(time: number): void {
    this.ring.pulse(time);
    const lp = gridToScreen(this.map.exit.x, this.map.exit.y);
    // Close over the arch: using the full frame anchor would push EXIT behind the top HUD when the
    // camera is clamped at the park's northern edge. Story goal captions still use the landmark's
    // tall-object contract through WalkStep.
    this.label.bob(lp.x, lp.y + this.ground.dropAt(lp.x, lp.y), time);
  }
}
