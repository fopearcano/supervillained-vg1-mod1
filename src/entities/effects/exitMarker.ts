import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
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

/** The floating EXIT over the flag (the world's fx layer, index 0). */
export class ExitLabel extends Container {
  private readonly text: PixelText;

  constructor() {
    super();
    this.text = new PixelText('EXIT', { color: '#fff36a', outline: '#000000', glow: 'self' }).setOrigin(0.5, 1);
    this.addChild(this.text);
  }

  /** Bobs over the exit point (x, y) at `time` (the scene's clock). */
  bob(x: number, y: number, time: number): void {
    this.text.position.set(Math.round(x), Math.round(y - 44 + Math.sin(time * 3) * 2));
  }
}

/** What the exit marker needs from its scene (GameScene satisfies it). */
export interface ExitMarkerHost {
  readonly world: { readonly decalLayer: Container; readonly fxLayer: Container; readonly curve: CurvedGround };
  readonly map: GameMap;
  addEntity(e: Entity): void;
}

/**
 * The Green Zone's exit: flag + glowing ring + label. A plain controller: the ring lives in the
 * decal layer, the flag is an entity in the object layer, the label in the fx layer.
 */
export class ExitMarker {
  readonly ring: ExitRing;
  readonly flag: PropEntity;
  readonly label: ExitLabel;
  private readonly map: GameMap;
  private readonly ground: CurvedGround;

  constructor(host: ExitMarkerHost) {
    this.map = host.map;
    this.ground = host.world.curve;
    // Exit: flag + glowing ring + label.
    const ex = this.map.exit;
    this.ring = new ExitRing(this.map.exitTile.i, this.map.exitTile.j);
    host.world.decalLayer.addChild(this.ring);
    this.flag = new PropEntity('exitFlag', 0, ex.x + 0.25, ex.y - 0.25, null, true);
    host.addEntity(this.flag);
    this.label = new ExitLabel();
    host.world.fxLayer.addChild(this.label);
  }

  /** The ring's pulse and the label's bob, from GameScene.render. */
  render(time: number): void {
    this.ring.pulse(time);
    const lp = gridToScreen(this.map.exit.x, this.map.exit.y);
    // Over the flag where the curved world shows it (no change while flat).
    this.label.bob(lp.x, lp.y + this.ground.dropAt(lp.x, lp.y), time);
  }
}
