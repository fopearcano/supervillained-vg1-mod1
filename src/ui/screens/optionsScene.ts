import type { Game } from '../../core/app/game';
import type { WorldLook } from '../../core/state/settings';
import { Menu, type MenuItem } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C } from '../widgets/retro';
import { optionsPlace } from './optionsLayout';
import { soundItems, type SoundActions } from './soundItems';

/**
 * The rows OPTIONS adds to its own (the story's, ui/screens/story/storyOptions.ts; the Green Zone
 * test edition adds none). A row whose label is a function is redrawn after its action.
 */
export interface MoreOptions {
  /** Under SOUND, MUSIC and SOUNDS (the story's DIFFICULTY and TEXT speed). */
  settings?: readonly MenuItem[];
  /** Under CONTROLS (LEVELS (REPLAY), WONDERS BOOK). */
  screens?: readonly MenuItem[];
}

/** What OPTIONS reads and does. */
export interface OptionsActions extends SoundActions, MoreOptions {
  controls: () => void;
  /** ART: the environment art in use (a temporary testing option). */
  newArt: () => boolean;
  toggleArt: () => void;
  /** WORLD: the stages drawn flat or curved (a trial option). */
  worldLook: () => WorldLook;
  cycleWorld: () => void;
  /** LANDSCAPE: the game turns with a phone held sideways (auto-rotate on), or stays portrait. */
  landscape: () => boolean;
  toggleLandscape: () => void;
  back: () => void;
}

/** The WORLD row's label for `look`. */
export function worldLabel(look: WorldLook): string {
  return look === 'flat' ? 'WORLD: FLAT' : look === 'curved' ? 'WORLD: CURVED' : 'WORLD: GLOBE';
}

/**
 * OPTIONS from the title: sound on/off, music and sounds levels, CONTROLS, ART, WORLD, LANDSCAPE; in the full
 * game also the story's DIFFICULTY and text speed, replaying levels and the book (MoreOptions).
 */
export class OptionsScene extends Overlay {
  private readonly heading = big('OPTIONS', C.yellow, 2);
  private readonly menu: Menu;
  private readonly onBack: () => void;

  constructor(game: Game, actions: OptionsActions) {
    // Nearly opaque: the title's own buttons must not show through.
    super(game, 0.94);
    this.onBack = actions.back;
    const more = (rows: readonly MenuItem[] = []): MenuItem[] =>
      rows.map((row) =>
        typeof row.label === 'function'
          ? {
              ...row,
              action: () => {
                row.action();
                this.menu.refreshLabels();
              },
            }
          : row,
      );
    const items: MenuItem[] = [
      ...soundItems(actions, () => this.menu.refreshLabels()),
      ...more(actions.settings),
      { label: 'CONTROLS', action: actions.controls, color: C.green },
      ...more(actions.screens),
      {
        label: () => (actions.newArt() ? 'ART: NEW (TEST)' : 'ART: CURRENT'),
        action: () => {
          actions.toggleArt();
          this.menu.refreshLabels();
        },
        color: C.cyan,
      },
      {
        label: () => worldLabel(actions.worldLook()),
        action: () => {
          actions.cycleWorld();
          this.menu.refreshLabels();
        },
        color: C.cyan,
      },
      {
        label: () => (actions.landscape() ? 'LANDSCAPE: ON' : 'LANDSCAPE: OFF'),
        action: () => {
          actions.toggleLandscape();
          this.menu.refreshLabels();
        },
        color: C.cyan,
      },
      { label: 'BACK', action: actions.back, color: C.white },
    ];
    this.menu = new Menu(items, 160, 18, 6);
    this.root.addChild(this.heading, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    // A third of the way down, raised on short screens so the last row (BACK) stays on screen;
    // on the shortest, the rows close up, and the heading makes way when columns would not fit
    // across (optionsPlace).
    const p = optionsPlace(w, h, (room) => this.menu.widthWithin(room), (room) => this.menu.heightWithin(room));
    this.heading.visible = p.headingY !== null;
    if (p.headingY !== null) this.heading.position.set(Math.round(w / 2), p.headingY);
    this.menu.layout(w / 2, p.top, p.room);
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
