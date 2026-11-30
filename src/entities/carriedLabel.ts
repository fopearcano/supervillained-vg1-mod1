import { Entity } from './entity';
import type { Zampano } from './zampano';
import { PixelText } from '../core/render/text/pixelText';

/** What the carried label follows: the player (the story scene is one). */
export interface CarriedLabelHost {
  readonly player: Zampano;
}

/**
 * Something Zampanò carries from one place to another (the scrap of red cloth, the collecting
 * bowl, a message, the rolled sail, a crate of biscuit): a label that rides above his head.
 */
export class CarriedLabel extends Entity {
  private readonly caption: PixelText;

  constructor(
    private readonly host: CarriedLabelHost,
    text: string,
  ) {
    super();
    this.caption = new PixelText(text, { color: '#ffe23a', outline: '#120818', align: 'center' }).setOrigin(0.5, 1);
    this.caption.y = -34;
    this.view.addChild(this.caption);
    this.depthBias = 0.6;
    const p = host.player;
    this.setPosition(p.gx, p.gy);
  }

  override update(): void {
    this.gx = this.host.player.gx;
    this.gy = this.host.player.gy;
  }
}
