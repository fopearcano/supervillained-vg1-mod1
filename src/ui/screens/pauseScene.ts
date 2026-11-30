import type { Game } from '../../core/app/game';
import { Menu, type MenuItem } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C, retroBox } from '../widgets/retro';
import { soundItems, type SoundActions } from './soundItems';
import { Graphics } from 'pixi.js';

/** Pause menu (MENU button, Esc, or app sent to background). */
export class PauseScene extends Overlay {
  private readonly box = new Graphics();
  private readonly title = big('PAUSED', C.yellow, 2);
  private readonly menu: Menu;

  constructor(
    game: Game,
    private readonly actions: SoundActions & {
      resume: () => void;
      restart: () => void;
      quit: () => void;
    },
  ) {
    super(game, 0.5);
    const items: MenuItem[] = [
      { label: 'RESUME', action: actions.resume, color: C.green },
      { label: 'RESTART', action: actions.restart, color: C.yellow },
      ...soundItems(actions, () => this.menu.refreshLabels()),
      { label: 'QUIT TO TITLE', action: actions.quit, color: C.pink },
    ];
    this.menu = new Menu(items, 132, 18, 6);
    this.root.addChild(this.box, this.title, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    const bh = 36 + this.menu.contentHeight + 10;
    const top = Math.round(h / 2 - bh / 2);
    this.box.clear();
    retroBox(this.box, Math.round(w / 2 - 78), top, 156, bh, C.red, C.yellow, 0.6);
    this.title.position.set(Math.round(w / 2), top + 18);
    this.menu.layout(w / 2, top + 36);
  }

  /** Android Back: RESUME. */
  back(): void {
    this.actions.resume();
  }

  override update(dt: number): void {
    super.update(dt);
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) {
      this.actions.resume();
      return;
    }
    this.menu.update(dt, input);
  }
}
