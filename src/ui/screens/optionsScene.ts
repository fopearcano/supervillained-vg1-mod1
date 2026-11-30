import type { Game } from '../../core/app/game';
import { Menu } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C } from '../widgets/retro';
import { soundItems, type SoundActions } from './soundItems';

/** OPTIONS from the title: sound on/off, music and sounds levels, text speed, replaying levels, the book. */
export class OptionsScene extends Overlay {
  private readonly heading = big('OPTIONS', C.yellow, 2);
  private readonly menu: Menu;
  private readonly onBack: () => void;

  constructor(
    game: Game,
    actions: SoundActions & {
      cycleTextSpeed: () => void;
      textSpeed: () => string;
      controls: () => void;
      levels: () => void;
      book: () => void;
      /** ART: the environment art in use (a temporary testing option). */
      newArt: () => boolean;
      toggleArt: () => void;
      back: () => void;
    },
  ) {
    // Nearly opaque: the title's own buttons must not show through.
    super(game, 0.94);
    this.onBack = actions.back;
    this.menu = new Menu(
      [
        ...soundItems(actions, () => this.menu.refreshLabels()),
        {
          label: () => `TEXT: ${actions.textSpeed()}`,
          action: () => {
            actions.cycleTextSpeed();
            this.menu.refreshLabels();
          },
          color: C.cyan,
        },
        { label: 'CONTROLS', action: actions.controls, color: C.green },
        { label: 'LEVELS (REPLAY)', action: actions.levels, color: C.yellow },
        { label: 'MERAVIGLIA BOOK', action: actions.book, color: C.pink },
        {
          label: () => (actions.newArt() ? 'ART: NEW (TEST)' : 'ART: CURRENT'),
          action: () => {
            actions.toggleArt();
            this.menu.refreshLabels();
          },
          color: C.cyan,
        },
        { label: 'BACK', action: actions.back, color: C.white },
      ],
      160,
      18,
      6,
    );
    this.root.addChild(this.heading, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    // A third of the way down, raised on short screens so the last row (BACK) stays on screen.
    const top = Math.max(32, Math.min(Math.round(h * 0.32), h - this.menu.contentHeight - 8));
    this.heading.position.set(Math.round(w / 2), Math.min(Math.round(h * 0.22), top - 24));
    this.menu.layout(w / 2, top);
  }

  /** Android Back: BACK to the title. */
  back(): void {
    this.onBack();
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
