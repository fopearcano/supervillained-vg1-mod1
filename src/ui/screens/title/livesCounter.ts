import { Container, Graphics, Sprite } from 'pixi.js';
import { textures } from '../../../core/assets';
import { spriteName } from '../../../core/assets/manifest';
import { PixelText } from '../../../core/render/text/pixelText';
import { hex } from '../../../core/util/color';
import { clampLives } from '../../../systems/greenZone/lives';
import { C, frameRect } from '../../widgets/retro';

/**
 * The lives counter right of INSERT BRAIN (tap, or LEFT/RIGHT): more lives, less speed. A box with
 * the lives, then the dog's face. It stays at (0, 0); TitleScene places it next to INSERT BRAIN.
 */
export class LivesCounter extends Container {
  private readonly livesBox = new Graphics();
  private readonly livesText = new PixelText('', { color: C.yellow, shadow: '#000000' });
  private readonly livesIcon = new Sprite(textures.get(spriteName('dogFace')));
  private livesRect = { x: 0, y: 0, w: 0, h: 0 };

  constructor() {
    super();
    this.addChild(this.livesBox, this.livesText, this.livesIcon);
  }

  /** The box, where a tap changes the lives. */
  get tapRect(): { readonly x: number; readonly y: number; readonly w: number; readonly h: number } {
    return this.livesRect;
  }

  /** The counter's text: the lives, then the dog's face (as in the walk's HUD). */
  setLives(lives: number): void {
    this.livesText.setText(`${clampLives(lives)}x`);
  }

  /** The box's width: the text and the face. */
  get boxWidth(): number {
    const icon = this.livesIcon;
    return 4 + this.livesText.textWidth + 2 + Math.round(icon.width) + 4;
  }

  /** The box at (bx, y), `boxW` by `rowH`, with the text and the face in it. */
  place(bx: number, y: number, boxW: number, rowH: number): void {
    const icon = this.livesIcon;
    this.livesRect = { x: bx, y, w: boxW, h: rowH };
    const g = this.livesBox.clear();
    g.rect(bx, y, boxW, rowH).fill({ color: 0x000000, alpha: 0.45 });
    frameRect(g, bx, y, boxW, rowH, hex(C.yellow), 0.9);
    this.livesText.position.set(bx + 4, y + Math.round((rowH - this.livesText.textHeight) / 2));
    icon.position.set(bx + 4 + this.livesText.textWidth + 2, y + Math.round((rowH - icon.height) / 2));
  }

  /** The counter itself stays visible once shown (it is a control). */
  showCounter(on: boolean): void {
    this.livesBox.visible = this.livesText.visible = this.livesIcon.visible = on;
  }
}
