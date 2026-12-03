import { isLandscape } from '../../../core/app/display';
import type { Game } from '../../../core/app/game';
import { PixelText } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import { Menu } from '../../widgets/menu';
import { C, retroBox } from '../../widgets/retro';
import { SIDEWAYS_PAUSE, sidewaysPauseTop } from '../../story/storyHudLayout';
import { Container, Graphics } from 'pixi.js';

/**
 * Story pause menu: RESUME, RESTART SCENE, SKIP SCENE (only when given: DEV.SKIP_SCENE), WONDERS
 * BOOK, SOUND, TEXT, CONTROLS, QUIT TO TITLE.
 */
export class StoryPauseScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly dim = new Graphics();
  private readonly box = new Graphics();
  private readonly title = new PixelText('PAUSED', { color: C.yellow, scale: 2, outline: '#120818', glow: 'self', glowAlpha: 0.3 }).setOrigin(0.5);
  private readonly menu: Menu;

  constructor(
    private readonly game: Game,
    private readonly actions: {
      resume: () => void;
      restart: () => void;
      book: () => void;
      sound: () => void;
      muted: () => boolean;
      textSpeed: () => void;
      textSpeedLabel: () => string;
      controls: () => void;
      /** SKIP SCENE, a development aid (DEV.SKIP_SCENE): no row without it. */
      skip?: () => void;
      menu: () => void;
    },
  ) {
    this.menu = new Menu(
      [
        { label: 'RESUME', action: actions.resume, color: C.green },
        { label: 'RESTART SCENE', action: actions.restart, color: C.yellow },
        ...(actions.skip ? [{ label: 'SKIP SCENE', action: actions.skip, color: '#9aa4c0' }] : []),
        { label: 'WONDERS BOOK', action: actions.book, color: C.pink },
        {
          label: () => (actions.muted() ? 'SOUND: OFF' : 'SOUND: ON'),
          action: () => {
            actions.sound();
            this.menu.refreshLabels();
          },
          color: C.cyan,
        },
        {
          label: () => `TEXT: ${actions.textSpeedLabel()}`,
          action: () => {
            actions.textSpeed();
            this.menu.refreshLabels();
          },
          color: C.cyan,
        },
        { label: 'CONTROLS', action: actions.controls, color: C.green },
        { label: 'QUIT TO TITLE', action: actions.menu, color: C.white },
      ],
      140,
      16,
      4,
    );
    this.root.addChild(this.dim, this.box, this.title, this.menu.root);
  }

  resize(w: number, h: number): void {
    this.dim.clear().rect(0, 0, w, h).fill({ color: 0x000000, alpha: 0.55 });
    if (isLandscape(w, h)) {
      // Sideways: the rows in two columns (their usual gaps, room for the thumbs), fewer if the
      // screen is too short even for that.
      const per = Math.ceil(this.menu.count / 2);
      const room = Math.min(h - 8 - 32 - 12, per * 16 + (per - 1) * 4);
      const mw = this.menu.widthWithin(room);
      const bh = 32 + this.menu.heightWithin(room) + 12;
      const bw = Math.max(160, mw + 24);
      // Clear of the dialogue box's speaker, and dark enough that no notice shows through PAUSED.
      const top = sidewaysPauseTop(h, bh);
      this.box.clear();
      retroBox(this.box, Math.round(w / 2 - bw / 2), top, bw, bh, C.red, C.yellow, SIDEWAYS_PAUSE.ALPHA);
      this.title.position.set(Math.round(w / 2), top + 16);
      this.menu.layout(w / 2, top + 32, room);
      return;
    }
    const bh = 36 + this.menu.contentHeight + 10;
    const top = Math.round(h / 2 - bh / 2);
    this.box.clear();
    retroBox(this.box, Math.round(w / 2 - 80), top, 160, bh, C.red, C.yellow, 0.65);
    this.title.position.set(Math.round(w / 2), top + 16);
    this.menu.layout(w / 2, top + 32);
  }

  /** Android Back: RESUME. */
  back(): void {
    this.actions.resume();
  }

  update(dt: number): void {
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) {
      this.actions.resume();
      return;
    }
    this.menu.update(dt, input);
  }
}
