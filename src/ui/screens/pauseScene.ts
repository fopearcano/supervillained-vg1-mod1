import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import { Menu, type MenuItem } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C, retroBox } from '../widgets/retro';
import { COVER_INSET } from '../hud/greenZoneHudLayout';
import { soundItems, type SoundActions } from './soundItems';
import { Graphics } from 'pixi.js';

/**
 * The Green Zone walk's pause menu (MENU button, Esc, or app sent to background): RESUME, RESTART,
 * SKIP SCENE (only when given: the walk played as the story's 1.0, and DEV.SKIP_SCENE), SOUND,
 * MUSIC, SOUNDS, CONTROLS (the same CONTROLS screen as OPTIONS and the story's pause), QUIT TO TITLE.
 */
export class PauseScene extends Overlay {
  private readonly box = new Graphics();
  private readonly title = big('PAUSED', C.yellow, 2);
  private readonly menu: Menu;

  constructor(
    game: Game,
    private readonly actions: SoundActions & {
      resume: () => void;
      restart: () => void;
      /** SKIP SCENE, a development aid (DEV.SKIP_SCENE): no row without it. */
      skip?: () => void;
      controls: () => void;
      quit: () => void;
    },
  ) {
    super(game, 0.5);
    const items: MenuItem[] = [
      { label: 'RESUME', action: actions.resume, color: C.green },
      { label: 'RESTART', action: actions.restart, color: C.yellow },
      ...(actions.skip ? [{ label: 'SKIP SCENE', action: actions.skip, color: '#9aa4c0' }] : []),
      ...soundItems(actions, () => this.menu.refreshLabels()),
      { label: 'CONTROLS', action: actions.controls, color: C.green },
      { label: 'QUIT TO TITLE', action: actions.quit, color: C.pink },
    ];
    this.menu = new Menu(items, 132, 18, 6);
    this.root.addChild(this.box, this.title, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    if (isLandscape(w, h)) {
      // Sideways: the rows in columns if they need them, in the middle; the box covers the whole
      // view, the HUD's band included (a smaller one's edge would cut through the HUD's texts).
      const room = h - 8 - 36 - 10;
      const bh = 36 + this.menu.heightWithin(room) + 10;
      const top = Math.max(4, Math.round(h / 2 - bh / 2));
      this.box.clear();
      retroBox(this.box, COVER_INSET, COVER_INSET, w - COVER_INSET * 2, h - COVER_INSET * 2, C.red, C.yellow, 0.6);
      this.title.position.set(Math.round(w / 2), top + 18);
      this.menu.layout(w / 2, top + 36, room);
      return;
    }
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
