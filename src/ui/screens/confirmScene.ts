import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import { PixelText } from '../../core/render/text/pixelText';
import { Menu } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C } from '../widgets/retro';

/**
 * A yes/no question, NO selected first: NEW GAME over a saved story, and the menus' RESTART / SKIP
 * SCENE / QUIT TO TITLE / RETRY (the pauses, Level End, Game Over: core/flow/confirmOver.ts).
 */
export class ConfirmScene extends Overlay {
  private readonly heading: PixelText;
  private readonly text: PixelText;
  private readonly menu: Menu;

  private readonly onNo: () => void;

  constructor(game: Game, title: string, text: string, actions: { yes: () => void; no: () => void; yesLabel?: string; noLabel?: string }) {
    super(game, 0.92);
    this.onNo = actions.no;
    this.heading = big(title, C.yellow, 1);
    this.text = new PixelText(text, { color: C.white, shadow: '#000000', align: 'center', maxWidth: 180, lineGap: 3 }).setOrigin(0.5, 0);
    this.menu = new Menu(
      [
        { label: actions.yesLabel ?? 'YES', action: actions.yes, color: C.green },
        { label: actions.noLabel ?? 'NO', action: actions.no, color: C.pink },
      ],
      140,
      18,
      6,
    );
    this.menu.selected = 1;
    this.root.addChild(this.heading, this.text, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    if (isLandscape(w, h)) {
      // Sideways: higher up, so the buttons stay on the short screen.
      const y = Math.round(h * 0.18);
      this.heading.position.set(Math.round(w / 2), y);
      this.text.position.set(Math.round(w / 2), y + 16);
      const top = y + 30 + this.text.textHeight;
      this.menu.layout(w / 2, top, h - top - 6);
      return;
    }
    this.heading.position.set(Math.round(w / 2), Math.round(h * 0.32));
    this.text.position.set(Math.round(w / 2), Math.round(h * 0.32 + 16));
    this.menu.layout(w / 2, Math.round(h * 0.32 + 30 + this.text.textHeight));
  }

  /** Android Back: NO. */
  back(): void {
    this.onNo();
  }

  override update(dt: number): void {
    super.update(dt);
    // Escape does what Android Back does.
    if (this.game.input.consume('back')) {
      this.back();
      return;
    }
    if (this.time > 0.25) this.menu.update(dt, this.game.input);
  }
}
